const {getFirestore, Timestamp, FieldPath} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {onSchedule} = require('firebase-functions/v2/scheduler');
const {createHash} = require('node:crypto');
const {notifyEvent} = require('./notifications');
const db = getFirestore();
function admin(r) {if (!r.auth || r.auth.token.admin !== true) throw new HttpsError('permission-denied', 'Administrator access required.'); return r.auth.uid;}
function text(v, max) {if (typeof v !== 'string' || !v.trim() || v.trim().length > max) throw new HttpsError('invalid-argument', 'Complete the required fields within their limits.'); return v.trim();}
function id(v) {const s = text(v, 128); if (!/^[\w-]+$/.test(s)) throw new HttpsError('invalid-argument', 'Invalid identifier.'); return s;}
exports.setMemberStatus = onCall(async r => {
  const actor = admin(r), uid = id(r.data.uid), next = r.data.status, reason = text(r.data.reason, 500), operationId = id(r.data.operationId);
  if (uid === actor || (await getAuth().getUser(uid)).customClaims?.admin === true) throw new HttpsError('permission-denied', 'Administrator accounts are protected from these member controls.');
  if (!['Active','Suspended','Deactivated'].includes(next) || !Number.isInteger(r.data.version)) throw new HttpsError('invalid-argument', 'Choose a valid account action.');
  await db.runTransaction(async tx => {
    const ref = db.doc(`accounts/${uid}`), doc = await tx.get(ref), data = doc.data();
    if (!data) throw new HttpsError('not-found', 'Account unavailable.');
    if (data.lastStatusOperation === operationId) return;
    if ((data.statusVersion || 0) !== r.data.version) throw new HttpsError('aborted', 'This account changed. Review the latest details and try again.');
    if (!['Active','Suspended','Deactivated'].includes(data.status) || data.status === next) throw new HttpsError('failed-precondition', 'This action is not available for the current status. Use Verification for pending alumni.');
    tx.update(ref, {status: next, statusReason: reason, statusVersion: (data.statusVersion || 0) + 1, lastStatusOperation: operationId, statusChangedAt: Timestamp.now()});
    notifyEvent(tx, uid, actor, 'account', uid, `Account ${next === 'Active' ? 'reactivated' : next.toLowerCase()}`, 'Open your account status for details from administration.');
    tx.create(db.collection('auditLog').doc(), {actor, action: `account:${next}`, target: uid, reason, timestamp: Timestamp.now()});
  });
  return {saved: true};
});
exports.saveAnnouncement = onCall(async r => {
  const actor = admin(r), input = r.data, announcementId = id(input.id), title = text(input.title, 120), body = text(input.body, 4000), status = input.status, operationId = id(input.operationId);
  const type = input.type ?? 'General';
  const priority = input.priority ?? 'Normal';
  const issuedBy = text(input.issuedBy ?? 'Campus Administration', 100);
  if (!['Academic','Event','Deadline','Career','General'].includes(type) || !['Normal','Urgent'].includes(priority)) throw new HttpsError('invalid-argument', 'Choose a valid type and priority.');
  const actionLabel = input.actionLabel == null || input.actionLabel === '' ? '' : text(input.actionLabel, 40);
  const actionUrl = input.actionUrl == null || input.actionUrl === '' ? '' : text(input.actionUrl, 500);
  if (Boolean(actionLabel) !== Boolean(actionUrl) || (actionUrl && (!/^https:\/\/[^\s/]+/i.test(actionUrl) || /^https:\/\/[^\s/]*@/i.test(actionUrl)))) throw new HttpsError('invalid-argument', 'Use an HTTPS action link with a button label.');
  const parseDate = (value, key) => {
    if (value == null || value === '') return null;
    if (typeof value !== 'string' || !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(value) || !Number.isFinite(Date.parse(value))) throw new HttpsError('invalid-argument', `Choose a valid ${key}.`);
    return Timestamp.fromDate(new Date(value));
  };
  const scheduledAt = parseDate(input.scheduledAt, 'publish time');
  const expiresAt = parseDate(input.expiresAt, 'expiry time');
  if (status === 'Scheduled' && (!scheduledAt || scheduledAt.toMillis() <= Date.now())) throw new HttpsError('invalid-argument', 'Choose a future publish time.');
  if (expiresAt && expiresAt.toMillis() <= Math.max(Date.now(), scheduledAt?.toMillis() || 0)) throw new HttpsError('invalid-argument', 'Expiry must be after publication.');
  const audience = [...new Set(Array.isArray(input.audience) ? input.audience : [])];
  if (!['Draft','Scheduled','Published','Withdrawn','Expired'].includes(status) || !Number.isInteger(input.version) || !audience.length || audience.some(a => !['Junior Student','Senior Student','Alumni'].includes(a))) throw new HttpsError('invalid-argument', 'Select an audience and valid publication status.');
  await db.runTransaction(async tx => {
    const ref = db.doc(`announcements/${announcementId}`), doc = await tx.get(ref), old = doc.data();
    if (old?.lastOperation === operationId) return;
    if ((old?.version || 0) !== input.version) throw new HttpsError('aborted', 'Announcement changed. Reopen it before saving.');
    if (['Withdrawn','Expired'].includes(old?.status) || (old?.status === 'Published' && !['Published','Withdrawn'].includes(status)) || (!old && ['Withdrawn','Expired'].includes(status)) || status === 'Expired') throw new HttpsError('failed-precondition', 'This publication transition is not available.');
    if (old?.status === 'Published' && JSON.stringify([...old.audience].sort()) !== JSON.stringify([...audience].sort())) throw new HttpsError('failed-precondition', 'The audience is fixed after publishing. Create a new announcement for a different audience.');
    const publishing = status === 'Published' && old?.status !== 'Published';
    tx.set(ref, {title, body, audience, type, priority, issuedBy, actionLabel, actionUrl, scheduledAt: status === 'Scheduled' ? scheduledAt : null, expiresAt, status, version: (old?.version || 0) + 1, lastOperation: operationId, createdBy: old?.createdBy || actor, updatedBy: actor, createdAt: old?.createdAt || Timestamp.now(), updatedAt: Timestamp.now(), publishedAt: publishing ? Timestamp.now() : old?.publishedAt || null});
    tx.create(db.collection('auditLog').doc(), {actor, action: `announcement:${status}`, target: announcementId, timestamp: Timestamp.now()});
    if (publishing) tx.create(db.doc(`announcementDeliveries/${announcementId}`), {announcementId, actor, cursor: null, status: 'Pending'});
  });
  return {saved: true};
});
// Durable, bounded fan-out. Each page and its next page commit atomically.
// Deterministic inbox IDs and completed-task guards make trigger retries safe.
async function deliverAnnouncement(taskId) {
  await db.runTransaction(async tx => {
    const ref = db.doc(`announcementDeliveries/${taskId}`), task = await tx.get(ref);
    if (!task.exists || task.data().status !== 'Pending') return;
    const {announcementId, actor, cursor} = task.data(), announcement = await tx.get(db.doc(`announcements/${announcementId}`));
    if (announcement.data()?.status !== 'Published') {tx.update(ref, {status:'Cancelled'}); return;}
    let query = db.collection('accounts').orderBy(FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const accounts = await tx.get(query);
    for (const a of accounts.docs) {
      if (a.id === actor || a.data().status !== 'Active' || !announcement.data().audience.includes(a.data().category)) continue;
      tx.create(db.doc(`accounts/${a.id}/notifications/announcement-${announcementId}`), {actorId: actor, type:'announcement', targetId:announcementId, title:'New campus announcement', body:'An official announcement is available for your student group.', read:false, readAt:null, createdAt:Timestamp.now()});
    }
    if (accounts.size === 100) {
      const nextCursor = accounts.docs.at(-1).id, nextId = createHash('sha256').update(`${announcementId}:${nextCursor}`).digest('hex');
      tx.create(db.doc(`announcementDeliveries/${nextId}`), {announcementId, actor, cursor:nextCursor, status:'Pending'});
    }
    tx.update(ref, {status:'Complete', completedAt:Timestamp.now()});
  });
}
exports.deliverAnnouncementPage = onDocumentCreated({document:'announcementDeliveries/{taskId}', retry:true}, event => deliverAnnouncement(event.params.taskId));
// Kept separate from exported Cloud Functions for deterministic emulator tests.
exports._deliverAnnouncementForTest = deliverAnnouncement;

// Scheduled publishing and expiry run server-side so visibility does not depend on an admin browser.
async function processAnnouncementTimers(now = Timestamp.now()) {
  const due = await db.collection('announcements').where('status', '==', 'Scheduled').where('scheduledAt', '<=', now).limit(50).get();
  for (const doc of due.docs) await db.runTransaction(async tx => {
    const ref = doc.ref, current = (await tx.get(ref)).data();
    if (current?.status !== 'Scheduled' || current.scheduledAt?.toMillis() > now.toMillis()) return;
    if (current.expiresAt && current.expiresAt.toMillis() <= now.toMillis()) {
      tx.update(ref, {status:'Expired', updatedAt:now, version:(current.version || 0)+1}); return;
    }
    tx.update(ref, {status:'Published', publishedAt:now, updatedAt:now, scheduledAt:null, version:(current.version || 0)+1});
    tx.create(db.doc(`announcementDeliveries/${doc.id}`), {announcementId:doc.id, actor:current.createdBy, cursor:null, status:'Pending'});
    tx.create(db.collection('auditLog').doc(), {actor:'system', action:'announcement:Published', target:doc.id, timestamp:now});
  });
  const expired = await db.collection('announcements').where('status', '==', 'Published').where('expiresAt', '<=', now).limit(50).get();
  for (const doc of expired.docs) await db.runTransaction(async tx => {
    const current = (await tx.get(doc.ref)).data();
    if (current?.status !== 'Published' || current.expiresAt?.toMillis() > now.toMillis()) return;
    tx.update(doc.ref, {status:'Expired', updatedAt:now, version:(current.version || 0)+1});
    tx.create(db.collection('auditLog').doc(), {actor:'system', action:'announcement:Expired', target:doc.id, timestamp:now});
  });
}
exports.processAnnouncementTimers = onSchedule('every 1 minutes', async () => processAnnouncementTimers());
exports._processAnnouncementTimersForTest = processAnnouncementTimers;
