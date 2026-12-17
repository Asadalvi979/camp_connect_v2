import {createHash} from 'node:crypto';
import {PDFDocument} from 'pdf-lib';
// This runner accepts service settings only from the owner-checked loopback helper.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget,fixturePassword} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {seedSyntheticCatalog} from './synthetic-catalog.mjs';
const cfg=await localTarget(),password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:1,onnotice(){}});
const category='08000000-0000-4000-8000-000000000051',tag=randomUUID().slice(0,8);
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
  const id=randomUUID(),email='p13-'+id+(role==='Student'?'@student.riphahsahiwal.edu.pk':'@campconnect.invalid');
  await expect(http('/auth/v1/admin/users',{token:cfg.SERVICE_ROLE_KEY},{id,email,password,email_confirm:true},'POST',cfg.SERVICE_ROLE_KEY),200);
  await sql.begin(tx=>fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:id,role,status,details:{name,department:'Computing',degree:'Software Engineering'}}));
  return signIn(email);
}
const edge=(a,action,data,status=200)=>expect(http('/functions/v1/campus',a,{action,data}),status);
const records=(a,group,id)=>expect(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id,data',collection:'eq.'+group,...(id?{id:'eq.'+id}:{})}),a),200);
const envelope=(actor,kind,payload)=>({owner:actor.id,epoch:actor.epoch,kind,payload,operation:randomUUID()});
const project={title:'Campus accessibility atlas',description:'Document accessible routes around campus.',outcome:'A reviewed campus map.',
  categoryId:category,skills:'Surveying, Flutter',roles:'Field researcher, Developer',difficulty:'Intermediate',duration:'Six weeks',capacity:2};
const form=pid=>({id:pid,skills:'Surveying',experience:'Mapped a campus route.',preferredRole:'Field researcher',reason:'Private application narrative '+tag});
async function confirmedDenial(response,allowed=[401,403]){
  const r=await response;
  assert.ok(allowed.includes(r.status),'expected authorization denial, received '+r.status);await r.body?.cancel();
}
try{
  await seedSyntheticCatalog((q,v)=>sql.unsafe(q,v));
  const owner=await make('Sara Ali','Student'),a=await make('Raza Iqbal','Alumni'),b=await make('Zara Khan','Student'),out=await make('Hamza Malik','Student');
  const pending=await make('Pending Applicant','Alumni','Pending Admin Review'),suspended=await make('Suspended Actor','Student','Suspended'),deactivated=await make('Deactivated Actor','Student','Deactivated'),admin=await make('Local Reviewer','Admin');
  const create=envelope(owner,'project',project),pid=create.operation;
  const detail=()=>edge(owner,'projectDetail',{id:pid});
  const status=async(action)=>edge(owner,'projectLifecycle',{id:pid,revision:(await detail()).revision,action});
  step='structured publication and receipt recovery';
  await edge(owner,'submitDraft',create);assert.equal((await edge(owner,'resolveDraft',create)).id,pid);
  assert.equal((await edge(owner,'submitDraft',create)).id,pid);
  await edge(owner,'saveProject',{...project,id:randomUUID(),ownerId:out.id},400);
  await edge(owner,'saveProject',{...project,id:randomUUID(),outcome:''},400);
  assert.equal((await detail()).memberCount,1);
  pass(step);
  step='independent applicant accounts and access controls';
  for(const actor of [pending,suspended,deactivated,admin])await edge(actor,'projectWorkspace',{id:pid},403);
  await confirmedDenial(http('/functions/v1/campus',null,{action:'projectWorkspace',data:{id:pid}}));
  await edge(out,'projectWorkspace',{id:pid},403);await edge(a,'applyToProject',{...form(pid),applicantId:out.id},400);
  const ea=envelope(a,'projectApplication',form(pid)),eb=envelope(b,'projectApplication',form(pid));
  const aid=(await edge(a,'submitDraft',ea)).id,bid=(await edge(b,'submitDraft',eb)).id;
  assert.equal((await edge(a,'resolveDraft',ea)).id,aid);
  await edge(a,'applyToProject',form(pid),409); await edge(a,'projectWorkspace',{id:pid},403);
  await edge(out,'projectApplications',{id:pid},403);await edge(out,'reviewProjectApplication',{id:aid,decision:'accept',revision:1},403);
  assert.equal((await edge(out,'projectApplications',{})).rows.length,0);
  await confirmedDenial(http('/rest/v1/campus_records',out,{id:pid,collection:'projects',data:{}}));
  pass(step);
  step='concurrent final seat';
  const actions=[aid,bid].map(id=>({id,decision:'accept',revision:1}));
  const responses=await Promise.all(actions.map(data=>http('/functions/v1/campus',owner,{action:'reviewProjectApplication',data})));
  assert.deepEqual(responses.map(r=>r.status).sort(),[200,409]);
  for(const r of responses)await r.body?.cancel();
  const member=responses[0].status===200?a:b,other=member===a?b:a;
  const full=await detail();assert.equal(full.memberCount,2);assert.equal(full.status,'Team Full');
  pass(step);
  step='private workspace and approved attachments';
  const msg={id:pid,operationId:randomUUID(),content:'Private workspace marker '+tag};
  const saved=await edge(member,'sendProjectMessage',msg);assert.equal((await edge(member,'sendProjectMessage',msg)).id,saved.id);
  const ownerView=await edge(owner,'projectWorkspace',{id:pid});
  const memberView=await edge(member,'projectWorkspace',{id:pid});
  assert.equal(ownerView.title,project.title);
  assert.equal(ownerView.rows[0].body,msg.content);
  assert.equal(ownerView.rows[0].own,false);
  assert.equal(memberView.rows[0].own,true);
  assert.equal(Object.hasOwn(ownerView.rows[0],'sender'),false);
  pass('authorized workspace title and viewer-relative authorship');
  const pdf=await PDFDocument.create();pdf.addPage();const bytes=Buffer.from(await pdf.save({useObjectStreams:false}));
  const desc={id:pid,size:bytes.length,format:'pdf',digest:createHash('sha256').update(bytes).digest('hex')};
  await edge(member,'stageProjectFile',{...desc,size:5000001},400);await edge(member,'stageProjectFile',{...desc,format:'zip'},400);
  // Exercise the inclusive byte boundary with a valid classic PDF. Padding after
  // the trailer preserves all object and xref offsets.
  const marker=bytes.lastIndexOf('startxref');
  assert.ok(marker>0);
  const boundary=Buffer.concat([bytes.subarray(0,marker),Buffer.alloc(5000000-bytes.length,32),bytes.subarray(marker)]);
  const maximum=await edge(member,'stageProjectFile',{...desc,size:boundary.length,digest:createHash('sha256').update(boundary).digest('hex')});
  const large=await fetch(new URL('/storage/v1/object/project-workspace/'+maximum.path,cfg.API_URL),{method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+member.token,'Content-Type':'application/pdf'},body:boundary});
  assert.ok(large.ok,'maximum PDF upload HTTP '+large.status);await large.body?.cancel();
  const attached=await edge(member,'sendProjectMessage',{id:pid,content:'Size boundary',operationId:randomUUID(),uploadId:maximum.uploadId});
  const largeRead=await http('/functions/v1/campus',owner,{action:'projectFileDelivery',data:{id:pid,messageId:attached.id}});
  assert.equal(largeRead.status,200);assert.ok(boundary.equals(Buffer.from(await largeRead.arrayBuffer())));
  pass('inclusive 5,000,000 byte file limit and byte-preserving retrieval');
  const uploaded=await edge(member,'stageProjectFile',desc);
  const put=await fetch(new URL('/storage/v1/object/project-workspace/'+uploaded.path,cfg.API_URL),{method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+member.token,'Content-Type':'application/pdf'},body:bytes});
  assert.ok(put.ok,'Storage upload HTTP '+put.status);await put.body?.cancel();
  step='bind validated PDF to its private message';
  const attachment=await edge(member,'sendProjectMessage',{id:pid,content:'Team map',operationId:randomUUID(),uploadId:uploaded.uploadId});
  const file={id:pid,messageId:attachment.id};
  step='download and compare protected PDF bytes';
  const received=await http('/functions/v1/campus',owner,{action:'projectFileDelivery',data:file});
  assert.equal(received.status,200);assert.ok(bytes.equals(Buffer.from(await received.arrayBuffer())));
  for(const [format,mime,encoded] of [
    ['png','image/png','iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGYBAAAOAAgq0OO4AAAAAElFTkSuQmCC'],
    ['jpg','image/jpeg','/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAACAAIDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDlqKKK7jyD/9k=']
  ]){
    step='validate and retrieve '+format;
    const content=Buffer.from(encoded,'base64'),u=await edge(member,'stageProjectFile',{id:pid,format,size:content.length,digest:createHash('sha256').update(content).digest('hex')});
    const response=await fetch(new URL('/storage/v1/object/project-workspace/'+u.path,cfg.API_URL),{method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+member.token,'Content-Type':mime},body:content});
    assert.ok(response.ok,'image stage HTTP '+response.status);await response.body?.cancel();
    const msg=await edge(member,'sendProjectMessage',{id:pid,operationId:randomUUID(),content:'',uploadId:u.uploadId});
    const binary=await http('/functions/v1/campus',owner,{action:'projectFileDelivery',data:{id:pid,messageId:msg.id}});
    assert.equal(binary.status,200);assert.ok(content.equals(Buffer.from(await binary.arrayBuffer())));
    await edge(member,'sendProjectMessage',{id:pid,operationId:randomUUID(),content:'second association',uploadId:u.uploadId},404);
    pass(step);
  }
  step='orphan cleanup preserves attached private objects';
  const orphan=await edge(member,'stageProjectFile',desc);
  const staged=await fetch(new URL('/storage/v1/object/project-workspace/'+orphan.path,cfg.API_URL),{method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+member.token,'Content-Type':'application/pdf'},body:bytes});
  assert.ok(staged.ok);await staged.body?.cancel();
  await sql`update campus_private.project_uploads set created_at=now()-interval '3 days' where id=${orphan.uploadId}`;
  await edge(member,'stageProjectFile',desc);
  let removed=false;
  for(let i=0;i<30;i++){
    const [row]=await sql`select exists(select from campus_private.project_uploads where id=${orphan.uploadId}) or exists(select from storage.objects where bucket_id='project-workspace' and name=${orphan.path}) as present`;
    if(!row.present){removed=true;break;}
    await new Promise(resolve=>setTimeout(resolve,400));
  }
  assert.ok(removed,'expired stage should be reclaimed');
  const retained=await http('/functions/v1/campus',owner,{action:'projectFileDelivery',data:file});
  assert.equal(retained.status,200);assert.ok(bytes.equals(Buffer.from(await retained.arrayBuffer())));
  pass(step);
  step='direct object and private destination access';
  for(const actor of [owner,out]){
    const raw=await fetch(new URL('/storage/v1/object/authenticated/project-workspace/'+uploaded.path,cfg.API_URL),{headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+actor.token}});
    assert.ok([400,403,404].includes(raw.status),'direct Storage returned '+raw.status);
    const reason=await raw.json();assert.match(String(reason.error??reason.message??reason.code),/not.?found|unauthori|denied/i);
  }
  await edge(member,'sendProjectMessage',{id:pid,content:'More than one file',operationId:randomUUID(),uploadIds:[uploaded.uploadId,uploaded.uploadId]},400);
  for(const actor of [out,other,admin,pending,null])await confirmedDenial(http('/functions/v1/campus',actor,{action:'projectFileDelivery',data:file}));
  assert.deepEqual(await records(out,'projects/'+pid+'/messages',saved.id),[]);
  assert.deepEqual(await records(out,'projectApplications',aid),[]);
  const search=await expect(http('/rest/v1/rpc/campus_search',out,{section:'Projects',term:tag}),200);
  assert.equal(search.length,0);
  const directory=await edge(out,'listProjects',{term:'Surveying',categoryId:category,difficulty:'Intermediate',scope:'All'});
  assert.ok(directory.rows.some(r=>r.id===pid));assert.ok(!JSON.stringify(directory).includes(msg.content));
  const listing=(await records(out,'projects',pid))[0].data;
  assert.equal(listing.members,undefined);assert.equal(listing.memberCount,2);
  pass(step);
  step='revocation, removal, lifecycle and replay';
  const revoked=await signIn(member.email);await expect(http('/auth/v1/logout?scope=local',revoked,{}),204);
  await confirmedDenial(http('/functions/v1/campus',revoked,{action:'projectFileDelivery',data:file}));
  await confirmedDenial(http('/functions/v1/campus',revoked,{action:'projectWorkspace',data:{id:pid}}));
  assert.deepEqual(await records(revoked,'projects/'+pid+'/messages',saved.id),[]);
  assert.deepEqual(await records(revoked,'projects',pid),[]);
  assert.equal((await records(owner,'projects',pid)).length,1);
  const notifications=await records(member,'accounts/'+member.id+'/notifications');
  assert.equal(notifications.filter(n=>n.data.targetId===pid&&n.data.title==='Project application accepted').length,1);
  assert.ok(!JSON.stringify(notifications).includes(msg.content));
  const removal=envelope(owner,'projectMembership',{id:pid,memberId:member.id,revision:(await detail()).revision});
  await edge(owner,'submitDraft',removal);await edge(owner,'submitDraft',removal);
  await edge(member,'projectWorkspace',{id:pid},403);await edge(member,'projectFileDelivery',file,403);
  await edge(member,'stageProjectFile',desc,403);
  await status('reopen');await status('start');await status('complete');await edge(out,'applyToProject',form(pid),409);
  await edge(owner,'projectLifecycle',{id:pid,action:'reopen',revision:(await detail()).revision},409);
  const home=await edge(owner,'getHomeOverview',{});assert.ok(!home.unavailable.includes('projects'));assert.ok(!JSON.stringify(home).includes(msg.content));
  pass(step);
  step='competing decisions, stale lifecycle and terminal history';
  const race=(await edge(owner,'submitDraft',envelope(owner,'project',{...project,capacity:4}))).id;
  const request=(await edge(out,'applyToProject',form(race))).id;
  const decisions=await Promise.all(['accept','reject'].map(decision=>http('/functions/v1/campus',owner,{action:'reviewProjectApplication',data:{id:request,revision:1,decision}})));
  assert.deepEqual(decisions.map(r=>r.status).sort(),[200,409]);
  for(const response of decisions)await response.body?.cancel();
  const decided=await edge(owner,'projectDetail',{id:race});
  assert.equal(decided.memberCount,decisions[0].status===200?2:1);
  const changing=await Promise.all(['start','cancel'].map(action=>http('/functions/v1/campus',owner,{action:'projectLifecycle',data:{id:race,revision:decided.revision,action}})));
  assert.deepEqual(changing.map(r=>r.status).sort(),[200,409]);
  for(const response of changing)await response.body?.cancel();
  const change=await edge(owner,'projectDetail',{id:race});
  assert.equal(change.status,changing[0].status===200?'In Progress':'Cancelled');
  pass(step);
  step='render fixtures';
  const shown={...project,title:'Campus wayfinding study '+tag,capacity:4};
  const show=(await edge(owner,'submitDraft',envelope(owner,'project',shown))).id;
  await edge(a,'applyToProject',form(show));
  const accepted=(await edge(b,'applyToProject',form(show))).id;
  await edge(owner,'reviewProjectApplication',{id:accepted,revision:1,decision:'accept'});
  await edge(b,'sendProjectMessage',{id:show,operationId:randomUUID(),content:'The first route survey is ready for review.'});
  const fileStage=await edge(owner,'stageProjectFile',{...desc,id:show});
  const storageResponse=await fetch(new URL('/storage/v1/object/project-workspace/'+fileStage.path,cfg.API_URL),{
    method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+owner.token,'Content-Type':'application/pdf'},body:bytes});
  assert.equal(storageResponse.status,200);await storageResponse.body?.cancel();
  const example=await edge(owner,'sendProjectMessage',{id:show,content:'Please review the field notes before our next survey.',
    operationId:randomUUID(),uploadId:fileStage.uploadId});
  const historyActor=await make('Student applicant','Student');
  await writeFile('phase13-render.json',JSON.stringify({owner:owner.email,member:b.email,applicant:a.email,out:out.email,history:historyActor.email,id:show,completed:pid,title:shown.title,attachment:example.id,fileDigest:desc.digest}),{mode:0o600});
  pass(step);
}catch(e){console.error('FAILED',step,e.name,String(e.message??'').slice(0,200));process.exitCode=1;}
finally{await sql.end();}
