const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {createHash} = require('node:crypto');
const db = getFirestore();
function text(v, max) { if (typeof v !== 'string' || !v.trim() || v.trim().length > max) throw new HttpsError('invalid-argument', 'Complete all resource fields.'); return v.trim(); }
function id(v) { const s = text(v, 128); if (!/^[\w-]+$/.test(s)) throw new HttpsError('invalid-argument', 'Invalid identifier.'); return s; }
function uid(r) { if (!r.auth) throw new HttpsError('unauthenticated', 'Sign in first.'); return r.auth.uid; }
async function active(tx, user) { const a = await tx.get(db.doc(`accounts/${user}`)); if (a.data()?.status !== 'Active') throw new HttpsError('permission-denied', 'Active account required.'); return a.data(); }
function driveLink(input) {
  let u; try { u = new URL(text(input, 2000)); } catch { throw new HttpsError('invalid-argument', 'Enter a valid Google Drive file sharing link.'); }
  const match = u.pathname.match(/^\/file\/d\/([\w-]+)(?:\/view|\/preview)?\/?$/);
  const file = match?.[1] || (u.pathname === '/open' ? u.searchParams.get('id') : null);
  if (u.protocol !== 'https:' || u.hostname !== 'drive.google.com' || u.port || u.username || u.password || !file || !/^[\w-]{10,200}$/.test(file)) throw new HttpsError('invalid-argument', 'Use an HTTPS Google Drive file link, not a folder or another website.');
  const result = new URL(`https://drive.google.com/file/d/${file}/view`);
  const key = u.searchParams.get('resourcekey');
  if (key && /^[\w-]{1,200}$/.test(key)) result.searchParams.set('resourcekey', key);
  return result.toString();
}
exports.saveResource = onCall(async r => {
  const user = uid(r), data = r.data || {}, resourceId = id(data.id);
  const fields = {title: text(data.title, 120), description: text(data.description, 1200), course: text(data.course, 30).toUpperCase(), semester: data.semester, url: driveLink(data.url)};
  if (!/^[A-Z][A-Z0-9 -]{1,29}$/.test(fields.course) || !Number.isInteger(fields.semester) || fields.semester < 1 || fields.semester > 8) throw new HttpsError('invalid-argument', 'Choose semester 1–8 and a valid course.');
  await db.runTransaction(async tx => {
    const a = await active(tx, user), ref = db.doc(`resources/${resourceId}`), existing = await tx.get(ref);
    if (existing.exists && (existing.data().authorId !== user || existing.data().status !== 'Published')) throw new HttpsError('permission-denied', 'Only the owner can edit an available resource.');
    tx.set(ref, {...fields, authorId: user, authorName: a.name, status: 'Published', createdAt: existing.data()?.createdAt || Timestamp.now(), updatedAt: Timestamp.now()});
  });
  return {id: resourceId};
});
exports.removeResource = onCall(async r => {
  const user = uid(r), ref = db.doc(`resources/${id(r.data.id)}`);
  await db.runTransaction(async tx => { await active(tx, user); const d = await tx.get(ref); if (!d.exists || d.data().authorId !== user) throw new HttpsError('permission-denied', 'Only the owner can remove this resource.'); tx.update(ref, {status: 'Removed', updatedAt: Timestamp.now()}); });
  return {removed: true};
});
exports.reportResource = onCall(async r => {
  const user = uid(r), resourceId = id(r.data.id), reason = text(r.data.reason, 500);
  const reportId = createHash('sha256').update(`resource:${user}:${resourceId}`).digest('hex');
  await db.runTransaction(async tx => {
    await active(tx, user);
    const ref = db.doc(`reports/${reportId}`), d = await tx.get(db.doc(`resources/${resourceId}`)), prior = await tx.get(ref);
    if (d.data()?.status !== 'Published') throw new HttpsError('not-found', 'Resource unavailable.');
    if (!prior.exists) tx.create(ref, {type: 'resource', resourceId, reporterId: user, authorId: d.data().authorId, reason, snapshot: `${d.data().title}\n${d.data().description}\n${d.data().url}`, status: 'Open', createdAt: Timestamp.now()});
  });
  return {submitted: true};
});
exports.moderateResource = onCall(async r => {
  const user = uid(r), reportId = id(r.data.reportId), decision = r.data.decision;
  if (r.auth.token.admin !== true) throw new HttpsError('permission-denied', 'Administrator access required.');
  if (!['dismiss', 'remove'].includes(decision)) throw new HttpsError('invalid-argument', 'Invalid decision.');
  await db.runTransaction(async tx => {
    const ref = db.doc(`reports/${reportId}`), report = await tx.get(ref);
    if (report.data()?.type !== 'resource' || report.data().status !== 'Open') throw new HttpsError('failed-precondition', 'Report unavailable or already reviewed.');
    const resource = db.doc(`resources/${report.data().resourceId}`), d = await tx.get(resource);
    if (decision === 'remove' && d.exists) tx.update(resource, {status: 'Removed', updatedAt: Timestamp.now()});
    tx.update(ref, {status: decision === 'remove' ? 'Actioned' : 'Dismissed', resolvedBy: user, resolvedAt: Timestamp.now()});
    tx.create(db.collection('auditLog').doc(), {actor: user, action: `resource-report:${decision}`, target: reportId, timestamp: Timestamp.now()});
  });
  return {reviewed: true};
});
