import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import postgres from 'postgres';
import {createHash} from 'node:crypto';
import {localTarget} from './local-target.mjs';

const intakeSql=await readFile(new URL('../../Documentation/Phase08/Reconciliation.sql',import.meta.url),'utf8');

const cfg=await localTarget(), sql=postgres(cfg.DB_URL,{max:1,prepare:false,onnotice(){}});
const ids=Array.from({length:7},(_,i)=>'f0000000-0000-4000-8000-00000000000'+i);
const roles=['Junior Student','Senior Student','Unexpected','Junior Student','Senior Student','Alumni','Alumni'];
const addresses=ids.map((_,i)=>'test-rehearse-'+i+(i<5?'@student.riphahsahiwal.edu.pk':'@example.test'));
const claims=['F24-BSSE-0044','LEGACY-02','UNKNOWN-03','Ambiguous-04','ambiguous-04','ALUMNI-05','ALUMNI-06'];
const reviewer='f0000000-0000-4000-8000-000000000099';
const migration=await readFile(new URL('../migrations/202612110001_identity.sql',import.meta.url),'utf8');
const relationships=[
 ['conversations','historic',{participants:ids.slice(0,2),status:'Accepted',blockedBy:{[ids[0]]:true},readTotals:{[ids[1]]:3}}],
 ['conversations/historic/messages','message',{authorId:ids[1],content:'Synthetic history'}],
 ['projects','team',{members:ids.slice(0,2),visibility:'Published'}],
 ['accounts/'+ids[0]+'/memberships','group',{communityId:'group'}],
 ['mentorshipRequests','pair',{requesterId:ids[0],mentorId:ids[1],status:'Accepted',conversationAuthorized:true,topic:'Synthetic historic guidance'}],
 ['reports','case',{snapshot:'Synthetic report evidence'}],['auditLog','audit',{action:'legacy synthetic review'}],
 ['auditLog','alumni-approval',{target:ids[6],actor:reviewer,action:'approve',timestamp:1000}],
 ['announcements','historic',{audience:['Junior Student'],status:'Published'}]];
// Representative historical JSON stays intact while 010/011 build authority and indexes.
const digest=value=>createHash('sha256').update(value).digest('hex');
const group='historic-journal', op='2e9e24ca-27f9-4e1b-9713-6ee08972a216', post=digest(ids[0]+':'+op);
const base='communities/'+group+'/posts', photos=['second','first'].map(n=>[group,post,ids[0],digest(n)+'.png'].join('/'));
const payload={communityId:group,content:'Historical album',photoPaths:photos,title:''};
const phase09History=[
 ['communities',group,{name:'Historical journal',privacy:'General',audience:'Campus',status:'Active'}],
 ['communities','historic-private',{name:'Historical private',privacy:'Private',audience:'Campus',status:'Active'}],
 ['communities','historic-ambiguous',{name:'Original label',privacy:'Private',department:'Legacy label',status:'Active'}],
 ...[group,'historic-private','historic-ambiguous'].map(id=>['accounts/'+ids[0]+'/memberships',id,{communityId:id}]),
 [base,post,{authorId:ids[0],createdAt:345678,status:'Published',...payload}],
 [base+'/'+post+'/comments','c1',{authorId:ids[1],createdAt:345679,status:'Published',content:'Historical comment'}],
 [base+'/'+post+'/comments','c2',{authorId:ids[0],createdAt:345680,status:'Published',parentId:'c1',content:'Historical reply'}],
 [base+'/'+post+'/reactions',ids[1],{helpful:true}],
 ['reports','historic-post-report',{postId:post,communityId:group,reporterId:ids[1]}],
 ['draftReceipts',op,{owner:ids[0],epoch:0,kind:'post',entity:post,createdAt:345678,
   digest:digest(JSON.stringify(['post',Object.keys(payload).sort().map(k=>[k,payload[k]])]))}],
];
async function verifyCommunity(tx){
  for(const [collection,id,data] of phase09History){
    const [r]=await tx`select data from public.campus_records where collection=${collection} and id=${id}`;
    assert.deepEqual(r?.data,data);
  }
  assert.deepEqual((await tx`select object_name from campus_private.community_media where community_id=${group} and post_id=${post} order by position`).map(m=>m.object_name),photos);
  assert.equal((await tx`select parent_id from campus_private.community_comments where community_id=${group} and id='c2'`)[0].parent_id,'c1');
  assert.equal((await tx`select actor from campus_private.community_reactions where community_id=${group}`)[0].actor,ids[1]);
  const [rights]=await tx`select campus_private.community_access(${ids[0]},${group},true) admitted,
     campus_private.community_access(${ids[0]},'historic-private',true) unapproved,
     campus_private.community_access(${ids[0]},'historic-ambiguous',false) ambiguous`;
  assert.deepEqual({...rights},{admitted:true,unapproved:false,ambiguous:false});
  assert.equal((await tx`select state from campus_private.community_memberships where uid=${ids[0]} and community_id='historic-private'`)[0].state,'Requested');
}
const academicHistory=[
  ['legacy-paper',{authorId:ids[0],title:'Synthetic historic reading',status:'Published',url:'https://example.invalid/handout?token=synthetic'}],
  ['missing-paper',{authorId:ids[1],title:'Synthetic missing handout',status:'Published'}],
  ['owner-unresolved',{authorId:ids[2],title:'Synthetic unmatched author',status:'Published'}],
  ['external-paper',{authorId:ids[0],title:'Synthetic external handout',url:'https://example.invalid/handout',status:'Published'}],
  ['incomplete-paper',{authorId:ids[0],status:'Published'}]
];
async function verifyResources(tx){
  const classifications=['legacy bearer reference','missing or unverified file','unresolved ownership','external reference requiring review','invalid metadata'];
  for(const [i,[id,data]] of academicHistory.entries()){
    const [row]=await tx`select r.data,a.original,a.classification from public.campus_records r join campus_private.resource_reconciliation a on a.id=r.id where r.collection='resources' and r.id=${id}`;
    assert.deepEqual(row.original,data);assert.equal(row.classification,classifications[i]);
    assert.equal(row.data.url,undefined);assert.equal(row.data.fileAvailable,false);
  }
}
const historicMentorships=[
  ['accepted',0,'Accepted',true],['pending',1,'Pending',false],['rejected',0,'Rejected',false],
  ['cancelled',1,'Cancelled',false],['completed',1,'Completed',true],['ended',1,'Ended',true],
  ['unproven',1,'Completed',false],['missing',2,'Rejected',false],
].map(([id,student,status,grant])=>['history-'+id,{requesterId:ids[student],mentorId:ids[6],
  status,conversationAuthorized:grant,goal:'Historical guidance',createdAt:1000,updatedAt:2000}]);
async function verifyMentorship(tx){
  for(const [id,original] of historicMentorships){
    const [lineage]=await tx`select original,disposition from campus_private.mentorship_lineage where id=${id}`;
    assert.deepEqual(lineage.original,original);
    const [m]=await tx`select * from campus_private.mentorships where id=${id}`;
    if(['history-unproven','history-missing'].includes(id)){
      assert.match(lineage.disposition,/^hold:/);assert.equal(m,undefined);continue;
    }
    assert.equal(m.student,original.requesterId);assert.equal(m.mentor,original.mentorId);
    assert.equal(m.state,original.status);assert.equal(Number(m.created_ms),1000);
    assert.equal(m.guidance,null);assert.equal(m.subject,null);assert.equal(m.category_id,null);
    const [h]=await tx`select * from campus_private.mentorship_history where mentorship_id=${id}`;
    assert.equal(h.state,original.status);assert.equal(Number(h.at_ms),2000);
  }
}
async function verify(tx,afterMentorship=false){
  const mapped=await tx`select uid,role,legacy_cohort from campus_private.accounts order by uid`;
  assert.deepEqual([...mapped].map(r=>[r.uid,r.role,r.legacy_cohort]),[...ids.slice(0,2).map((u,i)=>[u,'Student',roles[i]]),[ids[6],'Alumni',null]]);
  const held=await tx`select id from campus_private.identity_lineage where collection='accounts' and disposition like 'hold:%' order by id`;
  assert.deepEqual(held.map(r=>r.id),ids.slice(2,6));
  assert.deepEqual((await tx`select uid,cms from campus_private.cms_claims order by uid`).map(r=>[r.uid,r.cms]),[...ids.slice(0,2).map((u,i)=>[u,claims[i]]),[ids[6],claims[6]]]);
  for(const [group,id,body] of relationships){
    const [row]=await tx`select data from public.campus_records where collection=${group} and id=${id}`;
    if(afterMentorship && group==='mentorshipRequests') {
      assert.equal(row,undefined);
      const [held]=await tx`select original,disposition from campus_private.mentorship_lineage where id=${id}`;
      assert.deepEqual(held.original,body);assert.equal(held.disposition,'hold: participants');
    } else assert.deepEqual(row.data,body);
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
    const account={category:roles[i],status:'Active',cmsId:claims[i],email:addresses[i],semester:i+1,department:i%2?'TEST Archive':'Test archive',degree:'Historic program',name:'TEST legacy'};
    await tx`insert into public.campus_records values('accounts',${uid},${tx.json(account)}),('cmsReservations',${claims[i]},${tx.json({uid})})`;
   }
   for(const [id,data] of historicMentorships)await tx`insert into public.campus_records values('mentorshipRequests',${id},${tx.json(data)})`;
   for(const [id,data] of academicHistory)await tx`insert into public.campus_records values('resources',${id},${tx.json(data)})`;
   for(const [group,id,body] of [...relationships,...phase09History])await tx`insert into public.campus_records values(${group},${id},${tx.json(body)})`;
  });
  const rollback=new Error('planned transaction rollback');
  try{await sql.begin(async tx=>{await tx.unsafe(migration);await verify(tx);throw rollback;});}catch(e){if(e!==rollback)throw e;}
  assert.equal((await sql`select to_regclass('campus_private.accounts') present`)[0].present,null);
  assert.equal((await sql`select data->>'category' role from public.campus_records where collection='accounts' and id=${ids[0]}`)[0].role,'Junior Student');
  console.log('PASSED synthetic historical baseline, migration checks and pre-cutover rollback');
 }else if(process.argv[2]==='community-rollback'){
  const files=['202612120010_community_authority','202612120011_community_discussions','202612120012_community_events','202612130001_community_eligibility_and_counts','202612130002_optional_post_category','202612130003_community_artwork','202612130004_community_artwork_staging'];
  const ddl=await Promise.all(files.map(f=>readFile(new URL('../migrations/'+f+'.sql',import.meta.url),'utf8')));
  const planned=new Error('rollback rehearsal');
  try{
   await sql.begin(async tx=>{
    for(const migration of ddl)await tx.unsafe(migration);
    await verifyCommunity(tx);
    for(const name of ['202612130006_academic_resources','202612130007_academic_discovery_indexes'])await tx.unsafe(await readFile(new URL('../migrations/'+name+'.sql',import.meta.url),'utf8'));
    await verifyResources(tx);
    const phase12=await readFile(new URL('../migrations/202612140001_mentorship.sql',import.meta.url),'utf8');
    await tx`insert into public.campus_records select collection,'duplicate-pending',data from public.campus_records where collection='mentorshipRequests' and id='history-pending'`;
    await tx.unsafe(phase12);
    const held=await tx`select id from campus_private.mentorship_lineage where disposition='hold: duplicate open pair' order by id`;
    assert.deepEqual(held.map(r=>r.id),['duplicate-pending','history-pending']);
    throw planned;
   });
  }catch(e){if(e!==planned)throw e;}
  assert.equal((await sql`select to_regclass('campus_private.community_scopes') as scoped`)[0].scoped,null);
  for(const [id,data] of academicHistory)assert.deepEqual((await sql`select data from public.campus_records where collection='resources' and id=${id}`)[0].data,data);
  console.log('PASSED academic migration rollback restored all five synthetic original records');
  for(const [collection,id,data] of phase09History){
   assert.deepEqual((await sql`select data from public.campus_records where collection=${collection} and id=${id}`)[0].data,data);
  }
  console.log('PASSED Phase 09 transactional rollback retains all twelve historic rows and removes the uncommitted projections');
 }else{
  await sql.begin(async tx=>{
   await verify(tx,true);await verifyCommunity(tx);await verifyResources(tx);await verifyMentorship(tx);
   console.log('PASSED mentorship cutover, six historical states, exact original evidence, duplicate pair rollback and held incomplete permissions');
   console.log('PASSED academic reconciliation preserves exact historical metadata and closes unsafe projections');
   const lineage=await tx`select id,original from campus_private.academic_lineage where collection='accounts' order by id`;
   assert.deepEqual(lineage.map(r=>r.id),ids);
   for(const [i,row] of lineage.entries()){
     assert.equal(row.original.department,i%2?'TEST Archive':'Test archive');
     assert.equal(row.original.degree,'Historic program');assert.equal(row.original.semester,i+1);
   }
   for(const relation of ['catalog_items','academic_assignments','catalog_fixture_mode'])
     assert.equal((await tx.unsafe('select count(*)::int n from campus_private.'+relation))[0].n,0);
   const cmsRows=await tx.unsafe(await readFile(new URL('../../Documentation/Phase08A/Reconciliation.sql',import.meta.url),'utf8'));
   for(const [i,id] of ids.entries()){
     const row=cmsRows.find(x=>x.owner===id);
     assert.equal(row.original,claims[i]);
     assert.equal(row.classification,i===0?'canonical':[1,6].includes(i)?'noncanonical':'unresolved');
   }
   assert.equal((await tx`select count(*)::int n from campus_private.cms_origins`)[0].n,0);
   console.log('PASSED CMS reconciliation: one canonical and two noncanonical owned claims; four unresolved historical records; no guessed origins');
   const intake=await tx.unsafe(intakeSql);
   assert.ok(intake.some(r=>r.collection==='mentorshipRequests' && r.id==='pair' && r.key==='topic' && r.original_value==='Synthetic historic guidance' && r.disposition.startsWith('unresolved')));
   console.log('PASSED catalog migration: seven original identifiers and labels retained; zero inferred assignments, fixtures or published records');
   await tx`update public.campus_records set data=data||'{"bio":"acknowledged edit"}' where collection='accounts' and id=${ids[0]}`;
  });
  await sql.begin(async tx=>{
   await tx`select campus_private.import_identities()`;await verify(tx,true);
   assert.equal((await tx`select data->>'bio' bio from public.campus_records where collection='accounts' and id=${ids[0]}`)[0].bio,'acknowledged edit');
   assert.equal((await tx`select count(*)::int n from campus_private.identity_events`)[0].n,3);
  });
  console.log('PASSED twelve historical community records including order, replies, reaction, report, frozen receipt and unresolved private membership');
  console.log('PASSED committed cutover, three UUID mappings, four holds, restricted audience, nine relationship and audit records and acknowledged write retained across reconciliation');
 }
}catch(error){console.error('FAILED rehearsal',process.argv[2],error.name,error.code||'',error.routine||'',error.stack?.match(/rehearse\.mjs:\d+/)?.[0]||'');process.exitCode=1;}finally{await sql.end();}
