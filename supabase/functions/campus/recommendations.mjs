import {allowed} from './community_governance.mjs';
import { CampusError, db, Timestamp } from './database.mjs';

const kinds = ['resource', 'project', 'community', 'mentor'];
const norm = (s) => String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
async function account(r) {
  if (!r.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  const d = await db.doc(`accounts/${r.auth.uid}`).get();
  if (d.data()?.status !== 'Active') throw new CampusError('permission-denied', 'Active account required.');
  return d.data();
}
const prefRef = (uid) => db.doc(`accounts/${uid}/preferences/recommendations`);
export async function saveRecommendationInterests(r) {
  await account(r);
  const values = r.data?.interests;
  if (
    !Array.isArray(values) || values.length > 12 ||
    values.some((s) => typeof s !== 'string' || !norm(s) || s.trim().length > 40)
  ) throw new CampusError('invalid-argument', 'Choose up to 12 interests, each at most 40 characters.');
  const unique = new Map();
  for (const value of values) if (!unique.has(norm(value))) unique.set(norm(value), value.trim());
  const interests = [...unique.values()];
  await prefRef(r.auth.uid).set({ interests, updatedAt: Timestamp.now() }, { merge: true });
  return { saved: true };
}
export async function setRecommendationFeedback(r) {
  await account(r);
  const { action, kind, id } = r.data || {};
  if (
    !['hide', 'undo', 'less', 'reset'].includes(action) ||
    action !== 'reset' &&
      (!kinds.includes(kind) ||
        ['hide', 'undo'].includes(action) && (typeof id !== 'string' || !/^[\w-]{1,128}$/.test(id)))
  ) throw new CampusError('invalid-argument', 'Choose valid recommendation feedback.');
  await db.runTransaction(async (tx) => {
    const ref = prefRef(r.auth.uid), d = (await tx.get(ref)).data() || {};
    let hidden = d.hidden || [], less = d.less || [];
    const key = `${kind}:${id}`;
    if (action === 'reset') {
      hidden = [];
      less = [];
    }
    if (action === 'hide') hidden = [...hidden.filter((v) => v !== key), key].slice(-200);
    if (action === 'undo') hidden = hidden.filter((v) => v !== key);
    if (action === 'less') less = [...new Set([...less, kind])];
    tx.set(ref, { hidden, less, updatedAt: Timestamp.now() }, { merge: true });
  });
  return { saved: true };
}
export async function getRecommendations(r) {
  const a = await account(r), uid = r.auth.uid;
  const [prefs, bookmarks, memberships, requests, conversations, applications] = await Promise.all([
    prefRef(uid).get(),
    db.collection(`accounts/${uid}/savedResources`).get(),
    db.collection(`accounts/${uid}/memberships`).get(),
    db.collection('mentorshipRequests').where('requesterId', '==', uid).where('status', 'in', [
      'Pending',
      'Accepted',
    ]).get(),
    db.collection('conversations').where('participants', 'array-contains', uid).get(),
    db.collection('projectApplications').where('applicantId', '==', uid).get(),
  ]);
  const p = prefs.data() || {},
    interests = p.interests || [],
    hidden = new Set(p.hidden || []),
    less = new Set(p.less || []),
    saved = new Set(bookmarks.docs.map((d) => d.id)),
    joined = new Set(memberships.docs.map((d) => d.id)),
    requested = new Set(requests.docs.map((d) => d.data().mentorId));
  const blocked = new Set(
      conversations.docs.filter((d) => Object.values(d.data().blockedBy || {}).some(Boolean)).flatMap((d) =>
        d.data().participants.filter((p) => p !== uid)
      ),
    ),
    applied = new Set(applications.docs.map((d) => d.data().projectId));
  const skills = String(a.skills || '').split(',').map((s) => s.trim()).filter(Boolean),
    program = norm(String(a.cmsId || '').split('-')[1]);
  const unavailable = [], candidates = [];
  function add(kind, id, d, item) {
    if (hidden.has(`${kind}:${id}`)) return;
    const hay = ` ${
      norm(
        [
          d.title,
          d.name,
          d.description,
          d.bio,
          d.skills,
          d.subject,
          d.category,
          d.department,
          d.mentorshipHelp,
          ...(d.tags || []),
        ].filter(Boolean).join(' '),
      )
    } `;
    let score = 0, reason = 'Explore something new on campus';
    const interest = interests.find((s) => hay.includes(` ${norm(s)} `)),
      skill = skills.find((s) => hay.includes(` ${norm(s)} `));
    if (interest) {
      score += 8;
      reason = `Matches your interest in ${interest}`;
    }
    if (skill) {
      score += 4;
      if (!interest) reason = `Matches your skill: ${skill}`;
    }
    if (norm(a.department) && norm(a.department) === norm(d.department)) {
      score += 3;
      if (!interest && !skill) reason = 'From your department';
    }
    if (kind === 'resource' && program && program === norm(d.course) && a.semester === d.semester) {
      score += 5;
      if (!interest && !skill) reason = 'Relevant to your program and semester';
    }
    if (less.has(kind)) {
      score -= 20;
      reason += ' · Shown less by your preference';
    }
    candidates.push({ ...item, kind, id, reason, score });
  }
  async function section(kind, fn) {
    try {
      await fn();
    } catch (e) {
      unavailable.push(kind);
      console.warn('Recommendation source unavailable', kind, e.code || 'unknown');
    }
  }
  await Promise.all([
    section('resource', async () => {
      const q = await db.collection('resources').where('status','in',['Published','Under Review']).orderBy(
        'createdAt',
        'desc',
      ).limit(40).get();
      for (const d of q.docs) {
        const v = d.data();
        if (v.authorId === uid || saved.has(d.id) || v.fileAvailable !== true) continue;
        add('resource', d.id, v, {
          title: v.title,
          subtitle: v.subject || v.course,
          label: v.type || 'Resource',
        });
      }
    }),
    section('project', async () => {
      const q = await db.collection('projects').where('visibility', '==', 'Published').orderBy(
        'createdAt',
        'desc',
      ).limit(40).get();
      for (const d of q.docs) {
        const v = d.data();
        if (
          v.status !== 'Open' || !Number.isInteger(v.capacity) || applied.has(d.id) || v.ownerId === uid ||
          (v.members || []).includes(uid) || (v.members || []).length >= v.capacity ||
          v.applicationDeadline?.toMillis() <= Date.now()
        ) continue;
        add('project', d.id, v, {
          title: v.title,
          subtitle: String(v.description || '').slice(0, 180),
          label: v.projectType || 'Project',
        });
      }
    }),
    section('community', async () => {
      const q = await db.collection('communities').where('status', '==', 'Active').limit(40).get();
      for (const d of q.docs) {
        const v = d.data();
        if (joined.has(d.id) || !await allowed(r.auth.uid,d.id,false)) continue;
        add('community', d.id, v, {
          title: v.name,
          subtitle: String(v.description || '').slice(0, 180),
          label: v.category || 'Community',
        });
      }
    }),
    section('mentor', async () => {
      if (a.category !== 'Student') return;
      const q = await db.collection('accounts').where('status', '==', 'Active').where('category', 'in', [
        'Alumni',
      ]).limit(40).get();
      // Bound concurrent count queries; eligibility and ranking stay unchanged.
      for (let offset = 0; offset < q.docs.length; offset += 8) {
        await Promise.all(
          q.docs.slice(offset, offset + 8).map(async (d) => {
            const v = d.data();
            if (
              d.id === uid || blocked.has(d.id) || v.mentorshipAvailable === false || requested.has(d.id)
            ) return;
            const active = (await db.collection('mentorshipRequests').where('mentorId', '==', d.id).where(
              'status',
              '==',
              'Accepted',
            ).count().get()).data().count;
            if (active >= (v.mentorshipCapacity ?? 5)) return;
            const mentor = {
              id: d.id,
              name: v.name,
              category: v.category,
              department: v.department || '',
              skills: v.skills || '',
              bio: v.bio || '',
              jobTitle: v.jobTitle || '',
              company: v.company || '',
              help: v.mentorshipHelp || '',
              timings: v.mentorshipTimings || '',
              languages: v.mentorshipLanguages || '',
              mode: v.mentorshipMode || 'Flexible',
              available: true,
              activeMentees: active,
              capacity: v.mentorshipCapacity ?? 5,
            };
            add('mentor', d.id, v, {
              title: v.name,
              subtitle: v.mentorshipHelp || v.skills || v.department || '',
              label: v.category,
              mentor,
            });
          }),
        );
      }
    }),
  ]);
  candidates.sort((a, b) => b.score - a.score || a.id.localeCompare(b.id));
  const counts = {}, items = [], selected = new Set();
  for (const round of [1, 2]) {
    for (const item of candidates) {
      if (
        selected.has(`${item.kind}:${item.id}`) || (counts[item.kind] || 0) >= round ||
        round === 2 && less.has(item.kind)
      ) continue;
      selected.add(`${item.kind}:${item.id}`);
      counts[item.kind] = (counts[item.kind] || 0) + 1;
      const { score, ...safe } = item;
      items.push(safe);
    }
  }
  return { items, interests, less: [...less], hiddenCount: hidden.size, unavailable };
}
