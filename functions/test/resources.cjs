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
  const uid = `resource-${name}-${suffix}`, email = `${uid}@example.com`;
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
 const [owner,reader,outsider,inactive,admin]=await Promise.all([user('Owner'),user('Reader'),user('Outsider'),user('Inactive','Suspended'),user('Admin','Active',true)]);
 await db.doc(`accounts/${owner.uid}`).update({department:'Software Engineering',bio:'Public bio',skills:'Flutter',email:'PRIVATE',cmsId:'PRIVATE'});
 const input={id:`library-${suffix}`,title:'Testing notes',description:'A practical guide to software testing.',course:'BSSE',semester:4,url:'https://drive.google.com/file/d/abcdefghijk123/view?resourcekey=0-key',subject:'Software Testing',department:'Software Engineering',type:'Notes',academicSession:'F24',tags:['testing','quality']};
 for(const invalid of [{type:'Wrong'},{tags:['x'.repeat(31)]},{tags:Array(9).fill('tag')},{subject:'x'.repeat(101)},{url:'https://drive.google.com/drive/folders/abcdefghijk123'}])await denied('saveResource',owner,{...input,...invalid},'INVALID_ARGUMENT');
 await ok('saveResource',owner,{...input,authorCategory:'Admin'});
 const ref=db.doc(`resources/${input.id}`);let d=(await ref.get()).data();assert.equal(d.authorCategory,'Junior Student');assert.deepEqual(d.tags,input.tags);
 const legacy={...input};for(const key of ['type','subject','department','academicSession','tags'])delete legacy[key];
 await ok('saveResource',owner,legacy);d=(await ref.get()).data();assert.equal(d.subject,input.subject);assert.deepEqual(d.tags,input.tags);
 await denied('saveResource',reader,input,'PERMISSION_DENIED');
 await denied('setResourceSaved',inactive,{id:input.id,saved:true},'PERMISSION_DENIED');
 await denied('setResourceSaved',reader,{id:input.id,saved:'yes'},'INVALID_ARGUMENT');
 await ok('setResourceSaved',reader,{id:input.id,saved:true});
 await ok('setResourceSaved',reader,{id:input.id,saved:true});
 const bookmark=`accounts/${reader.uid}/savedResources/${input.id}`;
 assert.equal((await read(reader,bookmark)).status,200);assert.equal((await read(outsider,bookmark)).status,403);
 const write=await fetch(`${base}/${bookmark}`,{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:`Bearer ${reader.token}`},body:JSON.stringify({fields:{resourceId:{stringValue:'forged'}}})});assert.equal(write.status,403);
 let saved=await ok('listSavedResources',reader,{});assert.equal(saved.resources.length,1);assert.equal(saved.resources[0].subject,input.subject);
 assert.equal((await ok('listSavedResources',outsider,{})).resources.length,0);
 const profile=await ok('getResourceAuthor',reader,{id:input.id});assert.equal(profile.name,'Owner');assert.equal(profile.bio,'Public bio');assert.equal(profile.email,undefined);assert.equal(profile.cmsId,undefined);
 await ok('reportResource',reader,{id:input.id,reason:'Broken link: file was deleted.'});
 const reportId=createHash('sha256').update(`resource:${reader.uid}:${input.id}`).digest('hex');
 await ok('moderateResource',admin,{reportId,decision:'dismiss'});
 await ok('reportResource',reader,{id:input.id,reason:'Access denied: permissions changed.'});
 assert.equal((await db.doc(`reports/${reportId}`).get()).data().status,'Open');
 await ok('removeResource',owner,{id:input.id});
 saved=await ok('listSavedResources',reader,{});assert.deepEqual(saved.resources,[{id:input.id,unavailable:true}]);
 await denied('getResourceAuthor',reader,{id:input.id},'NOT_FOUND');
 await denied('setResourceSaved',reader,{id:input.id,saved:true},'NOT_FOUND');
 await ok('setResourceSaved',reader,{id:input.id,saved:false});assert.equal((await ok('listSavedResources',reader,{})).resources.length,0);
 for(let i=0;i<31;i++)await db.doc(`accounts/${reader.uid}/savedResources/paged-${i.toString().padStart(2,'0')}`).set({resourceId:`paged-${i}`,createdAt:require('firebase-admin/firestore').Timestamp.now()});
 const page1=await ok('listSavedResources',reader,{}),page2=await ok('listSavedResources',reader,{cursor:page1.cursor});assert.equal(page1.resources.length,30);assert.equal(page2.resources.length,1);assert.equal(page2.cursor,null);
 console.log('PASS resource metadata, legacy edits, bookmark privacy/pagination, removed-item handling, author projection and broken-link report reopening');process.exit(0);
})().catch(e=>{console.error(e);process.exit(1);});
