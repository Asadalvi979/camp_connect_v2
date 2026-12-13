import {allowed} from './community_governance.mjs';
import { CampusError, db, Timestamp } from './database.mjs';

const millis = (v) => v?.toMillis?.() ?? null;
export async function getHomeOverview(r) {
  if (!r.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  const uid = r.auth.uid, account = await db.doc(`accounts/${uid}`).get();
  if (account.data()?.status !== 'Active') {
    throw new CampusError('permission-denied', 'An active campus account is required.');
  }
  const unavailable = [],
    result = { actions: [], sessions: [], activity: [], projects: [], saved: [], applications: [] };
  async function section(key, fn) {
    try {
      await fn();
    } catch (e) {
      unavailable.push(key);
      console.warn(`Home section unavailable: ${key}`, e.code || 'unknown');
    }
  }
  await Promise.all([
    section('messages', async () => {
      const rows = await db.collection('conversations').where('participants', 'array-contains', uid).orderBy(
        'updatedAt',
        'desc',
      ).limit(30).get();
      for (const d of rows.docs) {
        const v = d.data();
        if (
          v.status === 'Pending' && v.recipientId === uid && !Object.values(v.blockedBy || {}).some(Boolean)
        ) {
          result.actions.push({
            kind: 'messages',
            title: 'Review message request',
            subtitle: v.names?.[v.requesterId] || 'Campus member',
            updatedAt: millis(v.updatedAt),
          });
        }
      }
    }),
    section('mentorship', async () => {
      const lists = await Promise.all(
        ['requesterId', 'mentorId'].map((field) =>
          db.collection('mentorshipRequests').where(field, '==', uid).orderBy('updatedAt', 'desc').limit(12)
            .get()
        ),
      );
      const unique = new Map(lists.flatMap((q) => q.docs).map((d) => [d.id, d]));
      for (const d of unique.values()) {
        const v = d.data();
        if (v.status === 'Pending' && v.mentorId === uid) {
          result.actions.push({
            kind: 'mentorship',
            title: 'Review mentorship request',
            subtitle: v.requesterName,
            updatedAt: millis(v.updatedAt),
          });
        }
      }
      await Promise.all(
        [...unique.values()].filter((d) => d.data().status === 'Accepted').map(async (d) => {
          const v = d.data(), peerName = v.mentorId === uid ? v.requesterName : v.mentorName;
          const rows = await d.ref.collection('sessions').where('status', 'in', ['Proposed', 'Confirmed'])
            .where('startsAt', '>=', Timestamp.now()).orderBy('startsAt').limit(3).get();
          for (const row of rows.docs) {
            const s = row.data();
            const session = {
              kind: 'session',
              id: d.id,
              title: s.title,
              subtitle: peerName,
              startsAt: millis(s.startsAt),
              status: s.status,
              mode: s.mode,
              durationMinutes: s.durationMinutes,
            };
            result.sessions.push(session);
            if (s.status === 'Proposed' && s.proposedBy !== uid) {
              result.actions.push({
                ...session,
                title: 'Confirm session time',
                updatedAt: millis(s.updatedAt),
              });
            }
          }
        }),
      );
    }),
    section('communities', async () => {
      // The production overview already gets its feed from campus_home_feed.
      if (r.data?.contextOnly === true) return;
      const memberships = await db.collection(`accounts/${uid}/memberships`).orderBy('joinedAt', 'desc')
        .limit(12).get();
      await Promise.all(memberships.docs.map(async (member) => {
        const c = await db.doc(`communities/${member.id}`).get();
        if (c.data()?.status !== 'Active' || !await allowed(uid,member.id)) return;
        const posts = await db.accountQuery(`select r.data from campus_private.community_posts p
          join public.campus_records r on r.collection='communities/'||p.community_id||'/posts' and r.id=p.id
          where p.community_id=$1 and p.state='Published' and campus_private.community_access($2,p.community_id,true)
          order by p.created_ms desc nulls last,p.id limit 2`,[c.id,uid]);
        for (const {data:v} of posts) {
          result.activity.push({
            kind: 'community',
            id: c.id,
            title: c.data().name,
            subtitle: v.content?.slice(0, 240) || v.title || (v.photoPaths?.length ?
              (v.photoPaths.length === 1 ? 'Shared a photo' : `Shared ${v.photoPaths.length} photos`) : ''),
            authorName: v.authorName,
            createdAt: Number(v.createdAt),
          });
        }
      }));
    }),
    section('projects', async () => {
      const projects = await db.collection('projects').where('members', 'array-contains', uid).where(
        'visibility',
        '==',
        'Published',
      ).where('status', 'in', ['Open', 'Closed']).orderBy('updatedAt', 'desc').limit(6).get();
      result.projects = projects.docs.map((d) => ({
        kind: 'project',
        id: d.id,
        title: d.data().title,
        subtitle: d.data().status,
        status: d.data().status,
      }));
      const incoming = await db.collection('projectApplications').where('ownerId', '==', uid).where(
        'status',
        '==',
        'Pending',
      ).orderBy('updatedAt', 'desc').limit(4).get();
      for (const d of incoming.docs) {
        const v = d.data(), p = await db.doc(`projects/${v.projectId}`).get();
        if (p.data()?.visibility === 'Published' && p.data().ownerId === uid) {
          result.actions.push({
            kind: 'project',
            id: v.projectId,
            title: 'Review project application',
            subtitle: v.projectTitle,
            updatedAt: millis(v.updatedAt),
          });
        }
      }
      const applications = await db.collection('projectApplications').where('applicantId', '==', uid).orderBy(
        'updatedAt',
        'desc',
      ).limit(4).get();
      for (const d of applications.docs) {
        const v = d.data(), p = await db.doc(`projects/${v.projectId}`).get();
        if (p.data()?.visibility === 'Published') {
          result.applications.push({
            kind: 'applications',
            title: v.projectTitle,
            subtitle: v.status,
            updatedAt: millis(v.updatedAt),
          });
        }
      }
    }),
    section('saved', async () => {
      const bookmarks = await db.collection(`accounts/${uid}/savedResources`).orderBy('createdAt', 'desc')
        .limit(6).get();
      if (bookmarks.empty) return;
      const rows = await db.getAll(...bookmarks.docs.map((d) => db.doc(`resources/${d.id}`)));
      result.saved = rows.filter((d) => ['Published','Under Review'].includes(d.data()?.status)).map((d) => ({
        kind: 'resource',
        id: d.id,
        title: d.data().title,
        subtitle: [d.data().subject, d.data().course].filter(Boolean).join(' · '),
      }));
    }),
  ]);
  result.actions.sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0));
  result.actions = result.actions.slice(0, 6);
  result.sessions.sort((a, b) => a.startsAt - b.startsAt);
  result.sessions = result.sessions.slice(0, 4);
  result.activity.sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0));
  result.activity = result.activity.slice(0, 6);
  return { ...result, unavailable, generatedAt: Date.now() };
}
