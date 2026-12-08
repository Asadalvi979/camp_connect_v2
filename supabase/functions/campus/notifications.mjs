import { CampusError, db, Timestamp } from './database.mjs';

// Add only after all transaction reads. The event and its notification commit
// together; callers' state/idempotency checks prevent duplicate retry alerts.
export function notifyEvent(tx, recipient, actor, type, targetId, title, body) {
  if (recipient === actor) return;
  tx.create(db.collection(`accounts/${recipient}/notifications`).doc(), {
    actorId: actor,
    type,
    targetId,
    title,
    body,
    read: false,
    createdAt: Timestamp.now(),
    readAt: null,
  });
}
export async function markNotificationsRead(request) {
  if (!request.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  const ids = request.data?.ids;
  if (
    !Array.isArray(ids) || ids.length < 1 || ids.length > 100 ||
    ids.some((id) => typeof id !== 'string' || !/^[\w-]{1,128}$/.test(id))
  ) throw new CampusError('invalid-argument', 'Select 1–100 valid notifications.');
  const uid = request.auth.uid;
  await db.runTransaction(async (tx) => {
    const account = await tx.get(db.doc(`accounts/${uid}`));
    if (!account.exists) throw new CampusError('permission-denied', 'Campus account required.');
    const refs = [...new Set(ids)].map((id) => db.doc(`accounts/${uid}/notifications/${id}`));
    const snapshots = await tx.getAll(...refs);
    if (
      account.data().status !== 'Active' &&
      snapshots.some((doc) => !doc.exists || doc.data().type !== 'account')
    ) {
      throw new CampusError(
        'permission-denied',
        'Only account updates are available until your account is active.',
      );
    }
    for (const doc of snapshots) {
      if (doc.exists && !doc.data().read) tx.update(doc.ref, { read: true, readAt: Timestamp.now() });
    }
  });
  return { saved: true };
}
