import assert from 'node:assert/strict';
import postgres from 'postgres';
import {randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import {fixturePassword,localTarget} from './local-target.mjs';
import {catalogIds,studentSelection} from './synthetic-catalog.mjs';

const cfg=await localTarget(),password=await fixturePassword();
async function post(path,body,session){
  const response=await fetch(new URL(path,cfg.API_URL),{method:'POST',redirect:'error',signal:AbortSignal.timeout(90000),
    headers:{apikey:cfg.PUBLISHABLE_KEY,'Content-Type':'application/json',...(session?{Authorization:'Bearer '+session.access_token}:{})},body:JSON.stringify(body)});
  return {status:response.status,value:await response.json().catch(()=>null)};
}
async function success(p){const r=await p;assert.ok(r.status<300,'unexpected HTTP '+r.status+' '+(r.value?.code??''));return r.value;}
async function forbidden(p,expected){const r=await p;assert.ok(expected.includes(r.status),'unexpected HTTP '+r.status);return r;}
const login=email=>success(post('/auth/v1/token?grant_type=password',{email,password}));
const rpc=(name,body,session)=>post('/rest/v1/rpc/'+name,body,session);
const edge=(action,data,session)=>post('/functions/v1/campus',{action,data},session);
const admin=await login('p03-admin@campconnect.invalid'),alumni=await login('p03-alumni@campconnect.invalid'),
  mail='p03-outsider@student.riphahsahiwal.edu.pk', student=await login(mail), pending=await login('p03-pending@campconnect.invalid');
const tag=randomUUID().slice(0,8);
const write=(session,command,item)=>rpc('campus_catalog_write',{command,item,reason:'Synthetic local review '+tag},session);
const read=(kind,who,params={})=>rpc('campus_catalog',{kind_name:kind,...params},who);
const department={kind:'department',name:'Test · Archive '+tag};
const run=async(name,fn)=>{await fn();console.log('PASSED',name);};
await run('Scoped public and pending registration reads; current member domains',async()=>{
  for(const who of [null,pending]){
    const r=await success(read('department',who));assert.ok(r.items.length);assert.ok(!('revision' in r.items[0]));
    await forbidden(read('category',who),[401,403]);await forbidden(read('department',who,{management:true}),[401,403]);
  }
  const r=await success(read('category',student,{category_type:'project'}));assert.ok(r.items.length);assert.ok(r.items.every(i=>i.domain==='project'));
});
let created;
await run('Active Admin mutation, concurrent scoped uniqueness and role rejection',async()=>{
  for(const who of [null,student,alumni,pending])await forbidden(write(who,'create',department),[401,403]);
  for(const who of [student,admin])await forbidden(post('/rest/v1/catalog_items',department,who),[404,403]);
  const pair=await Promise.all([write(admin,'create',department),write(admin,'create',department)]);
  assert.deepEqual(pair.map(r=>r.status).sort(),[200,409]);created=pair.find(r=>r.status===200).value;
});
await run('Proposal review, effective availability, stale revision and historical read',async()=>{
  const ref={id:created.id,revision:created.revision};
  const a=await success(write(admin,'activate',ref));
  await forbidden(write(admin,'edit',{...ref,name:'Synthetic stale edit'}),[400,409,500]);
  const b=await success(write(admin,'deactivate',{id:a.id,revision:a.revision}));
  assert.ok(!(await success(read('department',null))).items.some(i=>i.id===a.id));
  assert.ok((await success(read('department',admin,{management:true,state_filter:'inactive'}))).items.some(i=>i.id===a.id));
  await success(write(admin,'activate',{id:b.id,revision:b.revision}));
});
await run('Member request, Admin decision, epoch fencing and reauthentication',async()=>{
  const profile=await success(edge('personalProfile',{},student));
  await forbidden(edge('saveProfile',{revision:profile.revision,department:'Test · Computing'},student),[400]);
  const request=(selection)=>rpc('campus_academic_request',{selection,expected:profile.statusVersion,explanation:'Synthetic registrar fixture'},student);
  await forbidden(request({...studentSelection(10),departmentId:catalogIds.otherDepartment}),[400]);
  const request_id=await success(request(studentSelection(10)));
  assert.ok((await success(rpc('campus_academic_reviews',{},admin))).some(r=>r.id===request_id));
  await forbidden(rpc('campus_academic_reviews',{},student),[403]);
  const decide=who=>rpc('campus_academic_decide',{request_id,approve:true,reason:'Local synthetic enrollment review'},who);
  await forbidden(decide(student),[403]);await success(decide(admin));
  await forbidden(read('course',student),[403]);const fresh=await login(mail);
  const p=await success(edge('personalProfile',{},fresh));assert.equal(p.semester,10);assert.ok(p.identityEpoch>profile.identityEpoch);
  assert.deepEqual(p.academicSelection.map(a=>a.kind).sort(),['department','program','semester']);
  const programs=await success(read('program',admin,{management:true}));
  const program=programs.items.find(i=>i.id===catalogIds.program);
  const retired=await success(write(admin,'deactivate',{id:program.id,revision:program.revision}));
  try {
    const historic=await success(edge('personalProfile',{},fresh));
    assert.equal(historic.degree,p.degree);
    assert.ok(historic.academicSelection.some(i=>i.kind==='semester'&&!i.available));
    assert.ok(!(await success(read('semester',null,{parent:program.id}))).items.length);
  } finally {
    await success(write(admin,'activate',{id:retired.id,revision:retired.revision}));
  }
  await success(edge('saveProfile',{revision:p.revision,name:'Mina Iqbal · Test',bio:'I study how students find and share academic resources.',
    skills:'Dart, Database design, Interface design',interests:'Campus societies, Technology',links:'https://example.test/portfolio',showLinks:true},fresh));
});
await run('A queued selection revalidates after concurrent retirement commits',async()=>{
  const sql=postgres(cfg.DB_URL,{max:3,prepare:false,onnotice(){}});
  const key=studentSelection(4);
  let queued;
  try {
    await sql.begin(async writer=>{
      await writer`select pg_advisory_xact_lock(30808001)`;
      await writer`update campus_private.catalog_items set active=false where id=${key.semesterId}`;
      queued=sql.begin(async reader=>{
        await reader`set local application_name='phase08_selection_check'`;
        await reader`select campus_private.academic_labels(${key.departmentId},${key.programId},${key.semesterId},true)`;
      }).then(()=>null,e=>e.code);
      for(let i=0;i<100;i++){
        const [r]=await sql`select exists(select from pg_stat_activity where application_name='phase08_selection_check' and wait_event='advisory') waiting`;
        if(r.waiting)return;
        await new Promise(resolve=>setTimeout(resolve,25));
      }
      throw Error('Synthetic reader did not reach the catalog lock');
    });
    assert.equal(await queued,'22023');
  }finally{
    await sql`update campus_private.catalog_items set active=true where id=${key.semesterId} and provenance='synthetic'`;
    await sql.end();
  }
});
await writeFile('phase08-render.json',JSON.stringify({student:mail}),{mode:0o600});
