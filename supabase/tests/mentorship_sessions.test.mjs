import {mentorshipInput} from './mentorship-fixture.mjs';
import test from 'node:test';
import { assert, call, checkWriteDenied, db, denied, ok, Timestamp, user, visible } from './database.mjs';

test('mentorship sessions', async () => {
  const [mentor, student, outsider] = await Promise.all([user('Mentor','Active',false,'Alumni'), user('Student'), user('Outsider')]);
  const mentorshipId =
    (await ok('requestMentorship', student, mentorshipInput(mentor.uid, 'Please guide me.'))).id;
  await ok('respondMentorship', mentor, { id: mentorshipId, revision: 1, action: 'accept' });
  const input = {
    mentorshipId,
    id: 'first',
    version: 0,
    title: 'Portfolio review',
    goals: 'Review my Flutter portfolio.',
    mode: 'Online',
    meetingUrl: 'https://meet.google.com/abc-defg-hij',
    location: '',
    durationMinutes: 30,
    startsAt: new Date(Date.now() + 86400000).toISOString(),
  };
  await denied('proposeMentorshipSession', outsider, input, 'PERMISSION_DENIED');
  for (
    const invalid of [
      { startsAt: 'bad' },
      { startsAt: new Date(Date.now() - 1000).toISOString() },
      { durationMinutes: 0 },
      { meetingUrl: 'javascript:alert(1)' },
      { meetingUrl: 'https://user:pass@example.com' },
      { mode: 'On campus', location: '' },
    ]
  ) await denied('proposeMentorshipSession', student, { ...input, ...invalid }, 'INVALID_ARGUMENT');
  await ok('proposeMentorshipSession', student, input);
  const ref = db.doc(`mentorshipRequests/${mentorshipId}/sessions/first`);
  assert.equal((await ref.get()).data().status, 'Proposed');
  assert.equal(await visible(outsider, ref.path), false);
  assert.equal(await visible(mentor, ref.path), true);
  await checkWriteDenied(student, `${ref.path}`);
  const action = { mentorshipId, id: 'first', version: 1, action: 'confirm' };
  await denied('respondMentorshipSession', student, action, 'PERMISSION_DENIED');
  await ok('respondMentorshipSession', mentor, action);
  await denied('respondMentorshipSession', mentor, action, 'FAILED_PRECONDITION');
  // FR-113 permits either participant to close. A stale observed revision is rejected.
  await denied('respondMentorship', mentor, { id: mentorshipId, revision: 1, action: 'complete' }, 'FAILED_PRECONDITION');
  await denied('proposeMentorshipSession', mentor, { ...input, id: 'overlap' }, 'FAILED_PRECONDITION');
  await denied('respondMentorshipSession', mentor, {
    ...action,
    version: 2,
    action: 'complete',
    notes: 'Too early',
  }, 'FAILED_PRECONDITION');
  await ok('proposeMentorshipSession', mentor, {
    ...input,
    version: 2,
    startsAt: new Date(Date.now() + 2 * 86400000).toISOString(),
  });
  await denied('respondMentorshipSession', mentor, { ...action, version: 3 }, 'PERMISSION_DENIED');
  await ok('respondMentorshipSession', student, { ...action, version: 3 });
  await ref.update({ startsAt: Timestamp.fromMillis(Date.now() - 3600000) });
  await denied(
    'respondMentorshipSession',
    student,
    { ...action, version: 4, action: 'complete' },
    'FAILED_PRECONDITION',
  );
  await ok('respondMentorshipSession', mentor, {
    ...action,
    version: 4,
    action: 'complete',
    notes: 'Reviewed portfolio. Improve project descriptions.',
  });
  assert.equal((await ref.get()).data().notes, 'Reviewed portfolio. Improve project descriptions.');
  const proposals = await Promise.all([
    call('proposeMentorshipSession', student, { ...input, id: 'race-a' }),
    call('proposeMentorshipSession', mentor, { ...input, id: 'race-b' }),
  ]);
  assert.equal(proposals.filter((r) => r.result).length, 1);
  assert.equal(proposals.filter((r) => r.error?.status === 'FAILED_PRECONDITION').length, 1);
  const winning = proposals[0].result ? 'race-a' : 'race-b';
  await ok('respondMentorshipSession', student, { mentorshipId, id: winning, version: 1, action: 'cancel' });
  await ok('proposeMentorshipSession', student, { ...input, id: 'decline' });
  await ok('respondMentorshipSession', mentor, {
    mentorshipId,
    id: 'decline',
    version: 1,
    action: 'decline',
  });
  await ok('respondMentorship', mentor, { id: mentorshipId, revision: 2, action: 'complete' });
  await denied(
    'proposeMentorshipSession',
    student,
    { ...input, id: 'after-completion' },
    'FAILED_PRECONDITION',
  );
  const notifications = await db.collection(`accounts/${mentor.uid}/notifications`).where(
    'type',
    '==',
    'mentorship',
  ).get();
  assert.ok(notifications.docs.some((d) => d.data().title === 'New session proposal'));
});
