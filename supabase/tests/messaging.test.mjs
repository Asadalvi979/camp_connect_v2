import test from 'node:test';
import { assert, db, denied, ok, user, visible } from './database.mjs';

test('messaging', async () => {
  const [student, peer, outsider, admin] = await Promise.all([
    user('Student'),
    user('Mentor'),
    user('Visitor'),
    user('Admin', 'Active', true),
  ]);
  await db.doc(`accounts/${peer.uid}`).update({
    category: 'Alumni',
    department: 'Software Engineering',
    bio: 'Happy to discuss careers and campus projects.',
    skills: 'Flutter, mentoring',
    email: 'PRIVATE',
    cmsId: 'PRIVATE',
  });
  const id = (await ok('openConversation', student, {
    peerId: peer.uid,
    intro: 'I would appreciate your guidance on my project.',
  })).id;
  await denied('getConversationContact', outsider, { id }, 'PERMISSION_DENIED');
  const contact = await ok('getConversationContact', student, { id });
  assert.equal(contact.department, 'Software Engineering');
  assert.equal(contact.category, 'Alumni');
  assert.ok(!('email' in contact));
  assert.ok(!('cmsId' in contact));
  await denied(
    'sendMessage',
    student,
    { id, operationId: 'pending', content: 'Blocked before acceptance' },
    'PERMISSION_DENIED',
  );
  await ok('respondMessageRequest', peer, { id, decision: 'accept' });
  const original =
    (await ok('sendMessage', peer, { id, operationId: 'first', content: 'Let us review your project plan.' }))
      .messageId;
  const payload = {
    id,
    operationId: 'reply',
    content: 'Thank you. Can we discuss the timeline?',
    replyTo: original,
  };
  const reply = (await ok('sendMessage', student, payload)).messageId;
  assert.equal((await ok('sendMessage', student, payload)).messageId, reply);
  const chat = db.doc(`conversations/${id}`), messages = chat.collection('messages');
  assert.equal((await messages.get()).size, 2);
  assert.equal((await messages.doc(reply).get()).data().replyTo, original);
  assert.ok(!('replyContent' in (await messages.doc(reply).get()).data()));
  await denied(
    'sendMessage',
    student,
    { ...payload, operationId: 'missing', replyTo: 'missing' },
    'FAILED_PRECONDITION',
  );
  await denied(
    'sendMessage',
    student,
    { ...payload, operationId: 'invalid', replyTo: '../other' },
    'INVALID_ARGUMENT',
  );
  const otherId = (await ok('openConversation', outsider, {
    peerId: student.uid,
    intro: 'Can we connect about campus resources?',
  })).id;
  // A valid message ID from another conversation must not be accepted as a quote.
  await db.doc(`conversations/${otherId}/messages/foreign`).set({
    content: 'PRIVATE FOREIGN TEXT',
    senderId: outsider.uid,
    removed: false,
  });
  await denied(
    'sendMessage',
    student,
    { ...payload, operationId: 'foreign', replyTo: 'foreign' },
    'FAILED_PRECONDITION',
  );
  await ok('markConversationRead', peer, { id, seen: 999 });
  let data = (await chat.get()).data();
  assert.equal(data.readTotals[peer.uid], data.incomingTotals[peer.uid]);
  await ok('markConversationRead', peer, { id, seen: 0 });
  assert.equal((await chat.get()).data().readTotals[peer.uid], data.readTotals[peer.uid]);
  await denied('markConversationRead', outsider, { id, seen: 1 }, 'PERMISSION_DENIED');
  await ok('reportMessage', student, { id, messageId: original, reason: 'Test moderation' });
  const report = (await db.collection('reports').where('conversationId', '==', id).get()).docs[0];
  await ok('moderateMessage', admin, { reportId: report.id, decision: 'remove' });
  assert.equal((await messages.doc(original).get()).data().removed, true);
  await denied('sendMessage', student, { ...payload, operationId: 'removed' }, 'FAILED_PRECONDITION');
  assert.equal((await ok('sendMessage', student, payload)).messageId, reply); // ambiguous delivery retry stays idempotent
  await ok('setConversationBlock', peer, { id, blocked: true });
  await denied(
    'sendMessage',
    student,
    { id, operationId: 'blocked', content: 'Cannot send' },
    'PERMISSION_DENIED',
  );
  await ok('setConversationBlock', peer, { id, blocked: false });
  assert.equal(await visible(outsider, `conversations/${id}/messages/${reply}`), false);
  // Optional UI fixture: real messages exercise pagination and scrolling.
});
