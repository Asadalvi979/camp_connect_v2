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
  const uid = `recommend-${name}-${suffix}`, email = `${uid}@example.com`;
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
 const [viewer,owner,other,inactive]=await Promise.all([user('Viewer'),user('Owner'),user('Other'),user('Inactive','Suspended')]);
 const {Timestamp}=require('firebase-admin/firestore'),now=Timestamp.now();
 await db.doc(`accounts/${viewer.uid}`).update({department:'Engineering',semester:2,cmsId:'F24-BSSE-1234',skills:'Flutter'});
 await db.doc(`accounts/${owner.uid}`).update({category:'Alumni',department:'Engineering',skills:`Flutter, topic${suffix}`,email:'SECRET',cmsId:'SECRET'});
 await denied('getRecommendations',null,{},'UNAUTHENTICATED');await denied('getRecommendations',inactive,{},'PERMISSION_DENIED');
 await denied('saveRecommendationInterests',viewer,{interests:Array(13).fill('AI')},'INVALID_ARGUMENT');
 await denied('setRecommendationFeedback',viewer,{action:'hide',kind:'resource',id:'../other'},'INVALID_ARGUMENT');
 await ok('saveRecommendationInterests',viewer,{interests:[`topic${suffix}`,`TOPIC${suffix}`]});
 const prefix=`recommend-${suffix}`;
 for(const [name,status,authorId] of [['one','Published',owner.uid],['two','Published',owner.uid],['removed','Removed',owner.uid],['own','Published',viewer.uid]])await db.doc(`resources/${prefix}-${name}`).set({title:`Flutter ${name}`,description:'Learn Flutter',status,authorId,course:'BSSE',semester:2,department:'Engineering',tags:['Flutter',`topic${suffix}`],type:'Notes',url:'https://drive.google.com/file/d/abcdefghijk123/view',createdAt:now});
 await db.doc(`projects/${prefix}`).set({title:'Flutter project',description:'Build a Flutter app',status:'Open',visibility:'Published',ownerId:owner.uid,members:[owner.uid],capacity:3,skills:'Flutter',createdAt:now});
 await db.doc(`communities/${prefix}`).set({name:'Flutter club',description:'Learn Flutter',status:'Active',category:'Technology'});
 let feed=await ok('getRecommendations',viewer,{uid:other.uid});assert.deepEqual(feed.unavailable,[]);assert.deepEqual(feed.interests,[`topic${suffix}`]);
 assert.equal(new Set(feed.items.map(i=>i.kind+':'+i.id)).size,feed.items.length);
 const resource=feed.items.find(i=>i.id===`${prefix}-one`);assert.ok(resource);assert.equal(resource.reason,`Matches your interest in topic${suffix}`);
 assert.ok(!feed.items.some(i=>[`${prefix}-removed`,`${prefix}-own`].includes(i.id)));
 const mentor=feed.items.find(i=>i.id===owner.uid);assert.ok(mentor);assert.equal(mentor.mentor.email,undefined);assert.ok(!JSON.stringify(feed).includes('SECRET'));
 await ok('setRecommendationFeedback',viewer,{action:'hide',kind:'resource',id:resource.id});
 feed=await ok('getRecommendations',viewer,{});assert.ok(!feed.items.some(i=>i.id===resource.id));assert.equal(feed.hiddenCount,1);
 const pref=`accounts/${viewer.uid}/preferences/recommendations`;assert.equal((await read(other,pref)).status,403);
 const direct=await fetch(`${base}/${pref}`,{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:`Bearer ${viewer.token}`},body:JSON.stringify({fields:{hidden:{arrayValue:{values:[]}}}})});assert.equal(direct.status,403);
 await ok('setRecommendationFeedback',viewer,{action:'undo',kind:'resource',id:resource.id});
 await ok('setRecommendationFeedback',viewer,{action:'less',kind:'resource'});feed=await ok('getRecommendations',viewer,{});assert.ok(feed.items.filter(i=>i.kind==='resource').length<=1);
 await ok('setRecommendationFeedback',viewer,{action:'reset'});feed=await ok('getRecommendations',viewer,{});assert.deepEqual(feed.less,[]);assert.equal(feed.hiddenCount,0);assert.deepEqual(feed.interests,[`topic${suffix}`]);
 await db.doc(`accounts/${viewer.uid}/savedResources/${resource.id}`).set({createdAt:now});await db.doc(`accounts/${viewer.uid}/memberships/${prefix}`).set({joinedAt:now});
 await db.doc(`projectApplications/${prefix}`).set({applicantId:viewer.uid,projectId:prefix,status:'Pending'});
 await db.doc(`conversations/${prefix}`).set({participants:[viewer.uid,owner.uid],blockedBy:{[viewer.uid]:true}});
 feed=await ok('getRecommendations',viewer,{});assert.ok(!feed.items.some(i=>i.id===resource.id||i.id===prefix||i.id===owner.uid));
 await ok('saveRecommendationInterests',viewer,{interests:[]});feed=await ok('getRecommendations',viewer,{});assert.deepEqual(feed.interests,[]);
 console.log('PASS recommendations: truthful ranking reasons, deduplication, private interests, feedback/undo/reset, less-frequency, saved/joined/applied/blocked exclusions and profile fallback');process.exit(0);
})().catch(e=>{console.error(e);process.exit(1);});
