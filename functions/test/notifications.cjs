const assert = require('node:assert/strict');
const {randomUUID, createHash} = require('node:crypto');
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8088';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
initializeApp({projectId: 'demo-campconnect'});
const db = getFirestore(), suffix = randomUUID().slice(0, 8);
const digest = s => createHash('sha256').update(s).digest('hex');
async function user(name, status = 'Active', admin = false) {
  const uid = `project-${name}-${suffix}`, email = `${uid}@example.com`;
  await getAuth().createUser({uid, email, password: 'TestPassword123!'});
  if (admin) await getAuth().setCustomUserClaims(uid, {admin: true});
  await db.doc(`accounts/${uid}`).set({name, status, category: 'Junior Student'});
  const r = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo', {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({email, password: 'TestPassword123!', returnSecureToken: true})});
  const data = await r.json(); assert.ok(data.idToken); return {uid, token: data.idToken};
}
async function call(name, user, data) {
  const r = await fetch(`http://127.0.0.1:5001/demo-campconnect/us-central1/${name}`, {method: 'POST', headers: {'Content-Type': 'application/json', ...(user ? {Authorization: `Bearer ${user.token}`} : {})}, body: JSON.stringify({data})}); return r.json();
}
async function ok(name, user, data) {const r = await call(name, user, data); assert.ok(r.result, JSON.stringify(r)); return r.result;}
async function denied(name, user, data, code) {const r = await call(name, user, data); assert.equal(r.error?.status, code, JSON.stringify(r));}
const base = 'http://127.0.0.1:8088/v1/projects/demo-campconnect/databases/(default)/documents';
const read = (user, path) => fetch(`${base}/${path}`, {headers: {Authorization: `Bearer ${user.token}`}});
(async () => {
  const [student, mentor, peer, outsider, inactive, admin] = await Promise.all([user('Student'), user('Mentor'), user('Peer'), user('Outsider'), user('Inactive', 'Pending Admin Review'), user('Admin', 'Active', true)]);
  await db.doc(`accounts/${mentor.uid}`).update({category: 'Senior Student', mentorshipAvailable: true});
  const inbox = u => db.collection(`accounts/${u.uid}/notifications`);
  const count = async u => (await inbox(u).get()).size;
  const unread = async u => (await inbox(u).where('read', '==', false).get()).size;
  const last = async u => (await inbox(u).orderBy('createdAt', 'desc').limit(1).get()).docs[0];
  const mentorship = (await ok('requestMentorship', student, {mentorId: mentor.uid, message: 'PRIVATE MENTORSHIP CONTENT'})).id;
  assert.equal(await count(mentor), 1);
  assert.equal((await last(mentor)).data().targetId, mentorship);
  await denied('requestMentorship', student, {mentorId: mentor.uid, message: 'Retry'}, 'ALREADY_EXISTS');
  assert.equal(await count(mentor), 1);
  await ok('respondMentorship', mentor, {id: mentorship, action: 'accept'});
  assert.equal(await count(student), 1);
  await denied('respondMentorship', mentor, {id: mentorship, action: 'accept'}, 'FAILED_PRECONDITION');
  assert.equal(await count(student), 1);
  const rejected = (await ok('requestMentorship', outsider, {mentorId: mentor.uid, message: 'Guidance'})).id;
  await ok('respondMentorship', mentor, {id: rejected, action: 'reject'});
  assert.match((await last(outsider)).data().title, /rejected/);
  const cancelled = (await ok('requestMentorship', peer, {mentorId: mentor.uid, message: 'Guidance'})).id;
  await ok('respondMentorship', peer, {id: cancelled, action: 'cancel'});
  assert.match((await last(mentor)).data().title, /cancelled/);
  const conversation = (await ok('openConversation', student, {peerId: peer.uid, intro: 'PRIVATE INTRO'})).id;
  assert.equal(await count(peer), 1);
  await ok('openConversation', student, {peerId: peer.uid, intro: 'Retry'});
  assert.equal(await count(peer), 1);
  await ok('respondMessageRequest', peer, {id: conversation, decision: 'accept'});
  assert.equal(await count(student), 2);
  const msg = {id: conversation, content: 'PRIVATE MESSAGE CONTENT', operationId: 'one'};
  await ok('sendMessage', student, msg);
  assert.equal(await count(peer), 2);
  await ok('sendMessage', student, msg);
  assert.equal(await count(peer), 2);
  await ok('setConversationBlock', peer, {id: conversation, blocked: true});
  await denied('sendMessage', student, {...msg, operationId: 'blocked'}, 'PERMISSION_DENIED');
  assert.equal(await count(peer), 2);
  await ok('setConversationBlock', peer, {id: conversation, blocked: false});
  const ownNote = await last(peer), path = `accounts/${peer.uid}/notifications/${ownNote.id}`;
  assert.equal((await read(peer, path)).status, 200);
  for (const u of [student, outsider, admin, inactive]) assert.equal((await read(u, path)).status, 403);
  await ok('markNotificationsRead', outsider, {ids: [ownNote.id], uid: peer.uid});
  assert.equal((await ownNote.ref.get()).data().read, false);
  const direct = await fetch(`${base}/${path}`, {method: 'PATCH', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${peer.token}`}, body: JSON.stringify({fields: {read: {booleanValue: true}}})});
  assert.equal(direct.status, 403);
  const create = await fetch(`${base}/accounts/${peer.uid}/notifications/forged`, {method: 'PATCH', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${peer.token}`}, body: JSON.stringify({fields: {title: {stringValue: 'Forged'}}})});
  assert.equal(create.status, 403);
  await denied('markNotificationsRead', null, {ids: [ownNote.id]}, 'UNAUTHENTICATED');
  await denied('markNotificationsRead', inactive, {ids: [ownNote.id]}, 'PERMISSION_DENIED');
  await denied('markNotificationsRead', peer, {ids: ['../other']}, 'INVALID_ARGUMENT');
  await denied('markNotificationsRead', peer, {ids: Array(101).fill('id')}, 'INVALID_ARGUMENT');
  const loaded = (await inbox(peer).get()).docs.map(d => d.id);
  await Promise.all([ok('markNotificationsRead', peer, {ids: loaded}), ok('sendMessage', student, {...msg, operationId: 'new-arrival'})]);
  assert.equal(await unread(peer), 1); // New arrivals must not be cleared by bulk read.
  const readAt = (await ownNote.ref.get()).data().readAt.toMillis();
  await ok('markNotificationsRead', peer, {ids: [ownNote.id, ownNote.id, 'missing']});
  assert.equal((await ownNote.ref.get()).data().readAt.toMillis(), readAt);
  const project = {id: `notification-project-${suffix}`, title: 'Project', description: 'Build an app', skills: 'Flutter', roles: 'Developer', capacity: 3, status: 'Open'};
  await ok('saveProject', student, project);
  const ownerBefore = await count(student);
  const application = (await ok('applyToProject', peer, {id: project.id, message: 'PRIVATE APPLICATION'})).id;
  assert.equal(await count(student), ownerBefore + 1);
  await ok('applyToProject', peer, {id: project.id, message: 'Retry'});
  assert.equal(await count(student), ownerBefore + 1);
  const peerBefore = await count(peer);
  await ok('reviewProjectApplication', student, {id: application, decision: 'accept'});
  await ok('reviewProjectApplication', student, {id: application, decision: 'accept'});
  assert.equal(await count(peer), peerBefore + 1);
  const teamMessage = {id: project.id, content: 'PRIVATE TEAM CONTENT', operationId: 'one'};
  await ok('sendProjectMessage', student, teamMessage);
  await ok('sendProjectMessage', student, teamMessage);
  assert.equal(await count(peer), peerBefore + 2);
  assert.equal((await last(peer)).data().type, 'projectDiscussion');
  await ok('leaveProjectTeam', peer, {id: project.id});
  assert.match((await last(student)).data().title, /left/);
  await ok('applyToProject', peer, {id: project.id, message: 'Reapply'});
  await ok('reviewProjectApplication', student, {id: application, decision: 'accept'});
  await ok('leaveProjectTeam', student, {id: project.id, memberId: peer.uid});
  assert.match((await last(peer)).data().title, /Removed/);
  const afterRemoval = await count(peer);
  await ok('leaveProjectTeam', student, {id: project.id, memberId: peer.uid});
  assert.equal(await count(peer), afterRemoval);
  const otherApplication = (await ok('applyToProject', outsider, {id: project.id, message: 'Join'})).id;
  await ok('reviewProjectApplication', outsider, {id: otherApplication, decision: 'withdraw'});
  assert.match((await last(student)).data().title, /withdrawn/);
  await ok('applyToProject', outsider, {id: project.id, message: 'Reapply'});
  await ok('reviewProjectApplication', student, {id: otherApplication, decision: 'reject'});
  assert.match((await last(outsider)).data().title, /rejected/);
  for (const u of [student, mentor, peer, outsider]) {
    for (const n of (await inbox(u).get()).docs) {
      assert.notEqual(n.data().actorId, u.uid);
      assert.ok(!JSON.stringify(n.data()).includes('PRIVATE'));
    }
  }
  await db.doc(`accounts/${peer.uid}`).update({status: 'Rejected'});
  assert.equal((await read(peer, path)).status, 403);
  await denied('markNotificationsRead', peer, {ids: [ownNote.id]}, 'PERMISSION_DENIED');
  console.log('PASS notifications: mentorship, messaging, project events, atomic retry deduplication, privacy, read authorization, idempotent reads and concurrent new arrivals');
})().catch(e => {console.error(e); process.exitCode = 1;});
