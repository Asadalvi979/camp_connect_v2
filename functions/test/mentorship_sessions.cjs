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
  const uid = `session-${name}-${suffix}`, email = `${uid}@example.com`;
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
 const [mentor,student,outsider]=await Promise.all([user('Mentor'),user('Student'),user('Outsider')]);
 await db.doc(`accounts/${mentor.uid}`).update({category:'Alumni'});
 const mentorshipId=(await ok('requestMentorship',student,{mentorId:mentor.uid,message:'Please guide me.'})).id;
 await ok('respondMentorship',mentor,{id:mentorshipId,action:'accept'});
 const input={mentorshipId,id:'first',version:0,title:'Portfolio review',goals:'Review my Flutter portfolio.',mode:'Online',meetingUrl:'https://meet.google.com/abc-defg-hij',location:'',durationMinutes:30,startsAt:new Date(Date.now()+86400000).toISOString()};
 await denied('proposeMentorshipSession',outsider,input,'PERMISSION_DENIED');
 for(const invalid of [{startsAt:'bad'},{startsAt:new Date(Date.now()-1000).toISOString()},{durationMinutes:0},{meetingUrl:'javascript:alert(1)'},{meetingUrl:'https://user:pass@example.com'},{mode:'On campus',location:''}])await denied('proposeMentorshipSession',student,{...input,...invalid},'INVALID_ARGUMENT');
 await ok('proposeMentorshipSession',student,input);
 const ref=db.doc(`mentorshipRequests/${mentorshipId}/sessions/first`);
 assert.equal((await ref.get()).data().status,'Proposed');
 assert.equal((await read(outsider,ref.path)).status,403);assert.equal((await read(mentor,ref.path)).status,200);
 const direct=await fetch(`${base}/${ref.path}`,{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:`Bearer ${student.token}`},body:JSON.stringify({fields:{status:{stringValue:'Confirmed'}}})});assert.equal(direct.status,403);
 const action={mentorshipId,id:'first',version:1,action:'confirm'};
 await denied('respondMentorshipSession',student,action,'PERMISSION_DENIED');
 await ok('respondMentorshipSession',mentor,action);
 await denied('respondMentorshipSession',mentor,action,'FAILED_PRECONDITION');
 await denied('respondMentorship',mentor,{id:mentorshipId,action:'complete'},'FAILED_PRECONDITION');
 await denied('proposeMentorshipSession',mentor,{...input,id:'overlap'},'FAILED_PRECONDITION');
 await denied('respondMentorshipSession',mentor,{...action,version:2,action:'complete',notes:'Too early'},'FAILED_PRECONDITION');
 await ok('proposeMentorshipSession',mentor,{...input,version:2,startsAt:new Date(Date.now()+2*86400000).toISOString()});
 await denied('respondMentorshipSession',mentor,{...action,version:3},'PERMISSION_DENIED');
 await ok('respondMentorshipSession',student,{...action,version:3});
 await ref.update({startsAt:require('firebase-admin/firestore').Timestamp.fromMillis(Date.now()-3600000)});
 await denied('respondMentorshipSession',student,{...action,version:4,action:'complete'},'FAILED_PRECONDITION');
 await ok('respondMentorshipSession',mentor,{...action,version:4,action:'complete',notes:'Reviewed portfolio. Improve project descriptions.'});
 assert.equal((await ref.get()).data().notes,'Reviewed portfolio. Improve project descriptions.');
 const proposals=await Promise.all([call('proposeMentorshipSession',student,{...input,id:'race-a'}),call('proposeMentorshipSession',mentor,{...input,id:'race-b'})]);
 assert.equal(proposals.filter(r=>r.result).length,1);assert.equal(proposals.filter(r=>r.error?.status==='FAILED_PRECONDITION').length,1);
 const winning=proposals[0].result?'race-a':'race-b';
 await ok('respondMentorshipSession',student,{mentorshipId,id:winning,version:1,action:'cancel'});
 await ok('proposeMentorshipSession',student,{...input,id:'decline'});
 await ok('respondMentorshipSession',mentor,{mentorshipId,id:'decline',version:1,action:'decline'});
 await ok('respondMentorship',mentor,{id:mentorshipId,action:'complete'});
 await denied('proposeMentorshipSession',student,{...input,id:'after-completion'},'FAILED_PRECONDITION');
 const notifications=await db.collection(`accounts/${mentor.uid}/notifications`).where('type','==','mentorship').get();assert.ok(notifications.docs.some(d=>d.data().title==='New session proposal'));
 console.log('PASS sessions: access/privacy, validation, confirmation, stale revisions, reschedule, overlap race, cancellation, completion notes and notifications');process.exit(0);
})().catch(e=>{console.error(e);process.exit(1);});
