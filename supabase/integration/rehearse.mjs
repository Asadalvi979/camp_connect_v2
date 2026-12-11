import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget} from './local-target.mjs';

const cfg=await localTarget(), sql=postgres(cfg.DB_URL,{max:1,prepare:false,onnotice(){}});
const ids=Array.from({length:7},(_,i)=>'f0000000-0000-4000-8000-00000000000'+i);
const roles=['Junior Student','Senior Student','Unexpected','Junior Student','Senior Student','Alumni','Alumni'];
const addresses=ids.map((_,i)=>'test-rehearse-'+i+(i<5?'@student.riphahsahiwal.edu.pk':'@example.test'));
const claims=['LEGACY-01','LEGACY-02','UNKNOWN-03','Ambiguous-04','ambiguous-04','ALUMNI-05','ALUMNI-06'];
const reviewer='f0000000-0000-4000-8000-000000000099';
const migration=await readFile(new URL('../migrations/202612110001_identity.sql',import.meta.url),'utf8');
const relationships=[
 ['conversations','historic',{participants:ids.slice(0,2),status:'Accepted',blockedBy:{[ids[0]]:true},readTotals:{[ids[1]]:3}}],
 ['conversations/historic/messages','message',{authorId:ids[1],content:'Synthetic history'}],
 ['projects','team',{members:ids.slice(0,2),visibility:'Published'}],
 ['accounts/'+ids[0]+'/memberships','group',{communityId:'group'}],
 ['mentorshipRequests','pair',{requesterId:ids[0],mentorId:ids[1],status:'Accepted',conversationAuthorized:true}],
 ['reports','case',{snapshot:'Synthetic report evidence'}],['auditLog','audit',{action:'legacy synthetic review'}],
 ['auditLog','alumni-approval',{target:ids[6],actor:reviewer,action:'approve',timestamp:1000}],
 ['announcements','historic',{audience:['Junior Student'],status:'Published'}]];
async function verify(tx){
  const mapped=await tx`select uid,role,legacy_cohort from campus_private.accounts order by uid`;
  assert.deepEqual([...mapped].map(r=>[r.uid,r.role,r.legacy_cohort]),[...ids.slice(0,2).map((u,i)=>[u,'Student',roles[i]]),[ids[6],'Alumni',null]]);
  const held=await tx`select id from campus_private.identity_lineage where collection='accounts' and disposition like 'hold:%' order by id`;
  assert.deepEqual(held.map(r=>r.id),ids.slice(2,6));
  assert.deepEqual((await tx`select uid,cms from campus_private.cms_claims order by uid`).map(r=>[r.uid,r.cms]),[...ids.slice(0,2).map((u,i)=>[u,claims[i]]),[ids[6],claims[6]]]);
  for(const [group,id,body] of relationships){
    const [row]=await tx`select data from public.campus_records where collection=${group} and id=${id}`;
    assert.deepEqual(row.data,body);
  }
  for(const [i,u] of ids.entries()){
    const [row]=await tx`select campus_private.in_audience(${u},'["Junior Student"]'::jsonb) ok`;
    assert.equal(row.ok,i===0);
  }
}
try{
 if(process.argv[2]==='baseline'){
  await sql.begin(async tx=>{
   assert.equal((await tx`select to_regclass('campus_private.accounts') present`)[0].present,null);
   assert.equal((await tx`select count(*)::int n from public.campus_records`)[0].n,0);
   await tx`insert into auth.users(id,email,email_confirmed_at,raw_app_meta_data) values(${reviewer},'test-legacy-op@example.test',now(),'{"admin":true}')`;
   for(const [i,uid] of ids.entries()){
    await tx`insert into auth.users(id,email,email_confirmed_at) values(${uid},${addresses[i]},now())`;
    const account={category:roles[i],status:'Active',cmsId:claims[i],email:addresses[i],semester:i+1,name:'TEST legacy'};
    await tx`insert into public.campus_records values('accounts',${uid},${tx.json(account)}),('cmsReservations',${claims[i]},${tx.json({uid})})`;
   }
   for(const [group,id,body] of relationships)await tx`insert into public.campus_records values(${group},${id},${tx.json(body)})`;
  });
  const rollback=new Error('planned transaction rollback');
  try{await sql.begin(async tx=>{await tx.unsafe(migration);await verify(tx);throw rollback;});}catch(e){if(e!==rollback)throw e;}
  assert.equal((await sql`select to_regclass('campus_private.accounts') present`)[0].present,null);
  assert.equal((await sql`select data->>'category' role from public.campus_records where collection='accounts' and id=${ids[0]}`)[0].role,'Junior Student');
  console.log('PASSED synthetic historical baseline, migration checks and pre-cutover rollback');
 }else{
  await sql.begin(async tx=>{
   await verify(tx);
   await tx`update public.campus_records set data=data||'{"bio":"acknowledged edit"}' where collection='accounts' and id=${ids[0]}`;
  });
  await sql.begin(async tx=>{
   await tx`select campus_private.import_identities()`;await verify(tx);
   assert.equal((await tx`select data->>'bio' bio from public.campus_records where collection='accounts' and id=${ids[0]}`)[0].bio,'acknowledged edit');
   assert.equal((await tx`select count(*)::int n from campus_private.identity_events`)[0].n,3);
  });
  console.log('PASSED committed cutover, three UUID mappings, four holds, restricted audience, nine relationship and audit records and acknowledged write retained across reconciliation');
 }
}catch(error){console.error('FAILED rehearsal',process.argv[2],error.name,error.code||'',error.routine||'',error.stack?.match(/rehearse\.mjs:\d+/)?.[0]||'');process.exitCode=1;}finally{await sql.end();}
