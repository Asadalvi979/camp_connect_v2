import test from 'node:test';
import {randomUUID} from 'node:crypto';
import {assert,sql,db,ok,denied,call,user,visible,checkWriteDenied,digest} from './database.mjs';
import {projectForm,applicationForm} from './project-fixture.mjs';

// FR-050/115 and F04/F09 replace the old unstructured submissions, Closed
// state and reopening of Completed projects. Raw team narratives are private.
test('structured project lifecycle, confidentiality, last seat and durable operations',async()=>{
  const [creator,a,b,outsider,pending,admin]=await Promise.all([user('Creator'),user('First'),user('Second'),user('Outside'),user('Pending','Pending Admin Review'),user('Admin','Active',true)]);
  const pid=randomUUID(), f=projectForm(pid,{capacity:2}), app=applicationForm(pid), ref='projects/'+pid;
  const revision=async()=>(await ok('projectDetail',creator,{id:pid})).revision;
  const life=async action=>ok('projectLifecycle',creator,{id:pid,revision:await revision(),action});
  const submit=(actor,kind,payload)=>({operation:randomUUID(),owner:actor.uid,epoch:0,kind,payload});
  for(const v of [null,pending,admin])await denied('saveProject',v,f,v?'PERMISSION_DENIED':'UNAUTHENTICATED');
  for(const change of [{outcome:''},{difficulty:'Unknown'},{capacity:0},{skills:'A,a'},{roles:''},{demoUrl:'http://example.test'},{demoUrl:'https://a:b@example.test'},{categoryId:randomUUID()},{applicationDeadline:'2000-01-01'},{ownerId:a.uid}])await denied('saveProject',creator,{...f,...change},'INVALID_ARGUMENT');
  await ok('saveProject',creator,projectForm(randomUUID(),{capacity:1}));
  const {id,...fields}=f, creation={...submit(creator,'project',fields),operation:pid};
  assert.equal((await ok('submitDraft',creator,creation)).id,pid);
  assert.equal((await ok('resolveDraft',creator,creation)).id,pid);
  assert.equal((await ok('submitDraft',creator,creation)).id,pid);
  const detail=await ok('projectDetail',creator,{id:pid});
  assert.equal(detail.memberCount,1);assert.equal(detail.team[0].id,creator.uid);
  assert.equal((await ok('projectDetail',outsider,{id:pid})).team.length,0);
  assert.equal((await db.doc(ref).get()).data().members,undefined);
  await denied('saveProject',outsider,{...f,revision:1},'PERMISSION_DENIED');
  const until=new Date(Date.now()+86400000).toISOString();
  await ok('saveProject',creator,{...f,revision:1,demoUrl:'https://example.test',duration:'Six weeks',applicationDeadline:until});
  assert.equal((await ok('projectDetail',a,{id:pid})).demoUrl,'https://example.test');
  await denied('saveProject',creator,{...f,revision:1},'FAILED_PRECONDITION');
  for(const v of [{preferredRole:'Unknown'},{skills:''},{reason:''},{experience:''},{portfolio:'bad'},{applicantId:creator.uid}])
    await denied('applyToProject',a,{...app,...v},'INVALID_ARGUMENT');
  await denied('applyToProject',creator,app,'FAILED_PRECONDITION');
  const env=submit(a,'projectApplication',app),aid=(await ok('submitDraft',a,env)).id;
  assert.equal((await ok('submitDraft',a,env)).id,aid); await denied('applyToProject',a,app,'FAILED_PRECONDITION');
  const bid=(await ok('applyToProject',b,app)).id;
  await denied('projectApplications',outsider,{id:pid},'PERMISSION_DENIED');
  assert.equal((await ok('projectApplications',outsider,{})).rows.length,0);
  assert.equal((await ok('projectApplications',creator,{id:pid})).rows.length,2);
  await denied('reviewProjectApplication',b,{id:aid,decision:'accept',revision:1},'PERMISSION_DENIED');
  for(const actor of [a,outsider,admin])await denied('projectWorkspace',actor,{id:pid},'PERMISSION_DENIED');
  const results=await Promise.all([aid,bid].map(id=>call('reviewProjectApplication',creator,{id,revision:1,decision:'accept'})));
  assert.equal(results.filter(x=>x.result).length,1);assert.equal(results.filter(x=>x.error?.status==='FAILED_PRECONDITION').length,1);
  const accepted=results[0].result?a:b,remaining=accepted===a?b:a;
  const full=await ok('projectDetail',creator,{id:pid}); assert.equal(full.memberCount,2);assert.equal(full.status,'Team Full');
  await denied('saveProject',creator,{...f,capacity:1,revision:full.revision},'FAILED_PRECONDITION');
  const message={id:pid,operationId:randomUUID(),content:'private workspace sample'};
  const mid=(await ok('sendProjectMessage',accepted,message)).id;
  assert.equal((await ok('sendProjectMessage',accepted,message)).id,mid);
  await denied('sendProjectMessage',accepted,{...message,content:'changed'},'FAILED_PRECONDITION');
  assert.equal((await ok('projectWorkspace',creator,{id:pid})).rows[0].body,message.content);
  for(const actor of [creator,accepted,remaining,outsider,pending,admin])assert.equal(await visible(actor,ref+'/messages/'+mid),false);
  await checkWriteDenied(creator,ref);await checkWriteDenied(a,'projectApplications/'+aid);
  await denied('leaveProjectTeam',creator,{id:pid,revision:full.revision},'FAILED_PRECONDITION');
  await denied('leaveProjectTeam',outsider,{id:pid,revision:full.revision,memberId:accepted.uid},'PERMISSION_DENIED');
  await ok('leaveProjectTeam',accepted,{id:pid,revision:full.revision});
  await denied('projectWorkspace',accepted,{id:pid},'PERMISSION_DENIED');
  const open=await ok('projectDetail',creator,{id:pid});assert.equal(open.status,'Open');assert.equal(open.admissions,false);
  await life('reopen');
  const again=(await ok('applyToProject',accepted,app)).id;assert.notEqual(again,accepted===a?aid:bid);
  await ok('reviewProjectApplication',accepted,{id:again,revision:1,decision:'withdraw'});
  const next=(await ok('applyToProject',accepted,app)).id;
  await ok('reviewProjectApplication',creator,{id:next,revision:1,decision:'reject'});
  await denied('applyToProject',accepted,app,'FAILED_PRECONDITION');
  await life('start');await denied('applyToProject',outsider,app,'FAILED_PRECONDITION');await life('reopen');await life('complete');
  await denied('projectLifecycle',creator,{id:pid,action:'reopen',revision:await revision()},'FAILED_PRECONDITION');
  await denied('sendProjectMessage',creator,message,'FAILED_PRECONDITION');
  assert.equal((await ok('projectWorkspace',creator,{id:pid})).rows.length,1);
  await ok('reportProject',outsider,{id:pid,reason:'Review public listing'});const reportId=digest('project:'+outsider.uid+':'+pid);
  await denied('moderateProject',creator,{reportId,decision:'remove'},'PERMISSION_DENIED');
  await ok('moderateProject',admin,{reportId,decision:'remove'});await denied('projectWorkspace',creator,{id:pid},'NOT_FOUND');
  await sql.query('delete from auth.sessions where id=$1',[creator.sessionId]);
  await denied('listProjects',creator,{},'PERMISSION_DENIED');
});

test('directory pages are stable and acceptance rechecks the currently advertised role',async()=>{
  const creator=await user('Project lead'),applicant=await user('Applicant');
  const ids=['directory-seat-a','directory-seat-b','directory-seat-c'];
  for(const id of ids){
    await ok('saveProject',creator,projectForm(id,{title:'Directory seat study',capacity:3}));
  }
  const search={term:'Directory seat study',limit:2};
  const first=await ok('listProjects',applicant,search);
  assert.deepEqual(first.rows.map(row=>row.id),ids.slice(0,2));
  const next=await ok('listProjects',applicant,{...search,after:first.next});
  assert.deepEqual(next.rows.map(row=>row.id),ids.slice(2));assert.equal(next.next,null);
  const id=ids[0],fields=projectForm(id,{title:'Directory seat study'});
  const request=(await ok('applyToProject',applicant,applicationForm(id))).id;
  await ok('saveProject',creator,{...fields,revision:1,roles:'Designer'});
  await denied('reviewProjectApplication',creator,{id:request,decision:'accept',revision:1},'FAILED_PRECONDITION');
  const detail=await ok('projectDetail',applicant,{id});
  assert.equal(detail.application.state,'Pending');assert.equal(detail.memberCount,1);assert.equal(detail.member,false);
});
