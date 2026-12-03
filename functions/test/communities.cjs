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
  const admin = await user('CommunityAdmin', 'Active', true);
  const member = await user('CommunityMember');
  const data = {name:`Design circle ${suffix}`,description:'A campus design community.',category:'Programming',department:'BSSE',icon:'code',rules:'Be respectful.\nNo spam.',operationId:'create'};
  await denied('createCommunity',null,data,'UNAUTHENTICATED');
  await denied('createCommunity',member,data,'PERMISSION_DENIED');
  for (const invalid of [{category:'Unknown'},{department:'Unknown'},{icon:'unknown'},{rules:'x'.repeat(2001)},{rules:12}]) {
    await denied('createCommunity',admin,{...data,...invalid},'INVALID_ARGUMENT');
  }
  const first = await ok('createCommunity',admin,data);
  assert.equal((await ok('createCommunity',admin,data)).id,first.id);
  const saved=(await db.doc(`communities/${first.id}`).get()).data();
  for (const key of ['name','description','category','department','icon','rules']) assert.equal(saved[key],data[key]);
  const audits=await db.collection('auditLog').where('target','==',first.id).get();
  assert.equal(audits.size,1);
  await denied('createCommunity',admin,{...data,operationId:'duplicate'},'ALREADY_EXISTS');
  const legacy=await ok('createCommunity',admin,{name:`Legacy ${suffix}`,description:'Existing client',operationId:'legacy'});
  const old=(await db.doc(`communities/${legacy.id}`).get()).data();
  assert.equal(old.category,'General'); assert.equal(old.department,'All Departments'); assert.equal(old.icon,'groups'); assert.equal(old.rules,'');
  assert.equal((await read(member,`communities/${first.id}`)).status,200);
  console.log('PASS community authorization, metadata validation, persistence, duplicate prevention, retry and legacy defaults');
})().catch(e=>{console.error(e);process.exitCode=1;});
