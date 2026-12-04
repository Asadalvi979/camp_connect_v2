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
  const uid = `mentor-${name}-${suffix}`, email = `${uid}@example.com`;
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
  const [mentor, first, second, third, outsider, inactive] = await Promise.all([user('Mentor'), user('First'), user('Second'), user('Third'), user('Outsider'), user('Inactive', 'Suspended')]);
  await db.doc(`accounts/${mentor.uid}`).update({category:'Alumni', department:'Software Engineering', skills:'Flutter, Design', email:'PRIVATE@example.com', cmsId:'PRIVATE'});
  const settings={available:true, capacity:1, help:'Portfolio and career guidance', timings:'Weekends, PKT', languages:'Urdu, English', mode:'Online'};
  await denied('setMentorshipAvailability', first, settings, 'PERMISSION_DENIED');
  await denied('setMentorshipAvailability', inactive, settings, 'PERMISSION_DENIED');
  for (const invalid of [{capacity:0},{capacity:21},{mode:'Invalid'},{help:'x'.repeat(601)}]) await denied('setMentorshipAvailability', mentor, {...settings,...invalid}, 'INVALID_ARGUMENT');
  await ok('setMentorshipAvailability', mentor, settings);
  await ok('setMentorshipAvailability', mentor, {available:true});
  assert.equal((await db.doc(`accounts/${mentor.uid}`).get()).data().mentorshipCapacity,1);
  const payload={mentorId:mentor.uid, message:'I am a student learning Flutter.', topic:'Career guidance', goal:'Prepare my first internship portfolio.', mode:'Online'};
  await denied('requestMentorship', inactive, payload, 'PERMISSION_DENIED');
  await denied('requestMentorship', mentor, payload, 'INVALID_ARGUMENT');
  for (const invalid of [{topic:'Invalid'},{mode:'Invalid'},{goal:''}]) await denied('requestMentorship', first, {...payload,...invalid}, 'INVALID_ARGUMENT');
  const a=(await ok('requestMentorship', first, payload)).id;
  const b=(await ok('requestMentorship', second, payload)).id;
  await denied('requestMentorship', first, payload, 'ALREADY_EXISTS');
  const record=(await db.doc(`mentorshipRequests/${a}`).get()).data();
  assert.equal(record.goal,payload.goal);assert.equal(record.topic,payload.topic);assert.equal(record.requesterCategory,'Junior Student');
  assert.equal((await read(outsider,`mentorshipRequests/${a}`)).status,403);
  await denied('respondMentorship', outsider, {id:a,action:'accept'}, 'PERMISSION_DENIED');
  const accepted=await Promise.all([call('respondMentorship',mentor,{id:a,action:'accept'}),call('respondMentorship',mentor,{id:b,action:'accept'})]);
  assert.equal(accepted.filter(r=>r.result).length,1);
  assert.equal(accepted.filter(r=>r.error?.status==='FAILED_PRECONDITION').length,1);
  const activeId=accepted[0].result?a:b, pendingId=activeId===a?b:a, activeStudent=activeId===a?first:second;
  await denied('requestMentorship', third, payload, 'FAILED_PRECONDITION');
  const directory=await ok('listMentors',first,{});
  const found=directory.mentors.find(m=>m.id===mentor.uid);assert.ok(found);
  assert.equal(found.activeMentees,1);assert.equal(found.available,false);assert.equal(found.help,settings.help);assert.equal(found.email,undefined);assert.equal(found.cmsId,undefined);
  await denied('respondMentorship', activeStudent, {id:activeId,action:'complete'}, 'PERMISSION_DENIED');
  await denied('respondMentorship', mentor, {id:pendingId,action:'complete'}, 'FAILED_PRECONDITION');
  await ok('respondMentorship',mentor,{id:activeId,action:'complete'});
  await denied('respondMentorship',mentor,{id:activeId,action:'complete'},'FAILED_PRECONDITION');
  assert.equal((await db.doc(`mentorshipRequests/${activeId}`).get()).data().conversationAuthorized,true);
  // Completed relationships retain chat access, even if no chat was opened while active.
  const chat=await ok('openConversation',activeStudent,{peerId:mentor.uid});
  assert.ok(chat.id);
  await ok('respondMentorship',mentor,{id:pendingId,action:'accept'});
  await ok('setMentorshipAvailability',mentor,{available:true,capacity:2});
  const c=(await ok('requestMentorship',third,{mentorId:mentor.uid,message:'Legacy client request'})).id;
  assert.equal((await db.doc(`mentorshipRequests/${c}`).get()).data().goal,'Legacy client request');
  await ok('respondMentorship',mentor,{id:c,action:'accept'});
  await denied('setMentorshipAvailability',mentor,{available:true,capacity:1},'FAILED_PRECONDITION');
  await ok('setMentorshipAvailability',mentor,{available:false});
  await denied('requestMentorship',outsider,payload,'FAILED_PRECONDITION');
  // Mentors can release a slot even when a mentee becomes suspended.
  await db.doc(`accounts/${third.uid}`).update({status:'Suspended'});
  await ok('respondMentorship',mentor,{id:c,action:'complete'});
  console.log('PASS mentorship: structured requests, privacy, duplicate prevention, legacy compatibility, capacity races, settings, completion and chat authorization');
  process.exit(0);
})().catch(error=>{console.error(error);process.exit(1);});
