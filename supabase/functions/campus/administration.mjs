import { CampusError, db, Timestamp } from './database.mjs';
import { notifyEvent } from './notifications.mjs';

function admin(r) {
  if (!r.auth || r.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  return r.auth.uid;
}
function text(v, max) {
  if (typeof v !== 'string' || !v.trim() || v.trim().length > max) {
    throw new CampusError('invalid-argument', 'Complete the required fields within their limits.');
  }
  return v.trim();
}
function id(v) {
  const s = text(v, 128);
  if (!/^[\w-]+$/.test(s)) throw new CampusError('invalid-argument', 'Invalid identifier.');
  return s;
}
export async function setMemberStatus(r) {
  const actor = admin(r),
    uid = id(r.data.uid),
    next = r.data.status,
    reason = text(r.data.reason, 500),
    operationId = id(r.data.operationId);
  if (uid === actor || await db.isAdministrator(uid)) {
    throw new CampusError(
      'permission-denied',
      'Administrator accounts are protected from these member controls.',
    );
  }
  if (!['Active', 'Suspended', 'Deactivated'].includes(next) || !Number.isInteger(r.data.version)) {
    throw new CampusError('invalid-argument', 'Choose a valid account action.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`accounts/${uid}`), doc = await tx.get(ref), data = doc.data();
    if (!data) throw new CampusError('not-found', 'Account unavailable.');
    if (data.lastStatusOperation === operationId) return;
    if ((data.statusVersion || 0) !== r.data.version) {
      throw new CampusError('aborted', 'This account changed. Review the latest details and try again.');
    }
    if (!['Active', 'Suspended', 'Deactivated'].includes(data.status) || data.status === next) {
      throw new CampusError(
        'failed-precondition',
        'This action is not available for the current status. Use Verification for pending alumni.',
      );
    }
    tx.update(ref, {
      status: next,
      statusReason: reason,
      statusVersion: (data.statusVersion || 0) + 1,
      lastStatusOperation: operationId,
      statusChangedAt: Timestamp.now(),
    });
    notifyEvent(
      tx,
      uid,
      actor,
      'account',
      uid,
      `Account ${next === 'Active' ? 'reactivated' : next.toLowerCase()}`,
      'Open your account status for details from administration.',
    );
    tx.create(db.collection('auditLog').doc(), {
      actor,
      action: `account:${next}`,
      target: uid,
      reason,
      timestamp: Timestamp.now(),
    });
  });
  return { saved: true };
}
export async function saveAnnouncement(r) {
  const actor = admin(r),
    input = r.data,
    announcementId = id(input.id),
    title = text(input.title, 120),
    body = text(input.body, 4000),
    status = input.status,
    operationId = id(input.operationId);
  const type = input.type ?? 'General';
  const priority = input.priority ?? 'Normal';
  const issuedBy = text(input.issuedBy ?? 'Campus Administration', 100);
  if (
    !['Academic', 'Event', 'Deadline', 'Career', 'General'].includes(type) ||
    !['Normal', 'Urgent'].includes(priority)
  ) throw new CampusError('invalid-argument', 'Choose a valid type and priority.');
  const actionLabel = input.actionLabel == null || input.actionLabel === ''
    ? ''
    : text(input.actionLabel, 40);
  const actionUrl = input.actionUrl == null || input.actionUrl === '' ? '' : text(input.actionUrl, 500);
  if (
    Boolean(actionLabel) !== Boolean(actionUrl) ||
    (actionUrl && (!/^https:\/\/[^\s/]+/i.test(actionUrl) || /^https:\/\/[^\s/]*@/i.test(actionUrl)))
  ) throw new CampusError('invalid-argument', 'Use an HTTPS action link with a button label.');
  const parseDate = (value, key) => {
    if (value == null || value === '') return null;
    if (
      typeof value !== 'string' || !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(value) ||
      !Number.isFinite(Date.parse(value))
    ) throw new CampusError('invalid-argument', `Choose a valid ${key}.`);
    return Timestamp.fromDate(new Date(value));
  };
  const scheduledAt = parseDate(input.scheduledAt, 'publish time');
  const expiresAt = parseDate(input.expiresAt, 'expiry time');
  if (status === 'Scheduled' && (!scheduledAt || scheduledAt.toMillis() <= Date.now())) {
    throw new CampusError('invalid-argument', 'Choose a future publish time.');
  }
  if (expiresAt && expiresAt.toMillis() <= Math.max(Date.now(), scheduledAt?.toMillis() || 0)) {
    throw new CampusError('invalid-argument', 'Expiry must be after publication.');
  }
  const audience = [...new Set(Array.isArray(input.audience) ? input.audience : [])];
  if (
    !['Draft', 'Scheduled', 'Published', 'Withdrawn', 'Expired'].includes(status) ||
    !Number.isInteger(input.version) || !audience.length ||
    audience.some((a) => !['Junior Student', 'Senior Student', 'Alumni'].includes(a))
  ) throw new CampusError('invalid-argument', 'Select an audience and valid publication status.');
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`announcements/${announcementId}`), doc = await tx.get(ref), old = doc.data();
    if (old?.lastOperation === operationId) return;
    if ((old?.version || 0) !== input.version) {
      throw new CampusError('aborted', 'Announcement changed. Reopen it before saving.');
    }
    if (
      ['Withdrawn', 'Expired'].includes(old?.status) ||
      (old?.status === 'Published' && !['Published', 'Withdrawn'].includes(status)) ||
      (!old && ['Withdrawn', 'Expired'].includes(status)) || status === 'Expired'
    ) throw new CampusError('failed-precondition', 'This publication transition is not available.');
    if (
      old?.status === 'Published' &&
      JSON.stringify([...old.audience].sort()) !== JSON.stringify([...audience].sort())
    ) {
      throw new CampusError(
        'failed-precondition',
        'The audience is fixed after publishing. Create a new announcement for a different audience.',
      );
    }
    const publishing = status === 'Published' && old?.status !== 'Published';
    tx.set(ref, {
      title,
      body,
      audience,
      type,
      priority,
      issuedBy,
      actionLabel,
      actionUrl,
      scheduledAt: status === 'Scheduled' ? scheduledAt : null,
      expiresAt,
      status,
      version: (old?.version || 0) + 1,
      lastOperation: operationId,
      createdBy: old?.createdBy || actor,
      updatedBy: actor,
      createdAt: old?.createdAt || Timestamp.now(),
      updatedAt: Timestamp.now(),
      publishedAt: publishing ? Timestamp.now() : old?.publishedAt || null,
    });
    tx.create(db.collection('auditLog').doc(), {
      actor,
      action: `announcement:${status}`,
      target: announcementId,
      timestamp: Timestamp.now(),
    });
  });
  return { saved: true };
}
