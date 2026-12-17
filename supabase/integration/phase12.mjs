// This runner accepts service settings only from the owner-checked loopback helper.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget,fixturePassword} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {catalogIds} from './synthetic-catalog.mjs';
const cfg=await localTarget(),password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:1,onnotice(){}});
const category='08000000-0000-4000-8000-000000000053',tag=randomUUID().slice(0,8);
let step='fixture setup';
const pass=name=>console.log('PASSED',name);
async function http(path,actor,body,method=body===undefined?'GET':'POST',key=cfg.PUBLISHABLE_KEY) {
  return fetch(new URL(path,cfg.API_URL),{method,redirect:'error',signal:AbortSignal.timeout(30000),
    headers:{apikey:key,'Content-Type':'application/json',...(actor?{Authorization:'Bearer '+actor.token}:{})},
    body:body===undefined?undefined:JSON.stringify(body)});
}
async function expect(response,status){
  const r=await response;
  if(r.status!==status){
    const body=await r.json().catch(()=>({}));
    throw Error(step+' expected '+status+' received '+r.status+' '+String(body.code??'')+' '+String(body.requestId??''));
  }
  return r.status===204?null:r.json();
}
async function signIn(email){
  const session=await expect(http('/auth/v1/token?grant_type=password',null,{email,password}),200);
  const [row]=await sql`select epoch from campus_private.accounts where uid=${session.user.id}`;
  return {id:session.user.id,epoch:Number(row.epoch),token:session.access_token,email};
}
async function make(name,role,status='Active'){
  const id=randomUUID(),email='p12-'+id+(role==='Student'?'@student.riphahsahiwal.edu.pk':'@campconnect.invalid');
  await expect(http('/auth/v1/admin/users',{token:cfg.SERVICE_ROLE_KEY},{id,email,password,email_confirm:true},'POST',cfg.SERVICE_ROLE_KEY),200);
  await sql.begin(tx=>fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:id,role,status,details:{name,department:'Computing',degree:'Software Engineering'}}));
  return signIn(email);
}
const edge=(a,action,data,status=200)=>expect(http('/functions/v1/campus',a,{action,data}),status);
const records=(a,group,id)=>expect(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id,data',collection:'eq.'+group,...(id?{id:'eq.'+id}:{})}),a),200);
const transition=(a,id,action,revision,status=200)=>edge(a,'respondMentorship',{id,action,revision},status);
async function race(commands){
  const replies=await Promise.all(commands);
  assert.deepEqual(replies.map(r=>r.status).sort(),[200,409]);
  return replies.findIndex(r=>r.status===200);
}
try{
  const student=await make('Hira Malik','Student'),mentor=await make('Areeba Khan','Alumni'),
    second=await make('Usman Tariq','Alumni'),outsider=await make('Farah Aziz','Student');
  const admin=await signIn('p03-admin@campconnect.invalid');
  const submit={mentorId:mentor.id,subject:'Preparing a software portfolio',purpose:'Compare two capstone approaches '+tag,guidance:'Feedback on showcasing database work.',categoryId:category};
  const info=async(a,peer)=> (await edge(a,'mentorshipContact',{peerId:peer.id})).allowed;
  step='directory and availability';
  await sql`insert into campus_private.academic_assignments(uid,department_id,program_id,verified_by)
    values(${mentor.id},${catalogIds.department},${catalogIds.program},${admin.id})`;
  const mentorSearch='Sahiwal Research Studio · Team '+parseInt(tag.slice(0,6),16);
  await edge(mentor,'saveProfile',{revision:0,jobTitle:'Data Engineer',company:mentorSearch,skills:'Flutter and databases',industry:'Software',bio:'Private biography '+tag,showBio:false,showLinks:false});
  await edge(mentor,'setMentorshipAvailability',{available:true,topics:[category]});
  const scan=async(args)=>(await edge(student,'listMentors',args)).mentors;
  const card=(await scan({term:'databases',department:catalogIds.department,program:catalogIds.program,categoryId:category})).find(r=>r.id===mentor.id);
  assert.ok(card?.canRequest);assert.equal(card.bio,'');
  for(const field of ['email','cmsId','links','purpose'])assert.equal(card[field],undefined);
  assert.ok(!(await scan({department:catalogIds.otherDepartment})).some(r=>r.id===mentor.id));
  const first=await scan({limit:1}),next=await scan({limit:1,cursor:first[0].id});
  assert.ok(first[0].id<next[0].id);
  await edge(second,'setMentorshipAvailability',{available:false});
  await edge(student,'requestMentorship',{...submit,mentorId:second.id},409);
  assert.equal((await scan({availableOnly:true,mentorId:second.id})).length,0);
  pass('authorized directory, search, filters, masked profile, stable cursor and unavailable mentor');
  step='biography privacy';
  const marker='Private biography '+tag;
  async function checkBio(expected){
    assert.equal((await edge(mentor,'personalProfile',{})).bio,marker);
    for(const viewer of [student,outsider]){
      assert.equal((await edge(viewer,'listMentors',{mentorId:mentor.id})).mentors[0].bio,expected);
      assert.equal((await records(viewer,'profiles',mentor.id))[0].data.bio,expected);
      const found=await expect(http('/rest/v1/rpc/campus_search',viewer,{section:'People',term:marker}),200);
      assert.equal(JSON.stringify(found).includes(marker),false);
    }
  }
  await checkBio('');
  await edge(mentor,'saveProfile',{revision:1,showBio:true});await checkBio(marker);
  await edge(mentor,'saveProfile',{revision:2,showBio:false});await checkBio('');
  pass('private owner retains biography, independent viewers follow shared visibility on directory and public profile; search omits biography');
  step='eligibility';
  await edge(null,'requestMentorship',submit,401);
  for(const [role,status] of [['Alumni','Pending Admin Review'],['Student','Suspended'],['Student','Deactivated']]){
    const actor=await make('Restricted fixture',role,status);
    await edge(actor,'requestMentorship',submit,403);
    if(role==='Alumni')assert.equal((await scan({mentorId:actor.id})).length,0);
  }
  await edge(student,'requestMentorship',{...submit,mentorId:student.id},400);
  await edge(mentor,'requestMentorship',{...submit,mentorId:second.id},403);
  await edge(student,'requestMentorship',{...submit,mentorId:outsider.id},403);
  await edge(student,'requestMentorship',{...submit,requesterId:outsider.id},400);
  await edge(student,'requestMentorship',{...submit,purpose:'   '},400);
  await edge(student,'requestMentorship',{...submit,categoryId:randomUUID()},400);
  pass('anonymous, status, role, ownership, managed category and required text checks');
  step='concurrent receipts';
  const envelope={owner:student.id,epoch:student.epoch,kind:'mentorship',payload:submit,operation:randomUUID()};
  const operations=[envelope,{...envelope,operation:randomUUID()}];
  const winner=await race(operations.map(data=>http('/functions/v1/campus',student,{action:'submitDraft',data})));
  const receipt=operations[winner],{id}=await edge(student,'resolveDraft',receipt);
  assert.ok(id);assert.equal((await edge(student,'submitDraft',receipt)).id,id);
  const mine=(await scan({mentorId:mentor.id}))[0];
  assert.equal(mine.relationshipId,id);assert.equal(mine.relationshipState,'Pending');assert.equal(mine.canRequest,false);
  const unrelated=(await edge(outsider,'listMentors',{mentorId:mentor.id})).mentors[0];
  assert.equal(unrelated.relationshipId,undefined);assert.equal(unrelated.relationshipState,undefined);
  await edge(outsider,'resolveDraft',receipt,403);
  assert.equal((await records(mentor,'accounts/'+mentor.id+'/notifications')).filter(r=>r.data.targetId===id).length,1);
  assert.equal(await info(student,mentor),false);
  for(const a of [mentor,student])assert.equal((await records(a,'mentorshipRequests',id))[0].data.purpose,submit.purpose);
  for(const a of [outsider,admin])assert.deepEqual(await records(a,'mentorshipRequests',id),[]);
  await edge(outsider,'respondMentorship',{id,revision:1,action:'accept'},403);
  const direct=await http('/rest/v1/campus_records?id=eq.'+id,student,{data:{status:'Accepted'}},'PATCH');
  assert.equal(direct.status,403);assert.equal((await records(student,'mentorshipRequests',id))[0].data.status,'Pending');
  assert.equal((await expect(http('/rest/v1/rpc/campus_search',outsider,{section:'People',term:tag}),200)).length,0);
  pass('one concurrent creation, exact original receipt, isolated history, RLS and one private notice');
  step='lifecycle competition';
  const compete=(a,id,action,revision)=>http('/functions/v1/campus',a,{action:'respondMentorship',data:{id,action,revision}});
  const selected=await race([compete(mentor,id,'accept',1),compete(student,id,'cancel',1)]);
  const accepted=selected===0?id:(await edge(student,'requestMentorship',submit)).id;
  if(selected!==0)await transition(mentor,accepted,'accept',1);
  assert.equal(await info(student,mentor),true);
  await transition(mentor,accepted,'accept',1,409);
  const closure=await race([compete(student,accepted,'complete',2),compete(mentor,accepted,'end',2)]);
  assert.equal((await records(mentor,'mentorshipRequests',accepted))[0].data.status,closure===0?'Completed':'Ended');
  assert.equal(await info(student,mentor),true);
  const id2=(await edge(student,'requestMentorship',submit)).id;
  await transition(mentor,id2,'accept',1);
  await transition(student,id2,closure===0?'end':'complete',2);
  const prior=(await records(student,'mentorshipRequests',id2))[0].data;
  assert.equal(prior.history.length,3);
  const chat=await edge(student,'openConversation',{peerId:mentor.id});
  await edge(mentor,'setConversationBlock',{id:chat.id,blocked:true});
  assert.equal(await info(student,mentor),false);
  await edge(student,'requestMentorship',submit,403);
  await edge(mentor,'setConversationBlock',{id:chat.id,blocked:false});
  pass('accept/cancel, complete/end, stale revision, durable chat and block overrides');
  step='independent grant and rejected request';
  const otherChat=await edge(outsider,'openConversation',{peerId:second.id,intro:'Please share your experience.'});
  await edge(second,'respondMessageRequest',{id:otherChat.id,decision:'accept'});
  await edge(second,'setMentorshipAvailability',{available:true});
  const other=(await edge(outsider,'requestMentorship',{...submit,mentorId:second.id})).id;
  const decision=await race([compete(second,other,'reject',1),compete(second,other,'accept',1)]);
  if(decision===0){await transition(second,other,'reject',1,409);await edge(outsider,'requestMentorship',{...submit,mentorId:second.id},409);}
  else await transition(second,other,'end',2);
  await edge(outsider,'sendMessage',{id:otherChat.id,content:'Thank you for your guidance.',operationId:randomUUID()});
  const refreshed=await signIn(student.email);
  assert.ok((await edge(refreshed,'mentorshipWorkspace',{group:'Completed'})).rows.length);
  await expect(http('/auth/v1/logout?scope=local',student,{}),204);
  const revoked=await http('/functions/v1/campus',student,{action:'mentorshipSummary',data:{}});
  assert.ok([401,403].includes(revoked.status));
  pass('competing decisions, independent messaging, reconnect reread and revoked session');
  step='three pending requests across mentors';
  const capActor=await make('Sana Farid','Student');
  const candidates=[mentor,second,await make('Academic adviser','Alumni'),await make('Portfolio adviser','Alumni')];
  const request=(m)=>edge(capActor,'requestMentorship',{...submit,mentorId:m.id});
  const pending=async()=>(await edge(capActor,'mentorshipWorkspace',{group:'Pending'})).rows;
  assert.equal((await pending()).length,0);
  const a=await request(candidates[2]);assert.equal((await pending()).length,1);
  const b=await request(candidates[3]);assert.equal((await pending()).length,2);
  await edge(second,'setMentorshipAvailability',{available:true});
  const competitors=await Promise.all([mentor,second].map(m=>http('/functions/v1/campus',capActor,{action:'requestMentorship',data:{...submit,mentorId:m.id}})));
  assert.deepEqual(competitors.map(r=>r.status).sort(),[200,429]);
  const winningIndex=competitors[0].status===200?0:1, remaining=1-winningIndex;
  const third=await competitors[winningIndex].json();assert.equal((await pending()).length,3);
  await edge(capActor,'requestMentorship',{...submit,mentorId:candidates[remaining].id},429);
  await transition(candidates[2],a.id,'accept',1);await request(candidates[remaining]);
  await transition(candidates[3],b.id,'reject',1);
  assert.equal((await pending()).length,2);
  await edge(capActor,'requestMentorship',{...submit,mentorId:candidates[3].id},409);
  await transition(capActor,third.id,'cancel',1);await request(candidates[winningIndex]);
  await transition(capActor,a.id,'complete',2);
  await request(candidates[2]); assert.equal((await pending()).length,3);
  pass('zero through third pending; concurrent different mentors compete for one slot; fourth denied; acceptance, rejection and cancellation release slots');
  // Seed an additional pre-policy Pending record in this synthetic account only.
  const historicalMentor=await make('Prior policy mentor','Alumni');
  const retained=(await sql`insert into campus_private.mentorships(student,mentor,category_id,subject,purpose,guidance,state,created_ms,changed_ms)
    values(${capActor.id},${historicalMentor.id},${category},'Historical request','Earlier local policy','Synthetic verification','Pending',1,1) returning id`)[0].id;
  const extra=await make('New policy mentor','Alumni');
  await edge(capActor,'requestMentorship',{...submit,mentorId:extra.id},429);
  assert.equal((await sql`select count(*)::int n from campus_private.mentorships where student=${capActor.id} and state='Pending'`)[0].n,4);
  await transition(capActor,retained,'cancel',1);
  await edge(capActor,'requestMentorship',{...submit,mentorId:extra.id},429);
  await transition(capActor,(await pending())[0].id,'cancel',1);
  await request(extra);assert.equal((await pending()).length,3);
  pass('above-cap historical rows survive; new requests resume only below three');
  // Independent synthetic history on either side of the server-time cutoff.
  for(const [offset,expected] of [[3600000,409],[-3600000,200]]){
    const actor=await make('Boundary reviewer','Student');
    await sql`insert into campus_private.mentorships(student,mentor,category_id,subject,purpose,guidance,state,created_ms,changed_ms)
      select ${actor.id},${mentor.id},${category},'Prior rejection','Synthetic clock boundary','Guidance','Rejected',ms-1,ms
      from (select (extract(epoch from clock_timestamp())*1000)::bigint-259200000+${offset}::bigint as ms) boundary`;
    assert.equal((await edge(actor,'listMentors',{mentorId:mentor.id})).mentors[0].canRequest,expected===200);
    await edge(actor,'requestMentorship',submit,expected);
  }
  pass('server-time eligibility and submission agree inside and after the 72-hour cutoff');
  // Leave a repeatable state for the cap and cooldown browser controls.
  const browserCap=await make('Amina Riaz','Student');
  for(const m of [second,candidates[2],extra]) await edge(browserCap,'requestMentorship',{...submit,mentorId:m.id});
  const coolingActor=await make('Bilal Raza','Student'),cool=await edge(coolingActor,'requestMentorship',submit);
  await transition(mentor,cool.id,'reject',1);
  // A stale, synthetic inbox reference exercises the app's destination recheck.
  const staleNotice={actorId:mentor.id,type:'mentorship',targetId:id,title:'Archived mentorship update',
    body:'Review the status of this update.',read:false,createdAt:Date.now(),readAt:null};
  await sql`insert into public.campus_records(collection,id,data)
    values(${'accounts/'+outsider.id+'/notifications'},${randomUUID()},${sql.json(staleNotice)})`;
  assert.deepEqual(await records(outsider,'mentorshipRequests',id),[]);
  await writeFile('phase12-render.json',JSON.stringify({student:student.email,mentor:mentor.email,second:second.email,outsider:outsider.email,mentorId:mentor.id,studentId:student.id,secondId:second.id,category,mentorSearch,cap:browserCap.email,cooling:coolingActor.email,bioMarker:marker}),{mode:0o600});
} catch(e) {
  console.error('FAILED',step,e.name,e.message?.slice(0,220));process.exitCode=1;
} finally{await sql.end();}
