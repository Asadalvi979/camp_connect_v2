import test from 'node:test';
import { assert, db, denied, ok, user, visible } from './database.mjs';

test('messaging', async () => {
  const [student, peer, outsider, admin] = await Promise.all([
    user('Student'),
    user('Mentor','Active',false,'Alumni'),
    user('Visitor'),
    user('Admin', 'Active', true),
  ]);
  await db.doc(`accounts/${peer.uid}`).update({
    department: 'Software Engineering',
    bio: 'Happy to discuss careers and campus projects.',
    skills: 'Flutter, mentoring',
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
  // FR-060/117: participant-specific history comes from the checked command.
  const history=async who=>(await ok('directHistory',who,{id})).rows;
  assert.equal((await history(peer)).length,2);
  assert.equal((await messages.get()).size,0);
  assert.equal((await history(peer)).find(m=>m.id===reply).quote,'Let us review your project plan.');
  assert.ok(!(await history(peer)).some(m=>'replyContent' in m));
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
  // FR-116 requires evidence of a recipient fetch. A guessed counter is invalid.
  await denied('markConversationRead',peer,{id,seen:999},'INVALID_ARGUMENT');
  const ack=(await history(peer)).find(m=>m.id===reply).ack;
  for(const state of ['Read','Delivered','Read']) await ok('markConversationRead',peer,{id,tokens:[ack],state});
  assert.equal((await history(student)).find(m=>m.id===reply).read,true);
  await denied('markConversationRead',outsider,{id,tokens:[ack],state:'Read'},'PERMISSION_DENIED');
  await ok('reportMessage', student, { id, messageId: original, reason: 'Harassment or abuse', evidence:'Let us review your project plan.' });
  const report = (await db.collection('reports').where('conversationId', '==', id).get()).docs[0];
  await ok('moderateMessage', admin, { reportId: report.id, decision: 'remove' });
  assert.equal((await history(student)).find(m=>m.id===original).removed,true);
  assert.equal((await history(peer)).find(m=>m.id===reply).quote,null);
  await denied('sendMessage', student, { ...payload, operationId: 'removed' }, 'FAILED_PRECONDITION');
  assert.equal((await ok('sendMessage', student, payload)).messageId, reply); // ambiguous delivery retry stays idempotent
  // S29 searches the authorized eligible directory before paging it.
  const candidates = async term => (await ok('listMessagingMembers', student, {term})).members;
  assert.ok((await candidates('mEntOr')).some(m=>m.id===peer.uid));
  assert.equal((await candidates('Unmatched recipient term')).length,0);
  await ok('setConversationBlock', peer, { id, blocked: true });
  assert.ok(!(await candidates('mentor')).some(m=>m.id===peer.uid));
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
