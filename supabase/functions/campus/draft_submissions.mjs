// Both commands run inside dispatch's serializable transaction after live Auth.
import {createHash} from 'node:crypto';
import {CampusError, db} from './database.mjs';
import {communityAccess, publishPost} from './accounts_communities_mentorship.mjs';
import {saveProject} from './projects.mjs';

const hash = value => createHash('sha256').update(value).digest('hex');
const allowed = {
  post: new Set(['communityId','title','content','photoPaths']),
  project: new Set(['title','description','skills','roles','capacity','status','category','projectType',
    'applicationDeadline','githubUrl','figmaUrl','demoUrl']),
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
  if (kind === 'post') {
    if (typeof payload.communityId !== 'string' || !/^[A-Za-z0-9-]{1,100}$/.test(payload.communityId))
      throw new CampusError('invalid-argument','Select a valid community.');
    const member = await communityAccess(owner,payload.communityId);
    const group = (await db.doc('communities/'+payload.communityId).get()).data();
    if (group.audience === 'Department' && (!member.department || member.department !== group.department)) {
      throw new CampusError('permission-denied','This community is restricted to its department.');
    }
  }
  const digest = hash(JSON.stringify([kind,Object.keys(payload).sort().map(k=>[k,payload[k]])]));
  const ref = db.doc('draftReceipts/'+operation);
  const prior = (await ref.get()).data();
  if (prior) {
    if (prior.owner !== owner || prior.epoch !== epoch || prior.digest !== digest) {
      throw new CampusError('already-exists','This operation belongs to a different submission.');
    }
    if (kind === 'project') {
      const project = (await db.doc('projects/'+prior.entity).get()).data();
      if (project?.ownerId !== owner || project.visibility !== 'Published') {
        throw new CampusError('permission-denied','This project is unavailable.');
      }
    }
    return {confirmed:true,id:prior.entity};
  }
  if (resolveOnly) return {confirmed:false};
  const entity = kind === 'post' ? hash(owner+':'+operation) : operation;
  const path = kind === 'post' ? 'communities/'+payload.communityId+'/posts/'+entity : 'projects/'+entity;
  if ((await db.doc(path).get()).exists) throw new CampusError('already-exists','The target already exists.');
  if (kind === 'post') await publishPost({auth,data:{...payload,operationId:operation}});
  else await saveProject({auth,data:{...payload,id:entity}});
  await ref.create({owner,epoch,digest,entity,kind,createdAt:Date.now()});
  return {confirmed:true,id:entity};
}
export const submitDraft = request => receipt(request,false);
export const resolveDraft = request => receipt(request,true);
