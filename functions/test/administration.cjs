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
  const [member, senior, pending, admin, otherAdmin] = await Promise.all([user('Member'), user('Senior'), user('Pending','Pending Admin Review'), user('Admin','Active',true), user('OtherAdmin','Active',true)]);
  await db.doc(`accounts/${senior.uid}`).update({category:'Senior Student'});
  await db.doc(`accounts/${pending.uid}`).update({category:'Alumni'});
  const change={uid:member.uid,status:'Suspended',reason:'Review requested by campus administration.',version:0,operationId:'suspend'};
  await denied('setMemberStatus',member,change,'PERMISSION_DENIED');
  await denied('setMemberStatus',admin,{...change,uid:admin.uid},'PERMISSION_DENIED');
  await denied('setMemberStatus',admin,{...change,uid:otherAdmin.uid},'PERMISSION_DENIED');
  await denied('setMemberStatus',admin,{...change,uid:pending.uid,status:'Active'},'FAILED_PRECONDITION');
  await denied('setMemberStatus',admin,{...change,reason:''},'INVALID_ARGUMENT');
  await ok('setMemberStatus',admin,change);
  await ok('setMemberStatus',admin,change);
  assert.equal((await db.doc(`accounts/${member.uid}`).get()).data().statusVersion,1);
  const updates=await db.collection(`accounts/${member.uid}/notifications`).get();
  assert.equal(updates.size,1);
  assert.equal((await read(member,`accounts/${member.uid}/notifications/${updates.docs[0].id}`)).status,200);
  assert.equal((await read(senior,`accounts/${member.uid}/notifications/${updates.docs[0].id}`)).status,403);
  await ok('markNotificationsRead',member,{ids:[updates.docs[0].id]});
  await denied('saveProject',member,{id:'suspended',title:'Test',description:'Test',skills:'Test',roles:'Test',capacity:2,status:'Open'},'PERMISSION_DENIED');
  await denied('setMemberStatus',admin,{...change,status:'Active',operationId:'stale'},'ABORTED');
  await ok('setMemberStatus',admin,{...change,status:'Active',version:1,operationId:'restore'});
  await ok('setMemberStatus',admin,{...change,status:'Deactivated',version:2,operationId:'deactivate'});
  await ok('setMemberStatus',admin,{...change,status:'Active',version:3,operationId:'restore-again'});
  await ok('reviewAlumni',admin,{uid:pending.uid,decision:'information',reason:'Confirm your graduation year.'});
  const notice=(await db.collection(`accounts/${pending.uid}/notifications`).get()).docs[0];
  assert.equal(notice.data().type,'account');
  assert.equal((await read(pending,notice.ref.path)).status,200);
  await ok('markNotificationsRead',pending,{ids:[notice.id]});
  // More than one delivery page, with distinct audience/status exclusions.
  const batch=db.batch();for(let i=0;i<105;i++)batch.set(db.doc(`accounts/broadcast-${suffix}-${String(i).padStart(3,'0')}`),{status:'Active',category:'Junior Student',name:'Delivery test'});await batch.commit();
  const a={id:`notice-${suffix}`,title:'Campus workshop',body:'Join the Flutter workshop on campus.',audience:['Junior Student'],status:'Draft',version:0,operationId:'draft'};
  await denied('saveAnnouncement',member,a,'PERMISSION_DENIED');
  await ok('saveAnnouncement',admin,a);
  assert.equal((await read(member,`announcements/${a.id}`)).status,403);
  assert.equal((await read(admin,`announcements/${a.id}`)).status,200);
  assert.equal((await db.doc(`announcements/${a.id}`).get()).data().issuedBy,'Campus Administration');
  const published={...a,status:'Published',version:1,operationId:'publish',expiresAt:new Date(Date.now()+3600000).toISOString()};
  await ok('saveAnnouncement',admin,published);await ok('saveAnnouncement',admin,published);
  assert.equal((await read(member,`announcements/${a.id}`)).status,200);
  assert.equal((await read(senior,`announcements/${a.id}`)).status,403);
  assert.equal((await read(pending,`announcements/${a.id}`)).status,403);
  const { _deliverAnnouncementForTest: deliver } = require('../administration');
  // Exercise worker deterministically too; simultaneous trigger delivery must be safe.
  for(let round=0;round<15;round++){
    const tasks=await db.collection('announcementDeliveries').where('announcementId','==',a.id).get();
    for(const task of tasks.docs)await deliver(task.id);
    const remains=await db.collection('announcementDeliveries').where('announcementId','==',a.id).where('status','==','Pending').get();
    if(remains.empty)break;
  }
  const delivery=await db.doc(`accounts/${member.uid}/notifications/announcement-${a.id}`).get();assert.ok(delivery.exists);
  assert.equal((await db.doc(`accounts/${senior.uid}/notifications/announcement-${a.id}`).get()).exists,false);
  assert.equal((await db.doc(`accounts/${pending.uid}/notifications/announcement-${a.id}`).get()).exists,false);
  assert.ok((await db.doc(`accounts/broadcast-${suffix}-104/notifications/announcement-${a.id}`).get()).exists);
  await ok('markNotificationsRead',member,{ids:[delivery.id]});await deliver(a.id);assert.equal((await delivery.ref.get()).data().read,true);
  await denied('saveAnnouncement',admin,{...published,title:'Stale edit',operationId:'stale-edit'},'ABORTED');
  await denied('saveAnnouncement',admin,{...published,version:2,audience:['Senior Student'],operationId:'audience-edit'},'FAILED_PRECONDITION');
  await ok('saveAnnouncement',admin,{...published,version:2,operationId:'edit',body:'Updated workshop details.',expiresAt:null});
  assert.equal((await db.doc(`announcements/${a.id}`).get()).data().expiresAt,null);
  assert.equal((await delivery.ref.get()).data().read,true);
  await ok('saveAnnouncement',admin,{...published,version:3,status:'Withdrawn',operationId:'withdraw'});
  assert.equal((await read(member,`announcements/${a.id}`)).status,403);
  await denied('saveAnnouncement',admin,{...published,version:4,operationId:'restore-announcement'},'FAILED_PRECONDITION');
  const timed={id:`timed-${suffix}`,title:'Scheduled workshop',body:'See the workshop details.',audience:['Junior Student'],status:'Scheduled',type:'Event',priority:'Urgent',issuedBy:'Examination Office',actionLabel:'Register',actionUrl:'https://example.edu/register',scheduledAt:new Date(Date.now()+60000).toISOString(),expiresAt:new Date(Date.now()+180000).toISOString(),version:0,operationId:'schedule'};
  await denied('saveAnnouncement',member,timed,'PERMISSION_DENIED');
  await denied('saveAnnouncement',admin,{...timed,actionUrl:'http://example.edu'},'INVALID_ARGUMENT');
  await denied('saveAnnouncement',admin,{...timed,type:'Other'},'INVALID_ARGUMENT');
  await denied('saveAnnouncement',admin,{...timed,issuedBy:''},'INVALID_ARGUMENT');
  await denied('saveAnnouncement',admin,{...timed,issuedBy:'x'.repeat(101)},'INVALID_ARGUMENT');
  await denied('saveAnnouncement',admin,{...timed,expiresAt:new Date(Date.now()+10000).toISOString()},'INVALID_ARGUMENT');
  await ok('saveAnnouncement',admin,timed);
  assert.equal((await read(member,`announcements/${timed.id}`)).status,403);
  const timedDoc=(await db.doc(`announcements/${timed.id}`).get()).data();
  assert.equal(timedDoc.priority,'Urgent');assert.equal(timedDoc.issuedBy,'Examination Office');assert.equal(timedDoc.actionLabel,'Register');
  const {Timestamp}=require('firebase-admin/firestore');
  const { _processAnnouncementTimersForTest: tick }=require('../administration');
  await tick(Timestamp.fromMillis(Date.now()+90000));
  assert.equal((await db.doc(`announcements/${timed.id}`).get()).data().status,'Published');
  assert.equal((await read(member,`announcements/${timed.id}`)).status,200);
  await tick(Timestamp.fromMillis(Date.now()+90000));
  assert.equal((await db.collection('announcementDeliveries').where('announcementId','==',timed.id).get()).size,1);
  await tick(Timestamp.fromMillis(Date.now()+240000));
  assert.equal((await db.doc(`announcements/${timed.id}`).get()).data().status,'Expired');
  assert.equal((await read(member,`announcements/${timed.id}`)).status,403);
  const direct=await fetch(`${base}/announcements/forged`,{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:`Bearer ${admin.token}`},body:JSON.stringify({fields:{status:{stringValue:'Published'}}})});assert.equal(direct.status,403);
  const tasks=await db.collection('announcementDeliveries').where('announcementId','==',a.id).get();assert.ok(tasks.size>=2);assert.ok(tasks.docs.every(d=>d.data().status==='Complete'));
  console.log('PASS administration: protected roles, status transitions, stale edits, account notices, audience authorization, multi-page delivery, retry safety and withdrawal');
})().catch(e=>{console.error(e);process.exitCode=1;});
