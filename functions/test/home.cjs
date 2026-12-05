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
  const uid = `home-${name}-${suffix}`, email = `${uid}@example.com`;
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
(async()=>{
 const [viewer,mentor,outsider,inactive]=await Promise.all([user('Viewer'),user('Mentor'),user('Outsider'),user('Inactive','Suspended')]);
 const {Timestamp}=require('firebase-admin/firestore'),now=Timestamp.now(),future=Timestamp.fromMillis(Date.now()+86400000),past=Timestamp.fromMillis(Date.now()-86400000);
 await denied('getHomeOverview',null,{},'UNAUTHENTICATED');await denied('getHomeOverview',inactive,{},'PERMISSION_DENIED');
 const prefix=`home-${suffix}`;
 for(const [id,requesterId,mentorId] of [['sent',viewer.uid,mentor.uid],['received',outsider.uid,viewer.uid],['private',outsider.uid,mentor.uid]]){
  const ref=db.doc(`mentorshipRequests/${prefix}-${id}`);await ref.set({requesterId,mentorId,requesterName:'Requester',mentorName:'Mentor',status:'Accepted',updatedAt:now});
  await ref.collection('sessions').doc('future').set({title:`${id} session`,status:'Proposed',proposedBy:id==='received'?outsider.uid:mentor.uid,startsAt:future,updatedAt:now,mode:'Online',durationMinutes:30});
  await ref.collection('sessions').doc('past').set({title:'PAST SESSION',status:'Confirmed',startsAt:past});
 }
 const communityId=`${prefix}-joined`,otherId=`${prefix}-other`;
 for(const id of [communityId,otherId]){await db.doc(`communities/${id}`).set({name:id,status:'Active'});await db.doc(`communities/${id}/posts/public`).set({content:id===communityId?'Joined community content':'PRIVATE_UNJOINED_CONTENT',authorName:'Member',status:'Published',createdAt:now});await db.doc(`communities/${id}/posts/removed`).set({content:'REMOVED_POST',status:'Removed',createdAt:now});}
 await db.doc(`accounts/${viewer.uid}/memberships/${communityId}`).set({joinedAt:now});
 await db.doc(`conversations/${prefix}-request`).set({participants:[viewer.uid,mentor.uid],recipientId:viewer.uid,requesterId:mentor.uid,status:'Pending',names:{[mentor.uid]:'Mentor'},updatedAt:now});
 await db.doc(`conversations/${prefix}-blocked`).set({participants:[viewer.uid,outsider.uid],recipientId:viewer.uid,requesterId:outsider.uid,status:'Pending',names:{[outsider.uid]:'BLOCKED_NAME'},blockedBy:{[viewer.uid]:true},updatedAt:now});
 await db.doc(`projects/${prefix}-project`).set({title:'My team project',visibility:'Published',status:'Open',members:[viewer.uid],ownerId:viewer.uid,updatedAt:now});
 await db.doc(`projects/${prefix}-private`).set({title:'PRIVATE_PROJECT',visibility:'Published',status:'Open',members:[outsider.uid],updatedAt:now});
 await db.doc(`projectApplications/${prefix}`).set({projectId:`${prefix}-project`,projectTitle:'My team project',ownerId:viewer.uid,applicantId:outsider.uid,status:'Pending',updatedAt:now});
 for(const [name,status] of [['saved','Published'],['removed','Removed']]){await db.doc(`resources/${prefix}-${name}`).set({title:name==='saved'?'Saved study guide':'REMOVED_RESOURCE',status,subject:'Testing',course:'BSSE'});await db.doc(`accounts/${viewer.uid}/savedResources/${prefix}-${name}`).set({createdAt:now});}
 await db.doc(`projects/${prefix}-finished`).set({title:'FINISHED_PROJECT',visibility:'Published',status:'Completed',members:[viewer.uid],ownerId:viewer.uid,updatedAt:now});
 const home=await ok('getHomeOverview',viewer,{uid:outsider.uid});
 assert.deepEqual(home.unavailable,[]);assert.equal(home.sessions.length,2);assert.equal(home.activity.length,1);assert.equal(home.saved.length,1);assert.equal(home.projects.length,1);
 assert.ok(home.actions.some(a=>a.kind==='messages'));assert.ok(home.actions.some(a=>a.kind==='project'));assert.equal(home.actions.filter(a=>a.kind==='session').length,2);
 for(const secret of ['PAST SESSION','PRIVATE_UNJOINED_CONTENT','REMOVED_POST','BLOCKED_NAME','PRIVATE_PROJECT','REMOVED_RESOURCE','private session','FINISHED_PROJECT'])assert.ok(!JSON.stringify(home).includes(secret),secret);
 const empty=await user('Empty');const overview=await ok('getHomeOverview',empty,{});for(const k of ['actions','sessions','activity','projects','saved','applications'])assert.deepEqual(overview[k],[]);
 console.log('PASS Home: caller isolation, both mentorship roles, future sessions, joined activity, blocked/removed filtering, actions and empty state');process.exit(0);
})().catch(e=>{console.error(e);process.exit(1);});
