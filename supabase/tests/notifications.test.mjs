import test from 'node:test';
import { assert, checkWriteDenied, db, denied, ok, suffix, user, visible } from './database.mjs';

test('notifications', async () => {
  const [student, mentor, peer, outsider, inactive, admin] = await Promise.all([
    user('Student'),
    user('Mentor','Active',false,'Alumni'),
    user('Peer'),
    user('Outsider'),
    user('Inactive', 'Pending Admin Review'),
    user('Admin', 'Active', true),
  ]);
  await db.doc(`accounts/${mentor.uid}`).update({ mentorshipAvailable: true });
  const inbox = (u) => db.collection(`accounts/${u.uid}/notifications`);
  const count = async (u) => (await inbox(u).get()).size;
  const unread = async (u) => (await inbox(u).where('read', '==', false).get()).size;
  const last = async (u) => (await inbox(u).orderBy('createdAt', 'desc').limit(1).get()).docs[0];
  const mentorship =
    (await ok('requestMentorship', student, { mentorId: mentor.uid, message: 'PRIVATE MENTORSHIP CONTENT' }))
      .id;
  assert.equal(await count(mentor), 1);
  assert.equal((await last(mentor)).data().targetId, mentorship);
  await denied('requestMentorship', student, { mentorId: mentor.uid, message: 'Retry' }, 'ALREADY_EXISTS');
  assert.equal(await count(mentor), 1);
  await ok('respondMentorship', mentor, { id: mentorship, action: 'accept' });
  assert.equal(await count(student), 1);
  await denied('respondMentorship', mentor, { id: mentorship, action: 'accept' }, 'FAILED_PRECONDITION');
  assert.equal(await count(student), 1);
  const rejected =
    (await ok('requestMentorship', outsider, { mentorId: mentor.uid, message: 'Guidance' })).id;
  await ok('respondMentorship', mentor, { id: rejected, action: 'reject' });
  assert.match((await last(outsider)).data().title, /rejected/);
  const cancelled = (await ok('requestMentorship', peer, { mentorId: mentor.uid, message: 'Guidance' })).id;
  await ok('respondMentorship', peer, { id: cancelled, action: 'cancel' });
  assert.match((await last(mentor)).data().title, /cancelled/);
  const conversation =
    (await ok('openConversation', student, { peerId: peer.uid, intro: 'PRIVATE INTRO' })).id;
  assert.equal(await count(peer), 1);
  await ok('openConversation', student, { peerId: peer.uid, intro: 'Retry' });
  assert.equal(await count(peer), 1);
  await ok('respondMessageRequest', peer, { id: conversation, decision: 'accept' });
  assert.equal(await count(student), 2);
  const msg = { id: conversation, content: 'PRIVATE MESSAGE CONTENT', operationId: 'one' };
  await ok('sendMessage', student, msg);
  assert.equal(await count(peer), 2);
  await ok('sendMessage', student, msg);
  assert.equal(await count(peer), 2);
  await ok('setConversationBlock', peer, { id: conversation, blocked: true });
  await denied('sendMessage', student, { ...msg, operationId: 'blocked' }, 'PERMISSION_DENIED');
  assert.equal(await count(peer), 2);
  await ok('setConversationBlock', peer, { id: conversation, blocked: false });
  const ownNote = await last(peer), path = `accounts/${peer.uid}/notifications/${ownNote.id}`;
  assert.equal(await visible(peer, path), true);
  for (const u of [student, outsider, admin, inactive]) assert.equal(await visible(u, path), false);
  await ok('markNotificationsRead', outsider, { ids: [ownNote.id], uid: peer.uid });
  assert.equal((await ownNote.ref.get()).data().read, false);
  await checkWriteDenied(peer, `${path}`);
  await checkWriteDenied(peer, `accounts/${peer.uid}/notifications/forged`);
  await denied('markNotificationsRead', null, { ids: [ownNote.id] }, 'UNAUTHENTICATED');
  await denied('markNotificationsRead', inactive, { ids: [ownNote.id] }, 'PERMISSION_DENIED');
  await denied('markNotificationsRead', peer, { ids: ['../other'] }, 'INVALID_ARGUMENT');
  await denied('markNotificationsRead', peer, { ids: Array(101).fill('id') }, 'INVALID_ARGUMENT');
  const loaded = (await inbox(peer).get()).docs.map((d) => d.id);
  await Promise.all([
    ok('markNotificationsRead', peer, { ids: loaded }),
    ok('sendMessage', student, { ...msg, operationId: 'new-arrival' }),
  ]);
  assert.equal(await unread(peer), 1); // New arrivals must not be cleared by bulk read.
  const readAt = (await ownNote.ref.get()).data().readAt.toMillis();
  await ok('markNotificationsRead', peer, { ids: [ownNote.id, ownNote.id, 'missing'] });
  assert.equal((await ownNote.ref.get()).data().readAt.toMillis(), readAt);
  const project = {
    id: `notification-project-${suffix}`,
    title: 'Project',
    description: 'Build an app',
    skills: 'Flutter',
    roles: 'Developer',
    capacity: 3,
    status: 'Open',
  };
  await ok('saveProject', student, project);
  const ownerBefore = await count(student);
  const application =
    (await ok('applyToProject', peer, { id: project.id, message: 'PRIVATE APPLICATION' })).id;
  assert.equal(await count(student), ownerBefore + 1);
  await ok('applyToProject', peer, { id: project.id, message: 'Retry' });
  assert.equal(await count(student), ownerBefore + 1);
  const peerBefore = await count(peer);
  await ok('reviewProjectApplication', student, { id: application, decision: 'accept' });
  await ok('reviewProjectApplication', student, { id: application, decision: 'accept' });
  assert.equal(await count(peer), peerBefore + 1);
  const teamMessage = { id: project.id, content: 'PRIVATE TEAM CONTENT', operationId: 'one' };
  await ok('sendProjectMessage', student, teamMessage);
  await ok('sendProjectMessage', student, teamMessage);
  assert.equal(await count(peer), peerBefore + 2);
  assert.equal((await last(peer)).data().type, 'projectDiscussion');
  await ok('leaveProjectTeam', peer, { id: project.id });
  assert.match((await last(student)).data().title, /left/);
  await ok('applyToProject', peer, { id: project.id, message: 'Reapply' });
  await ok('reviewProjectApplication', student, { id: application, decision: 'accept' });
  await ok('leaveProjectTeam', student, { id: project.id, memberId: peer.uid });
  assert.match((await last(peer)).data().title, /Removed/);
  const afterRemoval = await count(peer);
  await ok('leaveProjectTeam', student, { id: project.id, memberId: peer.uid });
  assert.equal(await count(peer), afterRemoval);
  const otherApplication = (await ok('applyToProject', outsider, { id: project.id, message: 'Join' })).id;
  await ok('reviewProjectApplication', outsider, { id: otherApplication, decision: 'withdraw' });
  assert.match((await last(student)).data().title, /withdrawn/);
  await ok('applyToProject', outsider, { id: project.id, message: 'Reapply' });
  await ok('reviewProjectApplication', student, { id: otherApplication, decision: 'reject' });
  assert.match((await last(outsider)).data().title, /rejected/);
  for (const u of [student, mentor, peer, outsider]) {
    for (const n of (await inbox(u).get()).docs) {
      assert.notEqual(n.data().actorId, u.uid);
      assert.ok(!JSON.stringify(n.data()).includes('PRIVATE'));
    }
  }
  await ok('setMemberStatus',admin,{uid:peer.uid,status:'Suspended',version:1,reason:'Synthetic restriction'});
  assert.equal(await visible(peer, path), false);
  await denied('markNotificationsRead', peer, { ids: [ownNote.id] }, 'PERMISSION_DENIED');
});
