// Run after seed:demo against disposable local emulators.
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const path = require('node:path');
process.env.FIRESTORE_EMULATOR_HOST='127.0.0.1:8088';
process.env.FIREBASE_AUTH_EMULATOR_HOST='127.0.0.1:9099';
const {initializeApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {getAuth}=require('firebase-admin/auth');
initializeApp({projectId:'demo-campconnect'});
const db=getFirestore(), auth=getAuth(), script=path.join(__dirname,'../scripts/seed-demo.cjs');
(async()=>{
  for(const [key,value] of [['FIRESTORE_EMULATOR_HOST','firestore.googleapis.com:443'],['FIREBASE_AUTH_EMULATOR_HOST','identitytoolkit.googleapis.com:443'],['GCLOUD_PROJECT','production-project']]){
    const r=spawnSync(process.execPath,[script],{env:{...process.env,[key]:value},encoding:'utf8'});
    assert.notEqual(r.status,0);assert.match(r.stderr,/local emulators|demo-campconnect/);
  }
  assert.equal((await db.doc('demoSeeds/review-v1').get()).data().status,'Complete');
  for(const role of ['student','senior','alumni','pending','suspended','admin']){
    const r=await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:`${role}@campconnect.test`,password:'Demo12345!',returnSecureToken:true})});
    const result=await r.json();assert.ok(result.idToken,JSON.stringify(result));assert.equal(result.localId,`demo-review-${role}`);
  }
  assert.equal((await auth.getUser('demo-review-admin')).customClaims.admin,true);
  assert.equal((await db.doc('accounts/demo-review-admin').get()).exists,false);
  assert.equal((await db.doc('accounts/demo-review-pending').get()).data().status,'Pending Admin Review');
  assert.equal((await db.doc('accounts/demo-review-suspended').get()).data().status,'Suspended');
  const project=db.doc('projects/demo-review-planner'), original=(await project.get()).data();
  assert.deepEqual(original.members.sort(),['demo-review-alumni','demo-review-student']);
  assert.equal((await db.collection('accounts/demo-review-student/memberships').get()).size,3);
  for(const id of ['notes','interviews'])assert.equal((await db.doc(`resources/demo-review-${id}`).get()).data().url,'');
  const welcome=db.doc('accounts/demo-review-student/notifications/announcement-demo-review-welcome');
  for(let i=0;i<60&&!(await welcome.get()).exists;i++)await new Promise(r=>setTimeout(r,250));
  assert.ok((await welcome.get()).exists,'Announcement trigger did not deliver');
  const notifications=(await db.collection('accounts/demo-review-student/notifications').get()).size;
  await project.update({title:'Reviewer changed this project title'});
  const oldRead=(await welcome.get()).data().read;
  await welcome.update({read:true});
  try{
    const rerun=spawnSync(process.execPath,[script],{env:process.env,encoding:'utf8',timeout:60000});
    assert.equal(rerun.status,0,rerun.stderr);assert.match(rerun.stdout,/already present/);
    assert.equal((await project.get()).data().title,'Reviewer changed this project title');
    assert.equal((await welcome.get()).data().read,true);
    assert.equal((await db.collection('accounts/demo-review-student/notifications').get()).size,notifications);
  }finally{await project.update({title:original.title});await welcome.update({read:oldRead});}
  console.log('PASS demo fixtures: all logins, admin claim, review states, memberships, project team, announcement delivery, disabled resource placeholders, local-only guards and rerun preservation');
})().catch(e=>{console.error(e);process.exitCode=1;});
