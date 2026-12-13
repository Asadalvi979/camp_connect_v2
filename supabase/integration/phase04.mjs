import {fixtureNumbers,cmsParts,studentSelection,seedSyntheticCatalog} from './synthetic-catalog.mjs';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import postgres from 'postgres';
import {fixturePassword,localTarget} from './local-target.mjs';
import {otpFor,socketJoin} from './transport.mjs';

const cfg=await localTarget(), password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:4,prepare:false,onnotice(){}});
await seedSyntheticCatalog((q,args)=>sql.unsafe(q,args));
const tag=randomUUID().slice(0,8);
const numbers=await fixtureNumbers(sql,4000);
const form=(category='Student')=>({category,name:'Synthetic identity',...cmsParts(numbers.shift()),
  ...(category==='Student'?studentSelection():{...studentSelection(),semesterId:null,historicalAcademic:true,department:'Synthetic department',degree:'Synthetic degree',graduationYear:'2025'}),acceptPolicies:true});
const api=(path,body,token,method,operator=false)=>fetch(new URL(path,cfg.API_URL),{
  method:method || (body?'POST':'GET'),redirect:'error',signal:AbortSignal.timeout(120000),
  headers:{apikey:operator?cfg.SERVICE_ROLE_KEY:cfg.PUBLISHABLE_KEY,...(token?{authorization:'Bearer '+token}:{}),
    ...(body?{'content-type':'application/json'}:{})},body:body&&JSON.stringify(body)});
async function ok(response){assert.ok(response.ok,'service returned HTTP '+response.status);return response.json();}
const email=(label,student=false)=>'test-'+tag+'-'+label+'@'+(student?'student.riphahsahiwal.edu.pk':'example.test');
async function login(address){
  return ok(await api('/auth/v1/token?grant_type=password',{email:address,password}));
}
async function actor(label,address=email(label)){
  await ok(await api('/auth/v1/admin/users',{email:address,password,email_confirm:true},cfg.SERVICE_ROLE_KEY,'POST',true));
  return login(address);
}
const edge=(session,action,data)=>api('/functions/v1/campus',{action,data},session.access_token);
const account=async id=>(await sql`select * from campus_private.accounts where uid=${id}`)[0];
const data=async(session,group,id)=>ok(await api('/rest/v1/campus_records?'+new URLSearchParams({
  collection:'eq.'+group,...(id?{id:'eq.'+id}:{}),select:'id,data'}),null,session.access_token));
async function denied(response,codes=[400,403,409]){assert.ok(codes.includes(response.status),'unexpected HTTP '+response.status);}
let stage='startup';
function passed(){console.log('PASSED',stage);}
try {
  stage='real Auth registration, held CMS claim, synthetic consent and confirmed mailbox';
  const studentForm=form(),address=email('otp',true),since=Date.now();
  const weak=await api('/auth/v1/signup',{email:email('weak',true),password:'Short7!'});
  await denied(weak,[400,422]);
  const signup=await ok(await api('/auth/v1/signup',{email:address,password,data:{registration:studentForm}}));
  const uid=signup.id || signup.user.id;
  assert.equal((await account(uid)).status,'Pending Email Verification');
  const [{n}]=await sql`select count(*)::int n from campus_private.consents where uid=${uid} and terms='dev-terms-1' and guidelines='dev-guidelines-1'`;
  assert.equal(n,1);
  const resend=await api('/auth/v1/resend',{type:'signup',email:address});
  assert.equal(resend.status,429);
  console.log('PASSED immediate resend cooldown and short-password denial');
  const token=await otpFor(cfg,address,since,new Set());
  const student=await ok(await api('/auth/v1/verify',{type:'signup',email:address,token}));
  assert.equal((await account(uid)).status,'Active');
  assert.equal((await ok(await edge(student,'registerAccount',studentForm))).status,'Active');
  passed();
  stage='public role, domain, consent, field and operator boundaries';
  const blank=await actor('blank',email('blank',true));
  for(const bad of [{category:'Admin'},{category:'Other'},{status:'Active'},{acceptPolicies:false},{reviewerId:uid}]){
    await denied(await edge(blank,'registerAccount',{...form(),...bad}));
  }
  const foreign=await actor('foreign','test-'+tag+'@student.riphahsahiwal.edu.pk.example.test');
  await denied(await edge(foreign,'registerAccount',form()));
  for(const address of ['a@@student.riphahsahiwal.edu.pk','a..b@student.riphahsahiwal.edu.pk','a@xstudent.riphahsahiwal.edu.pk']){
    assert.equal((await sql`select campus_private.student_address(${address}) ok`)[0].ok,false);
  }
  await denied(await api('/rest/v1/campus_records?collection=eq.accounts&id=eq.'+uid,{data:{status:'Active'}},student.access_token,'PATCH'),[401,403]);
  assert.equal((await sql`select has_function_privilege('authenticated',
   'campus_private.operator_admin(uuid,text,bigint,text)','execute') allowed`)[0].allowed,false);
  passed();
  stage='concurrent normalized CMS reservation and idempotent owner retry';
  const contenders=await Promise.all(['claim1','claim2'].map(n=>actor(n,email(n,true))));
  const common=form();const attempts=await Promise.all(contenders.map((c,i)=>edge(c,'registerAccount',{...common,cmsId:i?common.cmsId.toLowerCase():common.cmsId})));
  assert.deepEqual(attempts.map(r=>r.status).sort(),[200,409]);
  const owner=contenders[attempts.findIndex(r=>r.ok)];
  await ok(await edge(owner,'registerAccount',common));
  assert.equal((await sql`select count(*)::int n from campus_private.cms_claims where cms=${common.cmsId} and released_at is null`)[0].n,1);
  passed();
  stage='assigned alumni review, pending isolation, restricted fields, versioned resubmission and approval';
  const admin=await actor('admin'),other=await actor('other'),alumni=await actor('applicant'),id=alumni.user.id;
  for(const a of [admin,other])await sql`select campus_private.operator_admin(${a.user.id},'Active',0,'Synthetic integration operator')`;
  const application=form('Alumni');
  await ok(await edge(alumni,'registerAccount',application));
  assert.equal((await data(alumni,'accounts',id))[0].data.status,'Pending Admin Review');
  for(const group of ['profiles','communities','resources','projects','conversations', 'accounts/'+uid+'/notifications']){
    assert.equal((await data(alumni,group)).length,0);
  }
  assert.equal((await data(alumni,'accounts',uid)).length,0);
  assert.equal((await data(student,'accounts',id)).length,0);
  assert.equal((await data(other,'accounts',id)).length,0);
  await denied(await edge(alumni,'reviewAlumni',{uid:id,decision:'approve',version:1,reason:'self'}));
  await ok(await edge(admin,'assignReview',{uid:id,version:1}));
  assert.equal((await data(admin,'accounts',id)).length,1);
  assert.equal((await data(other,'accounts',id)).length,0);
  await denied(await edge(other,'reviewAlumni',{uid:id,decision:'approve',version:2,reason:'unassigned'}));
  await ok(await edge(admin,'reviewAlumni',{uid:id,decision:'information',version:2,fields:['degree'],reason:'Correct the degree title'}));
  for(const extra of [{reviewerId:uid},{graduationYear:'2026'},{status:'Active'}]){
    await denied(await edge(alumni,'resubmitAlumni',{version:3,degree:'Updated',...extra}));
  }
  await ok(await edge(alumni,'resubmitAlumni',{version:3,degree:'Updated'}));
  await denied(await edge(admin,'reviewAlumni',{uid:id,decision:'approve',version:2,reason:'stale'}));
  await ok(await edge(admin,'reviewAlumni',{uid:id,decision:'approve',version:4,reason:'Synthetic review record'}));
  assert.equal((await account(id)).status,'Active');
  passed();
  stage='audited reservation release and preserved ownership history';
  const rejected=await actor('rejected'),rid=rejected.user.id,held=form('Alumni');
  await ok(await edge(rejected,'registerAccount',held));
  await ok(await edge(admin,'assignReview',{uid:rid,version:1}));
  await ok(await edge(admin,'reviewAlumni',{uid:rid,version:2,decision:'reject',reason:'Synthetic negative decision'}));
  await denied(await edge(rejected,'releaseCms',{uid:rid,version:3,reason:'self'}));
  await denied(await edge(blank,'registerAccount',{...form(),...cmsParts(held.registrationNumber)}));
  await ok(await edge(admin,'releaseCms',{uid:rid,version:3,reason:'Reviewed test dispute'}));
  await ok(await edge(blank,'registerAccount',{...form(),...cmsParts(held.registrationNumber)}));
  const claims=await sql`select uid,released_by from campus_private.cms_claims where cms=${held.cmsId} order by id`;
  assert.equal(claims.length,2);assert.equal(claims[0].released_by,admin.user.id);assert.equal(claims[1].uid,blank.user.id);
  passed();
  stage='preexisting member token loses Edge, REST, Storage and new Realtime access';
  // Reuse the Phase 03 known-readable private object and its RLS positive control.
  const active=await login('p03-student@student.riphahsahiwal.edu.pk'),sid=active.user.id;
  const posts=await data(active,'communities/p03-private/posts');
  const post=posts.find(row=>row.data.photoPaths?.length);assert.ok(post,'Photo fixture required');
  const photo='/storage/v1/object/community-post-photos/'+post.data.photoPaths[0];
  assert.ok((await api(photo,null,active.access_token)).ok);
  assert.equal(await socketJoin(cfg,active.access_token,'campus-members'),'ok');
  const rev=Number((await account(sid)).version);
  await ok(await edge(admin,'setMemberStatus',{uid:sid,version:rev,status:'Suspended',reason:'Synthetic revocation'}));
  try {
    assert.equal((await data(active,'communities/p03-private/posts')).length,0);
    await denied(await edge(active,'saveProfile',{}),[403]);await denied(await edge(active,'getHomeOverview',{}),[403]);
    assert.equal((await api(photo,null,active.access_token)).ok,false);
    assert.notEqual(await socketJoin(cfg,active.access_token,'campus-members'),'ok');
  } finally {
    await ok(await edge(admin,'setMemberStatus',{uid:sid,version:rev+1,status:'Active',reason:'Restore synthetic fixture'}));
  }
  assert.equal((await data(active,'communities/p03-private/posts')).length,0);
  await denied(await edge(active,'getHomeOverview',{}),[401]);
  const refreshed=await ok(await api('/auth/v1/token?grant_type=refresh_token',{refresh_token:active.refresh_token}));
  await denied(await edge(refreshed,'getHomeOverview',{}),[401]);
  const reentered=await login('p03-student@student.riphahsahiwal.edu.pk');
  assert.ok((await data(reentered,'communities/p03-private/posts')).length>0);
  await ok(await edge(admin,'setMemberStatus',{uid:id,version:5,status:'Deactivated',reason:'Synthetic deactivation'}));
  await denied(await edge(alumni,'getHomeOverview',{}),[403]);
  passed();
  stage='suspended claim requires a documented fraud review and self-edits cannot confer Alumni privileges';
  const claimant=owner.user.id;
  await denied(await edge(owner,'saveProfile',{name:'Synthetic claimant',department:'Test',bio:'',skills:'',company:'',jobTitle:'',
    category:'Alumni',role:'Alumni'}),[400]);
  assert.equal((await account(claimant)).role,'Student');
  await ok(await edge(admin,'setMemberStatus',{uid:claimant,version:1,status:'Suspended',reason:'Synthetic restriction'}));
  await denied(await edge(admin,'releaseCms',{uid:claimant,version:2,reason:'Unsubstantiated'}),[400]);
  await ok(await edge(admin,'releaseCms',{uid:claimant,version:2,reason:'Reviewed synthetic decision',fraudReference:'TEST-DISPUTE'}));
  const [released]=await sql`select reason,released_by from campus_private.cms_claims where uid=${claimant}`;
  assert.equal(released.released_by,admin.user.id);
  assert.ok(released.reason.includes('TEST-DISPUTE'));
  passed();
  stage='operator suspension defeats previous Admin session and private discussions stay participant-only';
  assert.equal((await data(admin,'conversations/p03-chat/messages')).length,0);
  assert.equal((await data(admin,'projects/p03-project/messages')).length,0);
  await sql`select campus_private.operator_admin(${admin.user.id},'Suspended',1,'Synthetic operator revocation')`;
  await denied(await edge(admin,'assignReview',{uid:rid,version:4}),[403]);
  assert.equal((await data(admin,'identityQueue')).length,0);
  passed();
} catch(error) {
  console.error('FAILED',stage,error.name,/^service returned HTTP|^unexpected HTTP/.test(error.message)?error.message:'',error.code||'',error.stack?.match(/phase04\.mjs:\d+/)?.[0]||'');
  process.exitCode=1;
} finally {await sql.end();}
