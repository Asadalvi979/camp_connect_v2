import { CampusError, db, Timestamp } from './database.mjs';
import { notifyEvent } from './notifications.mjs';

function text(v, max, optional = false) {
  if (typeof v !== 'string' || (!optional && !v.trim()) || v.trim().length > max) {
    throw new CampusError('invalid-argument', 'Complete the session fields within their limits.');
  }
  return v.trim();
}
function id(v) {
  const s = text(v, 128);
  if (!/^[\w-]+$/.test(s)) throw new CampusError('invalid-argument', 'Invalid identifier.');
  return s;
}
async function access(tx, r, mentorshipId) {
  if (!r.auth) throw new CampusError('unauthenticated', 'Sign in first.');
  const ref = db.doc(`mentorshipRequests/${mentorshipId}`), doc = await tx.get(ref), user = r.auth.uid;
  if (!doc.exists || ![doc.data().mentorId, doc.data().requesterId].includes(user)) {
    throw new CampusError('permission-denied', 'This mentorship is private.');
  }
  const data = doc.data();
  const accounts = await tx.getAll(
    db.doc(`accounts/${user}`),
    db.doc(`accounts/${user === data.mentorId ? data.requesterId : data.mentorId}`),
  );
  if (accounts[0].data()?.status !== 'Active') {
    throw new CampusError('permission-denied', 'Active account required.');
  }
  return {
    ref,
    data,
    user,
    peerActive: accounts[1].data()?.status === 'Active',
    peer: user === data.mentorId ? data.requesterId : data.mentorId,
  };
}
function version(doc, expected) {
  if (doc.exists ? expected !== doc.data().version : expected !== 0) {
    throw new CampusError(
      'failed-precondition',
      'This session changed. Close this form and reopen the latest session.',
    );
  }
}
export async function proposeMentorshipSession(r) {
  const input = r.data || {}, mentorshipId = id(input.mentorshipId), sessionId = id(input.id);
  const title = text(input.title, 120), goals = text(input.goals, 1000), mode = input.mode;
  if (
    !['Online', 'On campus'].includes(mode) || !Number.isInteger(input.durationMinutes) ||
    ![15, 30, 45, 60, 90, 120].includes(input.durationMinutes)
  ) throw new CampusError('invalid-argument', 'Choose a meeting mode and duration.');
  if (
    typeof input.startsAt !== 'string' || !/T.*(Z|[+-]\d{2}:\d{2})$/.test(input.startsAt) ||
    !Number.isFinite(Date.parse(input.startsAt))
  ) throw new CampusError('invalid-argument', 'Choose a date and time with a time zone.');
  const millis = Date.parse(input.startsAt);
  if (millis <= Date.now() || millis > Date.now() + 366 * 86400000) {
    throw new CampusError('invalid-argument', 'Choose a future time within the next year.');
  }
  const location = mode === 'On campus' ? text(input.location, 200) : '';
  const meetingUrl = mode === 'Online' ? text(input.meetingUrl ?? '', 500, true) : '';
  if (meetingUrl) {
    let url;
    try {
      url = new URL(meetingUrl);
    } catch (_) {
      throw new CampusError('invalid-argument', 'Use a valid HTTPS meeting link.');
    }
    if (url.protocol !== 'https:' || !url.hostname || url.username || url.password) {
      throw new CampusError('invalid-argument', 'Use a valid HTTPS meeting link.');
    }
  }
  await db.runTransaction(async (tx) => {
    const a = await access(tx, r, mentorshipId),
      ref = a.ref.collection('sessions').doc(sessionId),
      existing = await tx.get(ref);
    if (a.data.status !== 'Accepted' || !a.peerActive) {
      throw new CampusError('failed-precondition', 'An active, accepted mentorship is required.');
    }
    version(existing, input.version);
    if (existing.exists && !['Proposed', 'Confirmed'].includes(existing.data().status)) {
      throw new CampusError(
        'failed-precondition',
        'Create a new session instead of changing a finished session.',
      );
    }
    const active = await tx.get(
      a.ref.collection('sessions').where('status', 'in', ['Proposed', 'Confirmed']),
    );
    if (active.size >= 20 && !existing.exists) {
      throw new CampusError('resource-exhausted', 'Resolve existing sessions before proposing more.');
    }
    const end = millis + input.durationMinutes * 60000;
    if (
      active.docs.some((d) =>
        d.id !== sessionId && millis < d.data().startsAt.toMillis() + d.data().durationMinutes * 60000 &&
        end > d.data().startsAt.toMillis()
      )
    ) throw new CampusError('failed-precondition', 'This time overlaps another session in this mentorship.');
    tx.set(ref, {
      title,
      goals,
      mode,
      location,
      meetingUrl,
      startsAt: Timestamp.fromMillis(millis),
      durationMinutes: input.durationMinutes,
      status: 'Proposed',
      proposedBy: a.user,
      version: (existing.data()?.version ?? 0) + 1,
      createdAt: existing.data()?.createdAt ?? Timestamp.now(),
      updatedAt: Timestamp.now(),
      notes: '',
    });
    tx.update(a.ref, { sessionsUpdatedAt: Timestamp.now() });
    notifyEvent(
      tx,
      a.peer,
      a.user,
      'mentorship',
      mentorshipId,
      existing.exists ? 'Session rescheduled — confirmation needed' : 'New session proposal',
      'Review the proposed time in your mentorship sessions.',
    );
  });
  return { id: sessionId };
}
export async function respondMentorshipSession(r) {
  const input = r.data || {},
    mentorshipId = id(input.mentorshipId),
    sessionId = id(input.id),
    action = input.action;
  if (!['confirm', 'decline', 'cancel', 'complete'].includes(action)) {
    throw new CampusError('invalid-argument', 'Choose a valid session action.');
  }
  const notes = action === 'complete' ? text(input.notes ?? '', 2000, true) : '';
  await db.runTransaction(async (tx) => {
    const a = await access(tx, r, mentorshipId),
      ref = a.ref.collection('sessions').doc(sessionId),
      doc = await tx.get(ref);
    if (!doc.exists) throw new CampusError('not-found', 'Session unavailable.');
    version(doc, input.version);
    const d = doc.data();
    if (!['Proposed', 'Confirmed'].includes(d.status)) {
      throw new CampusError('failed-precondition', 'This session is already resolved.');
    }
    if (action !== 'cancel' && (a.data.status !== 'Accepted' || !a.peerActive)) {
      throw new CampusError(
        'failed-precondition',
        'Both participants must be active in an accepted mentorship.',
      );
    }
    if (['confirm', 'decline'].includes(action) && (d.status !== 'Proposed' || d.proposedBy === a.user)) {
      throw new CampusError('permission-denied', 'Only the other participant can respond to a proposal.');
    }
    if (action === 'confirm' && d.startsAt.toMillis() <= Date.now()) {
      throw new CampusError('failed-precondition', 'This time has passed. Propose a new time.');
    }
    if (
      action === 'complete' &&
      (a.user !== a.data.mentorId || d.status !== 'Confirmed' || d.startsAt.toMillis() > Date.now())
    ) {
      throw new CampusError(
        'failed-precondition',
        'The mentor can complete a confirmed session after its start time.',
      );
    }
    const status =
      { confirm: 'Confirmed', decline: 'Declined', cancel: 'Cancelled', complete: 'Completed' }[action];
    tx.update(ref, {
      status,
      version: d.version + 1,
      updatedAt: Timestamp.now(),
      ...(action === 'complete' ? { notes, completedBy: a.user } : {}),
    });
    tx.update(a.ref, { sessionsUpdatedAt: Timestamp.now() });
    notifyEvent(
      tx,
      a.peer,
      a.user,
      'mentorship',
      mentorshipId,
      `Session ${status.toLowerCase()}`,
      'Open mentorship sessions to review the update.',
    );
  });
  return { saved: true };
}
