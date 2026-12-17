import {createHash, randomUUID} from 'node:crypto';
import {CampusError, db, Timestamp} from './database.mjs';
import {notifyEvent} from './notifications.mjs';

const query = (sql, args = []) => db.accountQuery(sql, args);
const fail = (code, message) => { throw new CampusError(code, message); };
const invalid = message => fail('invalid-argument', message);
const denied = () => fail('permission-denied', 'You cannot access this project operation.');
const conflict = message => fail('failed-precondition', message);
const hash = value => createHash('sha256').update(value).digest('hex');
const terminal = state => ['Completed','Cancelled'].includes(state);
const difficultyLevels = ['Beginner','Intermediate','Advanced'];
export const projectFields = ['title','description','outcome','skills','roles','capacity','categoryId','difficulty',
  'duration','applicationDeadline','githubUrl','figmaUrl','demoUrl'];
export const applicationFields = ['id','skills','preferredRole','experience','reason','portfolio'];
function text(value, max) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > max) invalid('Check the required fields and their length.');
  return value.trim();
}
function id(value) {
  if (typeof value !== 'string' || !/^[\w-]{1,128}$/.test(value)) invalid('Select a valid identifier.');
  return value;
}
function uniqueTerms(value) {
  const items=text(value,300).split(',').map(v=>v.trim());
  if(items.some(v=>!v) || new Set(items.map(v=>v.toLowerCase())).size!==items.length) invalid('Enter distinct, nonempty comma-separated values.');
  return items;
}
function url(value) {
  const v=text(value,500);
  let parsed;
  try { parsed = new URL(v); } catch { invalid('Use an absolute HTTPS link.'); }
  if (parsed.protocol!=='https:' || !parsed.hostname || parsed.username || parsed.password || /\/storage\/v1\/object\/(?:sign|authenticated)\//i.test(parsed.pathname) || [...parsed.searchParams.keys()].some(k=>/^(token|signature|x-amz-signature|x-goog-signature)$/i.test(k))) invalid('Use an absolute HTTPS link.');
  return v;
}
function keys(data, allowed) {
  if(Object.keys(data).some(k=>!allowed.includes(k))) invalid('The submission contains unsupported fields.');
}
function checkRevision(current, expected) {
  if(!Number.isSafeInteger(expected) || expected!==current) conflict('The record changed. Refresh and review it again.');
}
export async function projectActor(auth) {
  const [actor]=await query(`select a.uid from campus_private.accounts a join auth.sessions s on s.user_id=a.uid
    where a.uid=$1 and s.id::text=$2 and a.role in ('Student','Alumni') and a.status='Active'
    and campus_private.session_current(a.uid,$2) for share of a,s`,[auth.uid,auth.sessionId || '']);
  if(!actor) denied();
  return actor.uid;
}
async function projectRow(projectId, lock=false) {
  const [p]=await query('select * from campus_private.projects where id=$1 and visible'+(lock?' for update':''),[id(projectId)]);
  if(!p) fail('not-found','Project unavailable.');
  return p;
}
export async function projectTeam(projectId) {
  return query(`select m.member as id,coalesce(a.data->>'name','Campus member') as name,m.assigned_role as role
    from campus_private.project_members m left join public.campus_records a on a.collection='profiles' and a.id=m.member::text
    where m.project_id=$1 and m.ended_ms is null order by m.joined_ms,m.id`,[projectId]);
}
function owner(p,actor) { if(p.owner_id!==actor) denied(); }
function recruiting(p) { return p.admissions && p.status==='Open' && (p.deadline_ms==null || Number(p.deadline_ms)>Date.now()); }
async function display(projectId) {
  const [row]=await query('select data from campus_private.project_listings where id=$1',[projectId]);
  return row.data;
}
async function recordChange(projectId,actor,event,subject=null) {
  const time=Date.now();
  const [p]=await query('update campus_private.projects set revision=revision+1,changed_ms=$2 where id=$1 returning revision',[projectId,time]);
  await query('insert into campus_private.project_history(project_id,revision,actor,event,at_ms,subject_id) values($1,$2,$3,$4,$5,$6)',[projectId,p.revision,actor,event,time,subject]);
  await db.doc('projects/'+projectId).set(await display(projectId));
}
async function notify(recipient,actor,projectId,title,type='project') {
  await db.runTransaction(async tx=>notifyEvent(tx,recipient,actor,type,projectId,title,'Open the project for its current status.'));
}
export async function saveProject({auth,data}) {
  const actor=await projectActor(auth);
  keys(data,['id','revision',...projectFields]);
  const projectId=id(data.id), title=text(data.title,120), description=text(data.description,2000), outcome=text(data.outcome,2000);
  const skills=uniqueTerms(data.skills),roles=uniqueTerms(data.roles),capacity=data.capacity;
  if(!Number.isSafeInteger(capacity)||capacity<1||capacity>2147483647||!difficultyLevels.includes(data.difficulty)) invalid('Choose a positive team size and a listed difficulty.');
  if(!/^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i.test(data.categoryId??'')) invalid('Choose a managed project category.');
  const [category]=await query("select id from campus_private.catalog_availability where id=$1 and domain='project' and available",[data.categoryId]);
  if(!category) invalid('Choose an active project category.');
  const links={};
  for(const k of ['githubUrl','figmaUrl','demoUrl']) if(data[k]) links[k]=url(data[k]);
  if(data.applicationDeadline!=null && typeof data.applicationDeadline!=='string') invalid('Choose a valid deadline.');
  const deadline=data.applicationDeadline==null?null:Date.parse(data.applicationDeadline);
  const duration=data.duration ? text(data.duration,300) : null;
  const [prior]=await query('select * from campus_private.projects where id=$1 for update',[projectId]);
  if(prior) {
    owner(prior,actor);
    if(!prior.visible || terminal(prior.status)) conflict('This project can no longer be edited.');
    checkRevision(prior.revision,data.revision);
  } else if(data.revision!=null || (await query("select 1 from campus_private.project_lineage where collection='projects' and id=$1",[projectId])).length) conflict('That project identifier is unavailable.');
  if(deadline!=null && (!Number.isFinite(deadline) || (deadline<=Date.now() && deadline!==Number(prior?.deadline_ms)))) invalid('Choose a future deadline.');
  const count=prior?(await projectTeam(projectId)).length:1;
  if(capacity<count) conflict('Team size cannot be smaller than current membership.');
  const state=(prior?.status==='In Progress')?'In Progress':count===capacity?'Team Full':'Open';
  const admissions=state==='Open' && (prior?prior.admissions:true);
  const now=Date.now();
  await query(`insert into campus_private.projects (id,owner_id,title,description,outcome,skills,roles,category_id,capacity,difficulty,deadline_ms,duration,links,status,admissions,visible,created_ms,changed_ms)
    values($1,$2,$3,$4,$5,array(select jsonb_array_elements_text($6::text::jsonb)),array(select jsonb_array_elements_text($7::text::jsonb)),$8,$9,$10,$11,$12,$13::text::jsonb,$14,$15,true,$16,$16)
    on conflict(id) do update set title=excluded.title,description=excluded.description,outcome=excluded.outcome,skills=excluded.skills,roles=excluded.roles,
    category_id=excluded.category_id,capacity=excluded.capacity,difficulty=excluded.difficulty,deadline_ms=excluded.deadline_ms,duration=excluded.duration,
    links=excluded.links,status=excluded.status,admissions=excluded.admissions,historical=false`,
    [projectId,actor,title,description,outcome,JSON.stringify(skills),JSON.stringify(roles),category.id,capacity,data.difficulty,deadline,duration,JSON.stringify(links),state,admissions,now]);
  if(!prior) {
    await query('insert into campus_private.project_members(project_id,member,joined_ms) values($1,$2,$3)',[projectId,actor,now]);
    await query("insert into campus_private.project_history(project_id,revision,actor,event,at_ms) values($1,1,$2,'Created',$3)",[projectId,actor,now]);
    await db.doc('projects/'+projectId).create(await display(projectId));
  } else await recordChange(projectId,actor,'Edited');
  return {id:projectId};
}
export async function projectLifecycle({auth,data}) {
  keys(data,['id','revision','action']);
  const actor=await projectActor(auth),p=await projectRow(data.id,true);
  owner(p,actor); checkRevision(p.revision,data.revision);
  if(terminal(p.status)) conflict('Terminal projects cannot be changed.');
  const team=await projectTeam(p.id);
  let state=p.status, admissions=false;
  switch(data.action) {
    case 'start': if(!['Open','Team Full'].includes(state)) conflict('This project has already started.'); state='In Progress';break;
    case 'complete': state='Completed';break;
    case 'cancel': state='Cancelled';break;
    case 'close': if(!p.admissions) conflict('Applications are already closed.');break;
    case 'reopen':
      if(p.admissions || team.length>=p.capacity || (p.deadline_ms!=null && Number(p.deadline_ms)<=Date.now())) conflict('Recruitment cannot reopen until there is capacity and a valid deadline.');
      state='Open'; admissions=true;break;
    default: invalid('Choose a project action.');
  }
  await query('update campus_private.projects set status=$2,admissions=$3 where id=$1',[p.id,state,admissions]);
  await recordChange(p.id,actor,data.action);
  for(const m of team) await notify(m.id,actor,p.id,'Project status updated');
  return {id:p.id};
}
export async function applyToProject({auth,data}) {
  keys(data,applicationFields);
  const actor=await projectActor(auth),p=await projectRow(data.id,true);
  const skills=uniqueTerms(data.skills),role=text(data.preferredRole,300),experience=text(data.experience,2000),reason=text(data.reason,2000);
  if(data.portfolio!=null && (typeof data.portfolio!=='string' || data.portfolio.length>1500)) invalid('Check the optional portfolio links.');
  const portfolio=(data.portfolio || '').split(/\s+/).filter(Boolean).map(url);
  if(!p.roles.includes(role)) invalid('Select an advertised role.');
  if(!recruiting(p) || p.historical && (!p.outcome||!p.difficulty||!p.category_id)) conflict('Recruitment is closed or the listing needs review.');
  if((await projectTeam(p.id)).some(m=>m.id===actor)) conflict('You are already on this team.');
  const [prior]=await query(`select a.state,m.ending from campus_private.project_applications a left join campus_private.project_members m on m.application_id=a.id
    where a.project_id=$1 and a.applicant=$2 order by a.created_ms desc,a.id desc limit 1`,[p.id,actor]);
  if(prior && prior.state!=='Withdrawn' && prior.ending!=='Left') conflict('You already have an application for this project.');
  const aid=randomUUID(),now=Date.now();
  await query(`insert into campus_private.project_applications(id,project_id,applicant,skills,preferred_role,experience,reason,portfolio,state,created_ms,changed_ms)
   values($1,$2,$3,array(select jsonb_array_elements_text($4::text::jsonb)),$5,$6,$7,array(select jsonb_array_elements_text($8::text::jsonb)),'Pending',$9,$9)`,
   [aid,p.id,actor,JSON.stringify(skills),role,experience,reason,JSON.stringify(portfolio),now]);
  await notify(p.owner_id,actor,p.id,'New project application');
  await signal(actor);
  return {id:aid};
}
async function signal(actor) {
  await query("select realtime.send('{}'::jsonb,'changed','campus-user-'||$1::text,true)",[actor]);
}
export async function reviewProjectApplication({auth,data}) {
  keys(data,['id','decision','revision']);
  const actor=await projectActor(auth);
  const [target]=await query('select project_id from campus_private.project_applications where id=$1',[id(data.id)]);
  if(!target) fail('not-found','Application unavailable.');
  const p=await projectRow(target.project_id,true);
  const [a]=await query('select * from campus_private.project_applications where id=$1 for update',[data.id]);
  const withdrawing=data.decision==='withdraw';
  if(withdrawing) { if(a.applicant!==actor) denied(); } else owner(p,actor);
  checkRevision(a.revision,data.revision);
  if(a.state!=='Pending') conflict('Only pending applications can be decided.');
  const states={accept:'Accepted',reject:'Rejected',withdraw:'Withdrawn'};
  if(!Object.hasOwn(states,data.decision)) invalid('Choose a valid application decision.');
  if(!withdrawing && terminal(p.status)) conflict('The project has ended.');
  if(data.decision==='accept') {
    const team=await projectTeam(p.id);
    if(!recruiting(p)||team.length>=p.capacity) conflict('There is no open team place.');
    if(!p.roles.includes(a.preferred_role)) conflict('The requested role is no longer advertised.');
    const [eligible]=await query("select uid from campus_private.accounts where uid=$1 and status='Active' and role in ('Student','Alumni') for share",[a.applicant]);
    if(!eligible) conflict('The applicant is no longer eligible.');
    await query('insert into campus_private.project_members(project_id,member,application_id,assigned_role,joined_ms) values($1,$2,$3,$4,$5)',[p.id,a.applicant,a.id,a.preferred_role,Date.now()]);
    if(team.length+1===p.capacity) await query("update campus_private.projects set status='Team Full',admissions=false where id=$1",[p.id]);
  }
  await query('update campus_private.project_applications set state=$2,revision=revision+1,changed_ms=$3 where id=$1',[a.id,states[data.decision],Date.now()]);
  await recordChange(p.id,actor,states[data.decision],a.id);
  await notify(withdrawing?p.owner_id:a.applicant,actor,p.id,'Project application '+states[data.decision].toLowerCase());
  return {id:a.id};
}
export async function leaveProjectTeam({auth,data}) {
  keys(data,['id','memberId','revision']);
  const actor=await projectActor(auth),p=await projectRow(data.id,true),member=data.memberId??actor;
  if(member!==actor) owner(p,actor);
  if(member===p.owner_id) conflict('The creator cannot be removed.');
  checkRevision(p.revision,data.revision);
  const [m]=await query('update campus_private.project_members set ended_ms=$3,ending=$4 where project_id=$1 and member::text=$2 and ended_ms is null returning id',
    [p.id,member,Date.now(),member===actor?'Left':'Removed']);
  if(!m) conflict('This person is no longer on the team.');
  if(p.status==='Team Full') await query("update campus_private.projects set status='Open',admissions=false where id=$1",[p.id]);
  await recordChange(p.id,actor,member===actor?'Left':'Removed',member);
  await notify(member===actor?p.owner_id:member,actor,p.id,member===actor?'Member left your project':'Removed from project team');
  return {id:p.id};
}
export async function listProjects({auth,data}) {
  const actor=await projectActor(auth);
  const {term='',categoryId=null,state=null,difficulty=null,scope='All',creatorId=null,after=null,limit=24}=data;
  if(typeof term!=='string'||term.length>120 || !Number.isInteger(limit)||limit<1||limit>50 ||
    !['All','Recruiting','Created','Joined','History'].includes(scope) || (state && !['Open','Team Full','In Progress','Completed','Cancelled'].includes(state)) ||
    (difficulty && !difficultyLevels.includes(difficulty))) invalid('Check the project filters.');
  if(after!==null) id(after);
  const rows=await query(`select l.id,l.data from campus_private.projects p join campus_private.project_listings l on l.id=p.id
     where p.visible and ($2::text is null or p.id>$2) and ($3::text is null or p.category_id::text=$3)
     and ($4::text is null or p.status=$4) and ($5::text is null or p.difficulty=$5)
     and ($6='' or position(lower($6) in lower(concat_ws(' ',p.title,p.description,array_to_string(p.skills,' '),array_to_string(p.roles,' '))))>0)
     and case $7::text when 'Recruiting' then p.admissions and (not p.historical or p.category_id is not null and p.difficulty is not null and p.outcome is not null) and (p.deadline_ms is null or p.deadline_ms>$8)
       when 'Created' then p.owner_id=$1 when 'Joined' then p.owner_id<>$1 and exists(select from campus_private.project_members m where m.project_id=p.id and m.member=$1 and m.ended_ms is null)
       when 'History' then exists(select from campus_private.project_members m where m.project_id=p.id and m.member=$1 and (m.ended_ms is not null or p.status in ('Completed','Cancelled'))) else true end
     and ($10::text is null or p.owner_id::text=$10) order by p.id limit $9`,[actor,after,categoryId,state,difficulty,term.trim(),scope,Date.now(),limit+1,creatorId]);
  return {rows:rows.slice(0,limit).map(r=>({...r.data,id:r.id})),next:rows.length>limit?rows[limit-1].id:null};
}
export async function projectDetail({auth,data}) {
  const actor=await projectActor(auth),p=await projectRow(data.id),team=await projectTeam(p.id);
  const member=team.some(m=>m.id===actor);
  const [application]=await query(`select a.id,a.state,a.revision,m.ending from campus_private.project_applications a
    left join campus_private.project_members m on m.application_id=a.id where a.project_id=$1 and a.applicant=$2 order by a.created_ms desc,a.id desc limit 1`,[p.id,actor]);
  return {...await display(p.id),id:p.id,team:member?team:[],member,owner:p.owner_id===actor,application:application??null,
    canApply:!member && recruiting(p) && (!p.historical || !!(p.outcome&&p.difficulty&&p.category_id)) && (!application||application.state==='Withdrawn'||application.ending==='Left')};
}
export async function projectApplications({auth,data}) {
  const actor=await projectActor(auth),projectId=data.id??null,after=data.after??null;
  if(projectId!==null) owner(await projectRow(projectId),actor);
  if(after!==null) id(after);
  const rows=await query(`select a.id,a.project_id as "projectId",p.title,a.state,a.revision,a.skills,a.preferred_role as "preferredRole",a.experience,
    a.reason,a.portfolio,a.created_ms as "createdAt",coalesce(pr.data->>'name','Campus member') as name
    from campus_private.project_applications a join campus_private.projects p on p.id=a.project_id
    left join public.campus_records pr on pr.collection='profiles' and pr.id=a.applicant::text
    where p.visible and (case when $2::text is null then a.applicant=$1 else p.id=$2 and p.owner_id=$1 end)
    and ($3::text is null or a.id>$3) order by a.id limit 31`,[actor,projectId,after]);
  return {rows:rows.slice(0,30),next:rows.length>30?rows[29].id:null};
}
export async function workspaceAccess(auth, projectId, writing=false) {
  const actor=await projectActor(auth),p=await projectRow(projectId,writing);
  const [membership]=await query('select id from campus_private.project_members where project_id=$1 and member=$2 and ended_ms is null for share',[p.id,actor]);
  if(!membership) denied();
  if(writing && terminal(p.status)) conflict('This project discussion is read-only.');
  return p;
}
export async function projectWorkspace({auth,data}) {
  const p=await workspaceAccess(auth,data.id);
  const after=data.after;
  if(after!=null && (!Number.isSafeInteger(after.time)||!id(after.id))) invalid('Invalid message cursor.');
  const rows=await query(`select m.id,m.body,(m.sender=$4::uuid) as own,m.created_ms as "createdAt",coalesce(pr.data->>'name','Campus member') as name,
   f.mime as "fileType",f.size_bytes as "fileSize" from campus_private.project_messages m
   left join public.campus_records pr on pr.collection='profiles' and pr.id=m.sender::text
   left join campus_private.project_attachments f on f.project_id=m.project_id and f.message_id=m.id
   where m.project_id=$1 and ($2::bigint is null or (m.created_ms,m.id)<($2,$3)) order by m.created_ms desc,m.id desc limit 31`,[p.id,after?.time??null,after?.id??null,auth.uid]);
  return {rows:rows.slice(0,30),next:rows.length>30?{time:Number(rows[29].createdAt),id:rows[29].id}:null,status:p.status,title:p.title};
}
export async function sendProjectMessage({auth,data}) {
  keys(data,['id','content','operationId','uploadId']);
  const p=await workspaceAccess(auth,data.id,true);
  const body=data.uploadId && !data.content?'':text(data.content,3000),mid=hash(auth.uid+':'+id(data.operationId));
  const [prior]=await query('select body from campus_private.project_messages where project_id=$1 and id=$2',[p.id,mid]);
  if(prior) {
    const [f]=await query('select upload_id from campus_private.project_attachments where project_id=$1 and message_id=$2',[p.id,mid]);
    if(prior.body!==body || (f?.upload_id??null)!==(data.uploadId??null)) conflict('This message operation already has different content.');
    return {id:mid};
  }
  await query('insert into campus_private.project_messages values($1,$2,$3,$4,$5)',[p.id,mid,auth.uid,body,Date.now()]);
  if(data.uploadId) {
    const {bindProjectFile}=await import('./project_files.mjs');
    await bindProjectFile(auth,p.id,mid,data.uploadId);
  }
  for(const m of await projectTeam(p.id)) await notify(m.id,auth.uid,p.id,'New team message','projectDiscussion');
  await signal(auth.uid);
  return {id:mid};
}
export async function reportProject(r) {
  const user = r.auth.uid,
    projectId = id(r.data.id),
    reason = text(r.data.reason, 500),
    reportId = hash(`project:${user}:${projectId}`);
  await db.runTransaction(async (tx) => {
    await projectActor(r.auth);
    await projectRow(projectId);
    const data = await display(projectId),
      ref = db.doc(`reports/${reportId}`),
      prior = await tx.get(ref);
    if (!prior.exists) {
      tx.create(ref, {
        type: 'project',
        projectId,
        reporterId: user,
        authorId: data.ownerId,
        reason,
        snapshot: `${data.title}\n${data.description}\nSkills: ${data.skills}\nRoles: ${data.roles}`,
        status: 'Open',
        createdAt: Timestamp.now(),
      });
    }
  });
  return { submitted: true };
}
export async function moderateProject(r) {
  const user = r.auth.uid, reportId = id(r.data.reportId), decision = r.data.decision;
  if (r.auth.token.admin !== true) {
    throw new CampusError('permission-denied', 'Administrator access required.');
  }
  if (!['dismiss', 'remove'].includes(decision)) {
    throw new CampusError('invalid-argument', 'Invalid decision.');
  }
  await db.runTransaction(async (tx) => {
    const ref = db.doc(`reports/${reportId}`), report = await tx.get(ref);
    if (report.data()?.type !== 'project' || report.data().status !== 'Open') {
      throw new CampusError('failed-precondition', 'Report unavailable or already reviewed.');
    }
    const projectRef = db.doc(`projects/${report.data().projectId}`), doc = await tx.get(projectRef);
    if (decision === 'remove' && doc.exists) {
      await query('update campus_private.projects set visible=false where id=$1',[report.data().projectId]);
      await recordChange(report.data().projectId,user,'Moderated');
    }
    tx.update(ref, {
      status: decision === 'remove' ? 'Actioned' : 'Dismissed',
      resolvedBy: user,
      resolvedAt: Timestamp.now(),
    });
    tx.create(db.collection('auditLog').doc(), {
      actor: user,
      action: `project-report:${decision}`,
      target: reportId,
      timestamp: Timestamp.now(),
    });
  });
  return { reviewed: true };
}
