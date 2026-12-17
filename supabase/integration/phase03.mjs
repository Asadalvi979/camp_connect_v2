import {seedSyntheticCatalog,studentSelection} from './synthetic-catalog.mjs';
import {socketJoin,otpFor} from './transport.mjs';
import { strict as assert } from 'node:assert';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { fixtureAccount } from './synthetic-account.mjs';
import postgres from 'postgres';
import { readFile, writeFile } from 'node:fs/promises';
import { fixturePassword, localTarget } from './local-target.mjs';

const cfg = await localTarget();
const sql = postgres(cfg.DB_URL, { max: 2, prepare: false, connect_timeout: 8, onnotice() {} });
const pass = await fixturePassword();
const digest = (b) => createHash('sha256').update(b).digest('hex');
const key = cfg.PUBLISHABLE_KEY;
const actors = {};
const matrix = [
  ['student','Junior Student','Active','A'], ['alumni','Alumni','Active','A'],
  ['outsider','Senior Student','Active','B'], ['pending','Alumni','Pending Admin Review','B'],
  ['info','Alumni','Needs Information','A'], ['rejected','Alumni','Rejected','A'],
  ['suspended','Junior Student','Suspended','A'], ['inactive','Junior Student','Deactivated','B'],
  ['admin','Admin','Active','A'], ['moved','Junior Student','Active','B'],
];
const email = name => 'p03-'+name+'@'+(['student','moved','outsider','suspended','inactive'].includes(name)?'student.riphahsahiwal.edu.pk':'campconnect.invalid');
async function request(path, { method='GET', token, body, binary, extra={} }={}) {
  const headers = { apikey: key, ...extra };
  if (token) headers.authorization = 'Bearer ' + token;
  if (body !== undefined) headers['content-type'] = binary ? 'image/png' : 'application/json';
  return fetch(new URL(path, cfg.API_URL), { method, headers, redirect:'error',
    signal: AbortSignal.timeout(120000), body: body === undefined ? undefined : binary ? body : JSON.stringify(body) });
}
async function jsonOk(response) {
  assert.ok(response.ok, 'Service HTTP ' + response.status);
  return response.json();
}
async function login(name, password=pass) {
  return jsonOk(await request('/auth/v1/token?grant_type=password', {
    method:'POST', body:{email:email(name),password} }));
}
async function record(collection, id, data) {
  await sql`insert into public.campus_records(collection,id,data) values(${collection},${id},${sql.json(data)})
    on conflict(collection,id) do nothing`;
}
async function rows(token, collection, id) {
  const q = new URLSearchParams({ select:'id', collection:'eq.'+collection, id:'eq.'+id });
  return jsonOk(await request('/rest/v1/campus_records?'+q,{token}));
}
async function fixtures() {
  for (const [name,category,status,department] of matrix) {
    let [user] = await sql`select id from auth.users where email=${email(name)}`;
    if (!user) {
      const result = await fetch(new URL('/auth/v1/admin/users',cfg.API_URL), {
        method:'POST', redirect:'error', signal:AbortSignal.timeout(15000),
        headers:{apikey:cfg.SERVICE_ROLE_KEY, authorization:'Bearer '+cfg.SERVICE_ROLE_KEY,'content-type':'application/json'},
        body:JSON.stringify({email:email(name),password:pass,email_confirm:true,
          app_metadata:{admin:name==='admin'},user_metadata:{fixture:'CampConnect Phase 03'}}) });
      user = await jsonOk(result);
    }
    actors[name] = user.id;
    // Auth metadata is historical fixture data. Only the database operator provisions Admin.
    if (!(await sql`select uid from campus_private.accounts where uid=${user.id}`).length) {
      await sql.begin(tx=>fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:user.id,role:category.endsWith('Student')?'Student':category,
        status,cohort:category.endsWith('Student')?category:null,details:{name:'TEST Phase 03 '+name,department:'TEST '+department}}));
    }
  }
  // Synthetic publication replay actor has an explicitly reviewed assignment.
  await seedSyntheticCatalog((q,v)=>sql.unsafe(q,v));
  const {departmentId,programId,semesterId}=studentSelection();
  await sql`insert into campus_private.academic_assignments(uid,department_id,program_id,semester_id,verified_by)
    values(${actors.student},${departmentId},${programId},${semesterId},${actors.admin}) on conflict(uid) do nothing`;
  await record('communities','p03-private',{name:'TEST private department',status:'Active',
    departmentId,department:'TEST A',category:'Department',privacy:'Private',audience:'Department'});
  // Reconcile this single owned synthetic fixture when reusing a pre-catalog stack.
  await sql`update public.campus_records set data=data||jsonb_build_object('departmentId',${departmentId}::text)
    where collection='communities' and id='p03-private' and data->>'name'='TEST private department'`;
  await record('accounts/'+actors.student+'/memberships','p03-private',{communityId:'p03-private'});
  // Simulate a member whose department changed after the legacy membership was created.
  await record('accounts/'+actors.moved+'/memberships','p03-private',{communityId:'p03-private'});
  await record('projects','p03-project',{ownerId:actors.student,members:[actors.student,actors.alumni],visibility:'Published'});
  await record('projects/p03-project/messages','p03-discussion',{content:'TEST only',authorId:actors.student});
  await record('conversations','p03-chat',{status:'Accepted',participants:[actors.student,actors.alumni]});
  await record('conversations/p03-chat/messages','p03-message',{content:'TEST only',senderId:actors.student});
}
const tests = [];
async function check(label, fn) {
  try { await fn(); tests.push(true); console.log('PASSED',label); }
  catch (error) {
    tests.push(false);
    // Responses, SQL details, tokens, OTP values and passwords never enter CI logs.
    console.error('FAILED',label, error.name, /^[0-9A-Z]{5}$/.test(error.code)?error.code:'', /^Service HTTP \d+$/.test(error.message)?error.message:'');
  }
}
async function baseline() {
  const [result] = await sql`select
    (select relrowsecurity from pg_class where oid='public.campus_records'::regclass) as rls,
    exists(select from pg_extension where extname='pg_cron') as cron,
    exists(select from cron.job where jobname='campconnect-announcements' and active) as scheduled,
    (select count(*)::int from pg_policies where policyname in ('campus_read','campus_receive',
    'campus_photo_insert','campus_photo_read','campus_photo_delete')) as policies,
    (select count(*)::int from pg_trigger where tgname in ('campus_record_changed','campus_announcement_published')) as triggers,
    (select public from storage.buckets where id='community-post-photos') as public`;
  assert.deepEqual({...result},{rls:true,cron:true,scheduled:true,policies:5,triggers:2,public:false});
}
const post=digest('p03-post');
const png=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jSZkAAAAASUVORK5CYII=','base64');
const pathFor = () => 'p03-private/'+post+'/'+actors.student+'/'+digest(png)+'.png';
const bucket='/storage/v1/object/community-post-photos/';
async function privateFile(student) {
  const path=pathFor();
  const [existing]=await sql`select id from storage.objects where bucket_id='community-post-photos' and name=${path}`;
  if (!existing) assert.ok((await request(bucket+path,{method:'POST',token:student,body:png,binary:true})).ok);
  await record('communities/p03-private/posts',post,{authorId:actors.student,communityId:'p03-private',
    status:'Published',content:'TEST Phase 03',photoPaths:[path]});
  const r=await request(bucket+path,{token:student});
  assert.ok(r.ok);assert.equal(digest(Buffer.from(await r.arrayBuffer())),digest(png));
  assert.equal((await request(bucket+path)).ok,false);
}
async function authFlow(){
  const address=email('otp'), seen=new Set();
  const [prior]=await sql`select email_confirmed_at from auth.users where email=${address}`;
  if (!prior?.email_confirmed_at) {
    const since=Date.now();
    const init=prior?['/auth/v1/resend',{type:'signup',email:address}]:['/auth/v1/signup',{email:address,password:pass}];
    assert.ok((await request(init[0],{method:'POST',body:init[1]})).ok);
    const code=await otpFor(cfg,address,since,seen);
    const wrong=code==='000000'?'000001':'000000';
    assert.equal((await request('/auth/v1/verify',{method:'POST',body:{email:address,type:'signup',token:wrong}})).ok,false);
    assert.ok((await request('/auth/v1/verify',{method:'POST',body:{email:address,type:'signup',token:code}})).ok);
  }
  let currentPassword=pass;
  try {currentPassword=await readFile('otp-current-password','utf8');}
  catch(e){if(e.code!=='ENOENT')throw e;}
  const session=await login('otp',currentPassword);
  const restored=await jsonOk(await request('/auth/v1/token?grant_type=refresh_token',{method:'POST',body:{refresh_token:session.refresh_token}}));
  assert.ok((await request('/auth/v1/user',{token:restored.access_token})).ok);
  assert.ok((await request('/auth/v1/logout',{method:'POST',token:restored.access_token})).ok);
  const since=Date.now();
  assert.ok((await request('/auth/v1/recover',{method:'POST',body:{email:address}})).ok);
  const code=await otpFor(cfg,address,since,seen);
  const recovery=await jsonOk(await request('/auth/v1/verify',{method:'POST',body:{email:address,type:'recovery',token:code}}));
  const replacement=randomBytes(32).toString('base64url');
  assert.ok((await request('/auth/v1/user',{method:'PUT',token:recovery.access_token,body:{password:replacement}})).ok);
  await writeFile('otp-current-password',replacement,{mode:0o600});
  assert.ok((await login('otp',replacement)).access_token);
}
async function main(){
  await check('migration, policy, trigger and private bucket catalog',baseline);
  await check('synthetic actor matrix and idempotent replay',async()=>{
    await fixtures();const first=JSON.stringify(actors);await fixtures();assert.equal(JSON.stringify(actors),first);
    const [count]=await sql`select count(*)::int as n from auth.users where email in ${sql(matrix.map(([n])=>email(n)))}`;
    assert.equal(count.n,matrix.length);
  });
  const session={};
  for (const name of ['student','alumni','outsider','moved','pending','admin']) {
    await check('local Auth password login '+name,async()=>{session[name]=(await login(name)).access_token;});
  }
  if(!process.argv.includes('--acceptance')) {
  await check('Mailpit signup, numeric OTP, invalid OTP, recovery, server refresh and logout',authFlow);
  await check('REST actor isolation for conversations, projects and applicant',async()=>{
    // FR-055 and BR-013 moved project discussion reads behind the current-
    // membership command. Keep direct read denial and participant positives.
    const edge=(who,action,data)=>request('/functions/v1/campus',{method:'POST',token:session[who],body:{action,data}});
    const id=randomUUID();
    await jsonOk(await edge('student','saveProject',{id,title:'Workspace access control',categoryId:'08000000-0000-4000-8000-000000000051',
      description:'Check an isolated student discussion.',outcome:'A verified team discussion.',difficulty:'Beginner',skills:'Writing',roles:'Reviewer',capacity:2}));
    const application=await jsonOk(await edge('alumni','applyToProject',{id,preferredRole:'Reviewer',skills:'Writing',experience:'Campus review',reason:'Review the discussion.'}));
    await jsonOk(await edge('student','reviewProjectApplication',{id:application.id,revision:1,decision:'accept'}));
    const message=await jsonOk(await edge('student','sendProjectMessage',{id,operationId:randomUUID(),content:'Private test discussion'}));
    // FR-060/117 private messages use visible participant-specific pages.
    const chat=await jsonOk(await edge('student','openConversation',{peerId:actors.alumni,intro:'Discuss the campus map.'}));
    const current=await jsonOk(await edge('alumni','directHistory',{id:chat.id}));
    if(!current.conversation.granted)await jsonOk(await edge('alumni','respondMessageRequest',{id:chat.id,requestId:current.conversation.requestId,decision:'accept'}));
    const sent=await jsonOk(await edge('student','sendMessage',{id:chat.id,operationId:randomUUID(),content:'Synthetic private discussion'}));
    for(const [who,length] of [['student',1],['alumni',1],['outsider',0],['pending',0],['admin',0]]){
      assert.ok(session[who]);
      assert.equal((await rows(session[who],'conversations/p03-chat/messages','p03-message')).length,0);
      const dm=await edge(who,'directHistory',{id:chat.id});
      if(length)assert.ok((await jsonOk(dm)).rows.some(m=>m.id===sent.id));
      else {assert.equal(dm.status,403);await dm.body?.cancel();}
      assert.equal((await rows(session[who],'projects/p03-project/messages','p03-discussion')).length,0);
      const response=await edge(who,'projectWorkspace',{id});
      if(length) assert.ok((await jsonOk(response)).rows.some(row=>row.id===message.id));
      else {assert.equal(response.status,403);await response.body?.cancel();}
    }
    assert.ok([401,403].includes((await request('/rest/v1/campus_records?select=id&limit=1')).status));
  });
  await check('Edge bearer validation and authenticated dispatch',async()=>{
    const path='/functions/v1/campus',body={action:'getHomeOverview',data:{}};
    assert.equal((await request(path,{method:'POST',body})).status,401);
    assert.ok((await request(path,{method:'POST',body,token:session.student})).ok);
  });
  await check('Edge serializable publish replay',async()=>{
    const operationId='phase03-replay';
    const command={action:'publishPost',data:{operationId,communityId:'p03-private',title:'TEST replay',content:'TEST only'}};
    const send=()=>request('/functions/v1/campus',{method:'POST',token:session.student,body:command});
    const replies=await Promise.all([send(),send()]);assert.ok(replies.every(r=>r.ok));
    const [total]=await sql`select count(*)::int as n from campus_records where collection='communities/p03-private/posts'
      and id=${digest(actors.student+':'+operationId)}`;assert.equal(total.n,1);
  });
  await check('private Storage upload, member download, checksum and anonymous denial',()=>privateFile(session.student));
  await check('Realtime private topic membership',async()=>{
    assert.equal(await socketJoin(cfg,session.student,'campus-user-'+actors.student),'ok');
    assert.equal(await socketJoin(cfg,session.outsider,'campus-user-'+actors.student),'error');
  });
  }
  if(process.argv.includes('--acceptance')){
    await check('R1 positive control: owner can read the private post and file',()=>privateFile(session.student));
    for (const who of ['alumni','outsider','moved']) {
      await check('R1 row denial for '+who,async()=>{
        assert.ok(session[who]);
        assert.equal((await rows(session[who],'communities/p03-private/posts',post)).length,0);
      });
      await check('R1 file denial for '+who,async()=>{
        assert.ok(session[who]);
        assert.equal((await request(bucket+pathFor(),{token:session[who]})).ok,false);
      });
    }
  }
}
async function expiry(){
  const name=email('expiry'),since=Date.now();
  const [prior]=await sql`select id from auth.users where email=${name}`;
  const path=prior?'/auth/v1/resend':'/auth/v1/signup';
  assert.ok((await request(path,{method:'POST',body:prior?{email:name,type:'signup'}:{email:name,password:pass}})).ok);
  const code=await otpFor(cfg,name,since,new Set());
  // The checked-in local Auth configuration expires numeric codes after 300 seconds.
  await new Promise(done=>setTimeout(done,303000));
  const result=await request('/auth/v1/verify',{method:'POST',body:{email:name,type:'signup',token:code}});
  const error=await result.json();
  assert.ok([400,403].includes(result.status));assert.equal(error.error_code||error.code,'otp_expired');
}
try{if(process.argv.includes('--shared-fixtures'))await check('guarded synthetic account and catalog inventory',fixtures);else if(process.argv.includes('--expiry'))await check('expired numeric OTP after configured window',expiry);else await main();} catch(error){ console.error('FAILED integration setup',error.name);process.exitCode=1; }
finally{await sql.end();}
if(tests.includes(false))process.exitCode=1;
