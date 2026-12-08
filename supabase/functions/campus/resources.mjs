import { CampusError, db, Timestamp } from './database.mjs';
import { createHash } from 'node:crypto';

function text(v, max) {
  if (typeof v !== 'string' || !v.trim() || v.trim().length > max) {
    throw new CampusError('invalid-argument', 'Complete all resource fields.');
  }
  return v.trim();
}
function id(v) {
  const s = text(v, 128);
  if (!/^[\w-]+$/.test(s)) throw new CampusError('invalid-argument', 'Invalid identifier.');
  return s;
}
function uid(r) {
  if (!r.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  return r.auth.uid;
}
async function active(tx, user) {
  const a = await tx.get(db.doc(`accounts/${user}`));
  if (a.data()?.status !== 'Active') throw new CampusError('permission-denied', 'Active account required.');
  return a.data();
}
function driveLink(input) {
  let u;
  try {
    u = new URL(text(input, 2000));
  } catch {
    throw new CampusError('invalid-argument', 'Enter a valid Google Drive file sharing link.');
  }
  const match = u.pathname.match(/^\/file\/d\/([\w-]+)(?:\/view|\/preview)?\/?$/);
  const file = match?.[1] || (u.pathname === '/open' ? u.searchParams.get('id') : null);
  if (
    u.protocol !== 'https:' || u.hostname !== 'drive.google.com' || u.port || u.username || u.password ||
    !file || !/^[\w-]{10,200}$/.test(file)
  ) {
    throw new CampusError(
      'invalid-argument',
      'Use an HTTPS Google Drive file link, not a folder or another website.',
    );
  }
  const result = new URL(`https://drive.google.com/file/d/${file}/view`);
  const key = u.searchParams.get('resourcekey');
  if (key && /^[\w-]{1,200}$/.test(key)) result.searchParams.set('resourcekey', key);
  return result.toString();
}
export async function saveResource(r) {
  const user = uid(r), data = r.data || {}, resourceId = id(data.id);
  const fields = {
    title: text(data.title, 120),
    description: text(data.description, 1200),
    course: text(data.course, 30).toUpperCase(),
    semester: data.semester,
    url: driveLink(data.url),
  };
  if (
    !/^[A-Z][A-Z0-9 -]{1,29}$/.test(fields.course) || !Number.isInteger(fields.semester) ||
    fields.semester < 1 || fields.semester > 8
  ) throw new CampusError('invalid-argument', 'Choose semester 1–8 and a valid course.');
  const metadata = {};
  for (const [key, max] of [['subject', 100], ['department', 100], ['academicSession', 30]]) {
    if (data[key] !== undefined) {
      if (typeof data[key] !== 'string' || data[key].trim().length > max) {
        throw new CampusError('invalid-argument', 'Check resource metadata lengths.');
      }
      metadata[key] = data[key].trim();
    }
  }
  if (data.type !== undefined) {
    if (
      !['Notes', 'Slides', 'Past Papers', 'Assignment Guide', 'Books / References', 'Other'].includes(
        data.type,
      )
    ) throw new CampusError('invalid-argument', 'Choose a valid resource type.');
    metadata.type = data.type;
  }
  if (data.tags !== undefined) {
    if (
      !Array.isArray(data.tags) || data.tags.length > 8 ||
      data.tags.some((v) => typeof v !== 'string' || !v.trim() || v.trim().length > 30)
    ) throw new CampusError('invalid-argument', 'Use up to 8 tags of 30 characters each.');
    metadata.tags = [...new Set(data.tags.map((v) => v.trim()))];
  }
  await db.runTransaction(async (tx) => {
    const a = await active(tx, user), ref = db.doc(`resources/${resourceId}`), existing = await tx.get(ref);
    if (existing.exists && (existing.data().authorId !== user || existing.data().status !== 'Published')) {
      throw new CampusError('permission-denied', 'Only the owner can edit an available resource.');
    }
    tx.set(ref, {
      type: 'Other',
      subject: '',
      department: '',
      academicSession: '',
      tags: [],
      ...existing.data(),
      ...fields,
      ...metadata,
      authorCategory: a.category,
      authorId: user,
      authorName: a.name,
      status: 'Published',
      createdAt: existing.data()?.createdAt || Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
  });
  return { id: resourceId };
}
export async function removeResource(r) {
  const user = uid(r), ref = db.doc(`resources/${id(r.data.id)}`);
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const d = await tx.get(ref);
    if (!d.exists || d.data().authorId !== user) {
      throw new CampusError('permission-denied', 'Only the owner can remove this resource.');
    }
    tx.update(ref, { status: 'Removed', updatedAt: Timestamp.now() });
  });
  return { removed: true };
}
export async function reportResource(r) {
  const user = uid(r), resourceId = id(r.data.id), reason = text(r.data.reason, 500);
  const reportId = createHash('sha256').update(`resource:${user}:${resourceId}`).digest('hex');
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const ref = db.doc(`reports/${reportId}`),
      d = await tx.get(db.doc(`resources/${resourceId}`)),
      prior = await tx.get(ref);
    if (d.data()?.status !== 'Published') throw new CampusError('not-found', 'Resource unavailable.');
    if (!prior.exists || prior.data().status !== 'Open') {
      tx.set(ref, {
        type: 'resource',
        resourceId,
        reporterId: user,
        authorId: d.data().authorId,
        reason,
        snapshot: `${d.data().title}\n${d.data().description}\n${d.data().url}`,
        status: 'Open',
        createdAt: Timestamp.now(),
      });
    }
  });
  return { submitted: true };
}
export async function moderateResource(r) {
  const user = uid(r), reportId = id(r.data.reportId), decision = r.data.decision;
  if (r.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  if (!['dismiss', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`), report = await tx.get(ref);
    if (report.data()?.type !== 'resource' || report.data().status !== 'Open') {
      throw new CampusError('failed-precondition', 'Report unavailable or already reviewed.');
    }
    const resource = db.doc(`resources/${report.data().resourceId}`), d = await tx.get(resource);
    if (decision === 'remove' && d.exists) {
      tx.update(resource, { status: 'Removed', updatedAt: Timestamp.now() });
    }
    tx.update(ref, {
      status: decision === 'remove' ? 'Actioned' : 'Dismissed',
      resolvedBy: user,
      resolvedAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor: user,
      action: `resource-report:${decision}`,
      target: reportId,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}

// Bookmarks store identifiers only; saved listings always resolve current published data.
export async function setResourceSaved(r) {
  const user = uid(r), resourceId = id(r.data.id);
  if (typeof r.data.saved !== 'boolean') {
    throw new CampusError('invalid-argument', 'Choose whether to save this resource.');
  }
  await db.runTransaction(async (tx) => {
    await active(tx, user);
    const ref = db.doc(`accounts/${user}/savedResources/${resourceId}`), prior = await tx.get(ref);
    const resource = await tx.get(db.doc(`resources/${resourceId}`));
    if (r.data.saved && resource.data()?.status !== 'Published') {
      throw new CampusError('not-found', 'Resource is no longer available.');
    }
    if (r.data.saved && !prior.exists) tx.create(ref, { resourceId, createdAt: Timestamp.now() });
    if (!r.data.saved && prior.exists) tx.delete(ref);
  });
  return { saved: r.data.saved };
}
export async function listSavedResources(r) {
  const user = uid(r);
  await db.runTransaction(async (tx) => active(tx, user));
  let query = db.collection(`accounts/${user}/savedResources`).orderBy('__name__').limit(30);
  if (r.data?.cursor) query = query.startAfter(id(r.data.cursor));
  const bookmarks = await query.get();
  const resources = bookmarks.empty
    ? []
    : await db.getAll(...bookmarks.docs.map((d) => db.doc(`resources/${d.id}`)));
  return {
    resources: resources.map((d) =>
      d.data()?.status === 'Published'
        ? {
          ...d.data(),
          id: d.id,
          createdAt: d.data().createdAt?.toMillis() ?? null,
          updatedAt: d.data().updatedAt?.toMillis() ?? null,
        }
        : { id: d.id, unavailable: true }
    ),
    cursor: bookmarks.size === 30 ? bookmarks.docs.at(-1).id : null,
  };
}
export async function getResourceAuthor(r) {
  const user = uid(r), resourceId = id(r.data.id);
  return db.runTransaction(async (tx) => {
    await active(tx, user);
    const resource = await tx.get(db.doc(`resources/${resourceId}`));
    if (resource.data()?.status !== 'Published') throw new CampusError('not-found', 'Resource unavailable.');
    const author = await tx.get(db.doc(`accounts/${resource.data().authorId}`));
    if (author.data()?.status !== 'Active') {
      throw new CampusError('not-found', 'Uploader profile unavailable.');
    }
    const a = author.data();
    return {
      id: author.id,
      name: a.name,
      category: a.category,
      department: a.department || '',
      bio: a.bio || '',
      skills: a.skills || '',
      jobTitle: a.jobTitle || '',
      company: a.company || '',
    };
  });
}
