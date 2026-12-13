// Real provider, confirmed sessions and database assertions on the guarded loopback target.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget,fixturePassword} from './local-target.mjs';
import {otpFor} from './transport.mjs';
import {cmsParts,studentSelection,fixtureNumbers,catalogIds} from './synthetic-catalog.mjs';

const cfg=await localTarget(),password=await fixturePassword(),sql=postgres(cfg.DB_URL,{max:3,prepare:false,onnotice(){}});
const tag=randomUUID().slice(0,8);
const address=(suffix,alum=false)=>'cms-'+tag+'-'+suffix+'@'+(alum?'example.test':'student.riphahsahiwal.edu.pk');
async function post(path,body,token){
  const res=await fetch(new URL(path,cfg.API_URL),{method:'POST',redirect:'error',signal:AbortSignal.timeout(90000),
    headers:{apikey:cfg.PUBLISHABLE_KEY,'content-type':'application/json',...(token?{authorization:'Bearer '+token}:{})},body:JSON.stringify(body)});
  return {status:res.status,body:await res.json().catch(()=>null)};
}
async function ok(p){const r=await p;assert.ok(r.status<300,'HTTP '+r.status);return r.body;}
const signup=(email,registration)=>post('/auth/v1/signup',{email,password,data:{registration}});
const edge=(session,action,data={})=>post('/functions/v1/campus',{action,data},session.access_token);
const login=email=>ok(post('/auth/v1/token?grant_type=password',{email,password}));
const verify=async(email,since)=>ok(post('/auth/v1/verify',{email,type:'signup',token:await otpFor(cfg,email,since,new Set())}));
try{
  const nums=await fixtureNumbers(sql,1000);
  const fields={category:'Student',name:'Synthetic CMS student',acceptPolicies:true,...studentSelection(),...cmsParts(nums.shift())};
  for(const [i,extra] of [{registrationNumber:'077'},{registrationNumber:1234},{cmsId:'F24-BSCS-0000'},
    {admissionSessionId:catalogIds.course},{programId:catalogIds.otherProgram}].entries()){
    const email=address('invalid'+i);assert.ok((await signup(email,{...fields,...extra})).status>=400);
    assert.equal((await sql`select count(*)::integer n from auth.users where email=${email}`)[0].n,0);
  }
  console.log('PASSED invalid signup metadata rolls back Auth identity and reservation');
  const since=Date.now(),pair=[address('one'),address('two')];
  const results=await Promise.all(pair.map((email,i)=>signup(email,{...fields,cmsId:i?fields.cmsId.toLowerCase():fields.cmsId})));
  assert.equal(results.filter(r=>r.status<300).length,1);
  const winner=pair[results.findIndex(r=>r.status<300)],holder=(await sql`select uid,cms from campus_private.cms_claims where cms=${fields.cmsId} and released_at is null`);
  assert.equal(holder.length,1);
  const active=await verify(winner,since);assert.equal(active.user.id,holder[0].uid);
  assert.equal((await ok(edge(active,'registerAccount',fields))).status,'Active');
  assert.ok((await edge(active,'saveProfile',{revision:0,cmsId:'F25-BSSE-0000'})).status>=400);
  console.log('PASSED concurrent case variants yield one Auth UUID, one claim, numeric OTP and idempotent retry');
  const alumnus=address('alumni',true);
  const alumni={...fields,category:'Alumni',semesterId:null,graduationYear:'2023',historicalAcademic:true,department:'Recorded computing',degree:'Recorded software program'};
  assert.ok((await signup(alumnus,alumni)).status>=400);
  const archive={...alumni,...cmsParts(fields.registrationNumber,'F20')},alumSince=Date.now();
  await ok(signup(alumnus,archive));const pending=await verify(alumnus,alumSince);
  assert.equal((await ok(edge(pending,'registerAccount',archive))).status,'Pending Admin Review');
  assert.ok((await edge(pending,'getHomeOverview')).status>=400);
  console.log('PASSED duplicate across roles denied; archived cohort with same number preserves Alumni review and isolation');
  const profile=await ok(edge(active,'personalProfile'));
  const rid=await ok(post('/rest/v1/rpc/campus_academic_request',{selection:studentSelection(10),expected:profile.statusVersion,explanation:'Synthetic term progression'},active.access_token));
  const admin=await login('p03-admin@campconnect.invalid');
  await ok(post('/rest/v1/rpc/campus_academic_decide',{request_id:rid,approve:true,reason:'Synthetic academic review'},admin.access_token));
  const after=await ok(edge(await login(winner),'personalProfile'));
  assert.equal(after.cmsId,fields.cmsId);assert.equal(after.semester,10);assert.ok(after.identityEpoch>profile.identityEpoch);
  const legacy=await ok(edge(await login('p03-student@student.riphahsahiwal.edu.pk'),'personalProfile'));
  assert.ok(legacy.cmsId);assert.ok(!/^[FS][0-9]{2}-[A-Z0-9]+-[0-9]{4}$/.test(legacy.cmsId));
  console.log('PASSED academic correction and semester progression retain the original claim; legacy account signs in');
  await writeFile('phase08a-render.json',JSON.stringify({number:fields.registrationNumber,winner}),{mode:0o600});
}finally{await sql.end();}
