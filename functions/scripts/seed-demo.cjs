// Local review fixtures only. Never run against a live Firebase project.
const {randomUUID, createHash} = require('node:crypto');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const PROJECT = 'demo-campconnect', VERSION = 'review-v1', PASSWORD = 'Demo12345!';
for (const [key, expected] of Object.entries({FIREBASE_AUTH_EMULATOR_HOST:'127.0.0.1:9099', FIRESTORE_EMULATOR_HOST:'127.0.0.1:8088'})) {
  if (process.env[key] && process.env[key] !== expected) throw new Error(`${key} must be ${expected}. This command only seeds local emulators.`);
  process.env[key] = expected;
}
if (process.env.GCLOUD_PROJECT && process.env.GCLOUD_PROJECT !== PROJECT) throw new Error('Use the demo-campconnect project for review fixtures.');
initializeApp({projectId:PROJECT});
const db = getFirestore(), auth = getAuth(), hash = s => createHash('sha256').update(s).digest('hex');
const people = [
  {key:'student',name:'Areeba Khan',category:'Junior Student',semester:2,cmsId:'F24-BSSE-9001',department:'Software Engineering',bio:'Learning Flutter and looking for a friendly study group.',skills:'Flutter, Dart, UI design'},
  {key:'senior',name:'Hamza Ahmed',category:'Senior Student',semester:6,cmsId:'F22-BSCS-9002',department:'Computer Science',bio:'Happy to help juniors with programming and project planning.',skills:'Python, Firebase, mentoring'},
  {key:'alumni',name:'Sara Malik',category:'Alumni',semester:null,cmsId:'F19-BSSE-9003',department:'Software Engineering',degree:'BSSE',graduationYear:'2023',bio:'Graduate software engineer offering career and portfolio advice.',skills:'Flutter, interviews, portfolios',company:'Demo Software Studio',jobTitle:'Software Engineer'},
  {key:'pending',name:'Bilal Hassan',category:'Alumni',semester:null,cmsId:'F20-BSCS-9004',department:'Computer Science',degree:'BSCS',graduationYear:'2024',status:'Pending Admin Review',bio:'Demo alumni application awaiting administrator approval.',skills:'Web development'},
  {key:'suspended',name:'Zain Ali',category:'Junior Student',semester:3,cmsId:'F24-BSAI-9005',department:'Artificial Intelligence',bio:'Demo account for reviewing restricted access.',skills:'Python'},
  {key:'admin',name:'Demo Administrator',admin:true},
].map(p => ({...p,uid:`demo-review-${p.key}`,email:`${p.key}@campconnect.test`}));
const person = key => people.find(p => p.key === key);
const token = new Map();
const manifest = db.doc(`demoSeeds/${VERSION}`), runId = randomUUID();
let locked = false, state;
function printAccounts(existing = false) {
  console.log(existing ? '\nDemo data is already present. Your review changes have been preserved.' : '\nDemo review data is ready.');
  console.table(people.map(p => ({role:p.key,email:p.email,password:PASSWORD})));
  console.log('These are local emulator credentials only. If you changed a demo password, use your changed password.');
  console.log('Chrome: flutter run -d chrome --dart-define=EMULATOR_HOST=127.0.0.1');
  console.log('Review guide: Documentation/Demo-Review-Guide.md');
}
async function request(url, options = {}) {
  const response = await fetch(url, {...options, signal:AbortSignal.timeout(15000)});
  return response.json();
}
async function login(key) {
  if (token.has(key)) return token.get(key);
  const r = await request('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo', {method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:person(key).email,password:PASSWORD,returnSecureToken:true})});
  if (!r.idToken) throw new Error(`Could not sign in to ${key}. A demo password may have been changed; no passwords were reset.`);
  token.set(key,r.idToken); return r.idToken;
}
async function call(name, key, data) {
  const r = await request(`http://127.0.0.1:5001/${PROJECT}/us-central1/${name}`, {method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${await login(key)}`},body:JSON.stringify({data})});
  if (r.error) throw new Error(`${name}: ${r.error.message}`);
  if (!r.result) throw new Error(`${name}: unexpected emulator response.`);
  return r.result;
}
async function once(key, fn) {
  if (Object.hasOwn(state.steps,key)) return state.steps[key];
  const result = await fn() ?? true;
  await manifest.update({[`steps.${key}`]:result, leaseUntil:Timestamp.fromMillis(Date.now()+300000)});
  state.steps[key] = result;
  return result;
}
async function absent(ref) {if ((await ref.get()).exists) throw new Error(`Existing record conflicts with demo fixtures: ${ref.path}. Nothing will be overwritten.`);}
async function seed() {
  // Confirm the emulator endpoints before creating any records.
  const probe = await request(`http://127.0.0.1:5001/${PROJECT}/us-central1/listMessagingMembers`, {method:'POST',headers:{'Content-Type':'application/json'},body:'{"data":{}}'});
  if (probe.error?.status !== 'UNAUTHENTICATED') throw new Error('Start the matching Auth, Firestore and Functions emulators first.');
  await auth.listUsers(1);
  const current = await manifest.get();
  if (current.data()?.status === 'Complete') {
    for (const p of people) {try {await auth.getUser(p.uid);} catch(e) {if(e.code==='auth/user-not-found')throw new Error('Demo Auth accounts are missing while Firestore fixtures remain. Import Auth and Firestore together, or start a fresh emulator dataset.');throw e;}}
    printAccounts(true);return;
  }
  if (!current.exists) {
    for (const p of people) {
      for (const find of [()=>auth.getUser(p.uid),()=>auth.getUserByEmail(p.email)]) {
        try {await find();throw new Error(`Demo account collision: ${p.email}. Existing accounts will not be replaced.`);} catch(e) {if(e.code!=='auth/user-not-found')throw e;}
      }
      await absent(db.doc(`accounts/${p.uid}`));
      await absent(db.doc(`profiles/${p.uid}`));
      if(p.cmsId)await absent(db.doc(`cmsReservations/${p.cmsId}`));
    }
    for(const slug of ['planner','portfolio'])await absent(db.doc(`projects/demo-review-${slug}`));
    for(const slug of ['notes','interviews'])await absent(db.doc(`resources/demo-review-${slug}`));
    for(const slug of ['welcome','draft'])await absent(db.doc(`announcements/demo-review-${slug}`));
    for(const name of ['Demo Flutter Lab','Demo Career Circle','Demo Campus Life'])await absent(db.doc(`communityNames/${hash(name.toLowerCase())}`));
  }
  await db.runTransaction(async tx=>{
    const existing=await tx.get(manifest), data=existing.data();
    if(data?.status==='Complete')throw new Error('Another seed run has completed. Run this command again to see the accounts.');
    if(data?.status==='Running' && data.leaseUntil?.toMillis()>Date.now())throw new Error('A demo seed run is already in progress. If it was interrupted, retry after five minutes.');
    state=data||{steps:{},createdAt:Timestamp.now()};
    tx.set(manifest,{...state,status:'Running',runId,leaseUntil:Timestamp.fromMillis(Date.now()+300000)});
  });
  locked=true;
  for(const p of people)await once(`account_${p.key}`,async()=>{
    let user;
    try{user=await auth.getUser(p.uid);}catch(e){if(e.code!=='auth/user-not-found')throw e;user=await auth.createUser({uid:p.uid,email:p.email,password:PASSWORD,displayName:p.name,emailVerified:true});}
    if(user.email!==p.email)throw new Error(`Unexpected owner for demo UID ${p.uid}.`);
    await auth.setCustomUserClaims(p.uid,{...user.customClaims,demoFixture:VERSION,...(p.admin?{admin:true}:{})});
    if(p.admin)return true; // Keep admin out of member directories.
    const fields={name:p.name,email:p.email,cmsId:p.cmsId,category:p.category,semester:p.semester,department:p.department,bio:p.bio,skills:p.skills,degree:p.degree||'',graduationYear:p.graduationYear||null,company:p.company||'',jobTitle:p.jobTitle||'',status:p.status||'Active',mentorshipAvailable:true,demoFixture:VERSION,createdAt:Timestamp.now()};
    await db.runTransaction(async tx=>{
      const a=db.doc(`accounts/${p.uid}`),reservation=db.doc(`cmsReservations/${p.cmsId}`),[old,res]=await Promise.all([tx.get(a),tx.get(reservation)]);
      if(old.exists&&old.data().demoFixture!==VERSION)throw new Error('Refusing to overwrite a non-demo account.');
      if(res.exists&&res.data().uid!==p.uid)throw new Error('CMS ID is already reserved by another account.');
      if(!old.exists){tx.create(a,fields);tx.set(reservation,{uid:p.uid});tx.set(db.doc(`profiles/${p.uid}`),{name:p.name,department:p.department,bio:p.bio,skills:p.skills,company:p.company||'',jobTitle:p.jobTitle||'',category:p.category,semester:p.semester,degree:p.degree||'',graduationYear:p.graduationYear||null});}
    });return true;
  });
  const communities=[];
  for(const [i,name] of ['Demo Flutter Lab','Demo Career Circle','Demo Campus Life'].entries()) {
    const c=await once(`community_${i}`,()=>call('createCommunity','admin',{name,description:['Build Flutter apps, ask questions and join study sessions.','Discuss portfolios, internships and career preparation.','Share campus activities and meet other students.'][i],operationId:`demo-review-community-${i}`}));communities.push(c.id);
    for(const who of ['student','senior','alumni'])await once(`join_${i}_${who}`,()=>call('setCommunityMembership',who,{communityId:c.id,join:true}));
  }
  const posts=[
    ['student',communities[0],'Weekly Flutter study circle','Let’s review navigation and form validation together. Bring one question and a small example.'],
    ['senior',communities[0],'How to structure your first project','Start with a small working flow, then separate screens, state and data access. Share your progress here.'],
    ['alumni',communities[1],'Portfolio review checklist','Show the problem, your contribution, screenshots and a short README. A clear small project is a great start.'],
    ['alumni',communities[2],'Demo moderation practice','This harmless sample post is reported so administrators can practice reviewing and dismissing a report.'],
  ];
  const postIds=[];
  for(const [i,[who,communityId,title,content]] of posts.entries())postIds.push((await once(`post_${i}`,()=>call('publishPost',who,{communityId,title,content,operationId:`demo-review-post-${i}`}))).postId);
  await once('comment',()=>call('addComment','senior',{communityId:communities[0],postId:postIds[0],content:'I can help with Firebase setup and debugging. Count me in!',operationId:'demo-review-comment'}));
  await once('reaction',()=>call('setPostReaction','alumni',{communityId:communities[0],postId:postIds[0],helpful:true}));
  await once('report',()=>call('reportPost','student',{communityId:communities[2],postId:postIds[3],reason:'Demo review: practice dismissing a report.'}));
  async function mentorship(from,to,key,accept=false){
    const id=hash(`${person(from).uid}:${person(to).uid}`);
    await once(`mentor_${key}`,async()=> (await db.doc(`mentorshipRequests/${id}`).get()).exists?{id}:call('requestMentorship',from,{mentorId:person(to).uid,message:'I would appreciate guidance on project planning and career preparation.'}));
    if(accept)await once(`mentor_accept_${key}`,async()=> (await db.doc(`mentorshipRequests/${id}`).get()).data().status==='Accepted'?true:call('respondMentorship',to,{id,action:'accept'}));
  }
  await mentorship('student','alumni','accepted',true);
  await mentorship('senior','alumni','alumni_pending');
  await mentorship('student','senior','senior_pending');
  const chat=await once('chat',()=>call('openConversation','student',{peerId:person('alumni').uid}));
  await once('message_student',()=>call('sendMessage','student',{id:chat.id,content:'Hello Sara! Could you review my project idea?',operationId:'demo-review-hello'}));
  await once('message_alumni',()=>call('sendMessage','alumni',{id:chat.id,content:'Of course. Start with the problem you want to solve and a small feature list.',operationId:'demo-review-reply'}));
  await once('message_request',()=>call('openConversation','senior',{peerId:person('student').uid,intro:'Hi! Would you like to join our Flutter study group?'}));
  const project={id:'demo-review-planner',title:'Campus study planner',description:'Build a shared study planner for assignments, revision sessions and student study groups.',skills:'Flutter, Firebase, UI design',roles:'Mobile developer and designer',capacity:4,status:'Open'};
  await once('project',()=>call('saveProject','student',project));
  const application=await once('project_alumni',()=>call('applyToProject','alumni',{id:project.id,message:'I can help review the architecture and mentor the team.'}));
  await once('project_accept',()=>call('reviewProjectApplication','student',{id:application.id,decision:'accept'}));
  await once('project_senior',()=>call('applyToProject','senior',{id:project.id,message:'I can build the Firebase integration and write tests.'}));
  await once('team_message',()=>call('sendProjectMessage','alumni',{id:project.id,content:'Let’s agree on the first three screens before building the backend.',operationId:'demo-review-team-message'}));
  await once('project_closed',()=>call('saveProject','senior',{id:'demo-review-portfolio',title:'Student portfolio starter',description:'A sample closed project showing a team that is no longer accepting applications.',skills:'HTML, CSS, writing',roles:'Designer',capacity:3,status:'Closed'}));
  // No invented Drive files: these review cards remain disabled until their owner adds a real link.
  for(const [slug,title,course,semester,who] of [['notes','Programming fundamentals — sample notes','BSSE',2,'student'],['interviews','Interview preparation — sample checklist','BSCS',6,'alumni']])await once(`resource_${slug}`,async()=>{const resourceRef=db.doc(`resources/demo-review-${slug}`),existing=await resourceRef.get();if(existing.exists){if(existing.data().demoFixture!==VERSION)throw new Error('Resource fixture collision.');return true;}await resourceRef.create({title,description:'Demo listing only. The owner can choose Edit and add a real Google Drive file link to try opening a resource.',course,semester,url:'',authorId:person(who).uid,authorName:person(who).name,status:'Published',demoFixture:VERSION,createdAt:Timestamp.now(),updatedAt:Timestamp.now()});return true;});
  await once('announcement',()=>call('saveAnnouncement','admin',{id:'demo-review-welcome',title:'Welcome to the CampConnect demo',body:'Explore communities, request guidance, review project applications and try private messaging. All accounts and content in this demo are fictional review fixtures. Sign in with the admin account to review the pending alumni application and reported post.',audience:['Junior Student','Senior Student','Alumni'],status:'Published',version:0,operationId:'demo-review-publish'}));
  await once('announcement_draft',()=>call('saveAnnouncement','admin',{id:'demo-review-draft',title:'Draft: campus workshop',body:'This draft is visible only to administrators. Preview it, choose an audience and publish when you are ready to test delivery.',audience:['Junior Student'],status:'Draft',version:0,operationId:'demo-review-draft'}));
  await once('suspend',()=>call('setMemberStatus','admin',{uid:person('suspended').uid,status:'Suspended',reason:'Demo restriction only. Use the admin account to reactivate this member.',version:0,operationId:'demo-review-suspend'}));
  await manifest.update({status:'Complete',completedAt:Timestamp.now(),leaseUntil:null});locked=false;printAccounts();
}
seed().catch(async error=>{
  if(locked)await db.runTransaction(async tx=>{const d=await tx.get(manifest);if(d.data()?.runId===runId)tx.update(manifest,{status:'Failed',leaseUntil:null});}).catch(()=>{});
  console.error(`Demo seed failed: ${error.message}`);
  console.error('Keep local Auth (9099), Firestore (8088) and Functions (5001) emulators running, then retry. Existing data is not reset.');
  process.exitCode=1;
});
