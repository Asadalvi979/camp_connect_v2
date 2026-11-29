const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const db = getFirestore();

// Add only after all transaction reads. The event and its notification commit
// together; callers' state/idempotency checks prevent duplicate retry alerts.
function notifyEvent(tx, recipient, actor, type, targetId, title, body) {
  if (recipient === actor) return;
  tx.create(db.collection(`accounts/${recipient}/notifications`).doc(), {
    actorId: actor, type, targetId, title, body, read: false,
    createdAt: Timestamp.now(), readAt: null,
  });
}
const markNotificationsRead = onCall(async request => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const ids = request.data?.ids;
  if (!Array.isArray(ids) || ids.length < 1 || ids.length > 100 || ids.some(id => typeof id !== 'string' || !/^[\w-]{1,128}$/.test(id))) throw new HttpsError('invalid-argument', 'Select 1–100 valid notifications.');
  const uid = request.auth.uid;
  await db.runTransaction(async tx => {
    const account = await tx.get(db.doc(`accounts/${uid}`));
    if (account.data()?.status !== 'Active') throw new HttpsError('permission-denied', 'Active account required.');
    const refs = [...new Set(ids)].map(id => db.doc(`accounts/${uid}/notifications/${id}`));
    const snapshots = await tx.getAll(...refs);
    for (const doc of snapshots) if (doc.exists && !doc.data().read) tx.update(doc.ref, {read: true, readAt: Timestamp.now()});
  });
  return {saved: true};
});
module.exports = {notifyEvent, markNotificationsRead};
