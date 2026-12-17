import {access as directAccess} from './direct_access.mjs';
import {sendMessage,openConversation} from './messaging.mjs';
import {respondMentorship,requestMentorship,mentorshipFields} from './mentorship.mjs';
import {resourceFields,publishAcademic} from './academic_files.mjs';
// Both commands run inside dispatch's serializable transaction after live Auth.
import {createHash} from 'node:crypto';
import {CampusError, db} from './database.mjs';
import {communityAccess, publishPost, editPost} from './accounts_communities_mentorship.mjs';
import {saveProject, projectActor, projectFields, applicationFields, applyToProject, projectLifecycle, reviewProjectApplication, leaveProjectTeam} from './projects.mjs';

const hash = value => createHash('sha256').update(value).digest('hex');
const allowed = {
  directRequest: new Set(['peerId','intro']),
  directMessage: new Set(['id','content','replyTo','files']),
  mentorship: new Set(mentorshipFields),
  mentorshipDecision: new Set(['id','revision','action','reason']),
  resource: new Set(resourceFields),
  post: new Set(['communityId','categoryId','title','content','photoPaths','editPostId','expectedUpdate']),
  project: new Set(projectFields),
  projectApplication: new Set(applicationFields),
  projectLifecycle: new Set(['id','revision','action']),
  projectDecision: new Set(['id','revision','decision']),
  projectMembership: new Set(['id','revision','memberId']),
};
async function receipt(request, resolveOnly) {
  const {auth, data} = request;
  const {owner, epoch, operation, kind, payload} = data;
  if (owner !== auth.uid || epoch !== auth.epoch) {
    throw new CampusError('permission-denied','The account changed. Sign in and review the draft.');
  }
  if (!Object.hasOwn(allowed,kind) || typeof operation !== 'string' ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(operation) ||
      !payload || typeof payload !== 'object' || Array.isArray(payload) ||
      Object.keys(payload).some(key => !allowed[kind].has(key))) {
    throw new CampusError('invalid-argument','Invalid submission envelope.');
  }
  if(kind==='directMessage') await directAccess(auth,payload.id,{history:true});
  if (kind.startsWith('project')) await projectActor(auth);
  if (kind === 'post') {
    if (typeof payload.communityId !== 'string' || !/^[A-Za-z0-9-]{1,100}$/.test(payload.communityId))
      throw new CampusError('invalid-argument','Select a valid community.');
    await communityAccess(owner,payload.communityId);

  }
  const digest = hash(JSON.stringify([kind,Object.keys(payload).sort().map(k=>[k,payload[k]])]));
  const ref = db.doc('draftReceipts/'+operation);
  const prior = (await ref.get()).data();
  if (prior) {
    if (prior.owner !== owner || prior.epoch !== epoch || prior.digest !== digest) {
      throw new CampusError('already-exists','This operation belongs to a different submission.');
    }
    if(kind==='directRequest') await directAccess(auth,prior.entity);
    if (kind === 'resource') {
      const resource=(await db.doc('resources/'+prior.entity).get()).data();
      if(resource?.authorId!==owner || !['Published','Under Review'].includes(resource.status))
        throw new CampusError('permission-denied','This resource is unavailable.');
    }
    if (kind === 'project') {
      const project = (await db.doc('projects/'+prior.entity).get()).data();
      if (project?.ownerId !== owner || project.visibility !== 'Published') {
        throw new CampusError('permission-denied','This project is unavailable.');
      }
    }
    if (['projectApplication','projectDecision'].includes(kind)) {
      const rows=await db.accountQuery('select 1 from campus_private.project_applications a join campus_private.projects p on p.id=a.project_id where a.id=$1 and p.visible and $2 in (p.owner_id,a.applicant)',[prior.entity,owner]);
      if(!rows.length) throw new CampusError('permission-denied','Application unavailable.');
    }
    if (['projectLifecycle','projectMembership'].includes(kind) && !(await db.accountQuery('select 1 from campus_private.projects where id=$1 and visible',[prior.entity])).length)
      throw new CampusError('permission-denied','Project unavailable.');
    return {confirmed:true,id:prior.entity};
  }
  if (resolveOnly) return {confirmed:false};
  if(kind==='directRequest'){
    const {id:entity}=await openConversation({auth,data:payload});
    await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
    return {confirmed:true,id:entity};
  }
  if(kind==='directMessage'){
    const {messageId}=await sendMessage({auth,data:{...payload,operationId:operation}});
    await ref.create({owner,epoch,digest,entity:messageId,kind,createdAt:Date.now()});
    return {confirmed:true,id:messageId};
  }
  const projectCommand={projectApplication:applyToProject,projectLifecycle,projectDecision:reviewProjectApplication,projectMembership:leaveProjectTeam}[kind];
  if(projectCommand) {
    const {id:entity}=await projectCommand({auth,data:payload});
    await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
    return {confirmed:true,id:entity};
  }
  if (kind==='mentorship' || kind==='mentorshipDecision') {
    const write=kind==='mentorship' ? requestMentorship : respondMentorship;
    const {id:entity}=await write({auth,data:payload});
    await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
    return {confirmed:true,id:entity};
  }
  if (kind==='resource') {
    const entity=await publishAcademic({auth,data:payload},operation);
    await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
    return {confirmed:true,id:entity};
  }
  const edit=kind==='post' && payload.editPostId!==undefined;
  if(edit && (typeof payload.editPostId!=='string'||!/^[A-Za-z0-9-]{1,100}$/.test(payload.editPostId)||!Number.isSafeInteger(payload.expectedUpdate)))throw new CampusError('invalid-argument','Refresh the post before editing.');
  const entity = edit ? payload.editPostId : kind === 'post' ? hash(owner+':'+operation) : operation;
  const path = kind === 'post' ? 'communities/'+payload.communityId+'/posts/'+entity : 'projects/'+entity;
  if (!edit && (await db.doc(path).get()).exists) throw new CampusError('already-exists','The target already exists.');
  if(edit) await editPost({auth,data:{...payload,postId:entity}});
  else if (kind === 'post') await publishPost({auth,data:{...payload,operationId:operation}});
  else await saveProject({auth,data:{...payload,id:entity}});
  await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
  return {confirmed:true,id:entity};
}
export const submitDraft = request => receipt(request,false);
export const resolveDraft = request => receipt(request,true);
