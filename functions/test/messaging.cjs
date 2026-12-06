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
  const uid = `messaging-${name}-${suffix}`, email = `${uid}@example.com`;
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
  const [student, peer, outsider, admin] = await Promise.all([
    user('Student'), user('Mentor'), user('Visitor'), user('Admin', 'Active', true),
  ]);
  await db.doc(`accounts/${peer.uid}`).update({category:'Alumni',department:'Software Engineering',bio:'Happy to discuss careers and campus projects.',skills:'Flutter, mentoring',email:'PRIVATE',cmsId:'PRIVATE'});
  const id=(await ok('openConversation',student,{peerId:peer.uid,intro:'I would appreciate your guidance on my project.'})).id;
  await denied('getConversationContact',outsider,{id},'PERMISSION_DENIED');
  const contact=await ok('getConversationContact',student,{id});
  assert.equal(contact.department,'Software Engineering');assert.equal(contact.category,'Alumni');
  assert.ok(!('email' in contact));assert.ok(!('cmsId' in contact));
  await denied('sendMessage',student,{id,operationId:'pending',content:'Blocked before acceptance'},'PERMISSION_DENIED');
  await ok('respondMessageRequest',peer,{id,decision:'accept'});
  const original=(await ok('sendMessage',peer,{id,operationId:'first',content:'Let us review your project plan.'})).messageId;
  const payload={id,operationId:'reply',content:'Thank you. Can we discuss the timeline?',replyTo:original};
  const reply=(await ok('sendMessage',student,payload)).messageId;
  assert.equal((await ok('sendMessage',student,payload)).messageId,reply);
  const chat=db.doc(`conversations/${id}`),messages=chat.collection('messages');
  assert.equal((await messages.get()).size,2);
  assert.equal((await messages.doc(reply).get()).data().replyTo,original);
  assert.ok(!('replyContent' in (await messages.doc(reply).get()).data()));
  await denied('sendMessage',student,{...payload,operationId:'missing',replyTo:'missing'},'FAILED_PRECONDITION');
  await denied('sendMessage',student,{...payload,operationId:'invalid',replyTo:'../other'},'INVALID_ARGUMENT');
  const otherId=(await ok('openConversation',outsider,{peerId:student.uid,intro:'Can we connect about campus resources?'})).id;
  // A valid message ID from another conversation must not be accepted as a quote.
  await db.doc(`conversations/${otherId}/messages/foreign`).set({content:'PRIVATE FOREIGN TEXT',senderId:outsider.uid,removed:false});
  await denied('sendMessage',student,{...payload,operationId:'foreign',replyTo:'foreign'},'FAILED_PRECONDITION');
  await ok('markConversationRead',peer,{id,seen:999});
  let data=(await chat.get()).data();assert.equal(data.readTotals[peer.uid],data.incomingTotals[peer.uid]);
  await ok('markConversationRead',peer,{id,seen:0});
  assert.equal((await chat.get()).data().readTotals[peer.uid],data.readTotals[peer.uid]);
  await denied('markConversationRead',outsider,{id,seen:1},'PERMISSION_DENIED');
  await ok('reportMessage',student,{id,messageId:original,reason:'Test moderation'});
  const report=(await db.collection('reports').where('conversationId','==',id).get()).docs[0];
  await ok('moderateMessage',admin,{reportId:report.id,decision:'remove'});
  assert.equal((await messages.doc(original).get()).data().removed,true);
  await denied('sendMessage',student,{...payload,operationId:'removed'},'FAILED_PRECONDITION');
  assert.equal((await ok('sendMessage',student,payload)).messageId,reply); // ambiguous delivery retry stays idempotent
  await ok('setConversationBlock',peer,{id,blocked:true});
  await denied('sendMessage',student,{id,operationId:'blocked',content:'Cannot send'},'PERMISSION_DENIED');
  await ok('setConversationBlock',peer,{id,blocked:false});
  assert.equal((await read(outsider,`conversations/${id}/messages/${reply}`)).status,403);
  // Optional UI fixture: real messages exercise pagination and scrolling.
  if(process.env.MESSAGING_QA_FIXTURE){
    for(let i=0;i<46;i++) await ok('sendMessage',peer,{id,operationId:`history-${i}`,content:`Campus discussion ${i+1}: let us work through the project milestones and questions together.`});
    const latest=(await messages.orderBy('sequence','desc').limit(1).get()).docs[0].id;
    require('node:fs').writeFileSync(process.env.MESSAGING_QA_FIXTURE,JSON.stringify({student,peer,outsider,id,requestId:otherId,latest}));
  }
  console.log('PASS messaging: contact privacy, acceptance, same-conversation replies, removed targets, idempotent retries, read positions, blocking and participant-only reads');
  process.exit(0);
})().catch(e=>{console.error(e);process.exit(1)});
