import {createHash} from 'node:crypto';
import {readStagedImage,validatePostPng} from './community_media.mjs';
import {CampusError,db,Timestamp} from './database.mjs';

const query=(text,values)=>db.accountQuery(text,values);
const invalid=message=>new CampusError('invalid-argument',message);
const denied=()=>new CampusError('permission-denied','Community access is unavailable.');
const conflict=()=>new CampusError('failed-precondition','This community record changed. Refresh and try again.');
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
function required(value,max,label){
  if(typeof value!=='string'||!value.trim()||value.trim().length>max)throw invalid('Check '+label+'.');
  return value.trim();
}
function admin(auth){if(!auth?.token.admin)throw denied();}
async function audit(actor,action,target,reason){
  await db.collection('auditLog').doc().create({actor,action,target,reason,timestamp:Timestamp.now()});
}
export async function allowed(actor,communityId,joined=true){
  const [row]=await query('select campus_private.community_access($1,$2,$3) as ok',[actor,communityId,joined]);
  return row.ok;
}
export async function requireCommunity(actor,communityId){
  if(!await allowed(actor,communityId))throw denied();
}
async function scope(id){
  const [row]=await query('select * from campus_private.community_scopes where id=$1 for update',[id]);
  if(!row)throw denied();
  return row;
}
export async function communityCategory(id){
  if(!uuid.test(id))throw invalid('Choose an available community category.');
  await query('select id from campus_private.catalog_items where id=$1 for share',[id]);
  const [row]=await query("select name from campus_private.catalog_availability where id=$1 and kind='category' and domain='community' and available",[id]);
  if(!row)throw invalid('Choose an available community category.');
  return row.name;
}
async function approvedArtwork(actor,id,data,old){
  const result={};
  for(const field of ['imagePath','coverPath']){
    if(!Object.hasOwn(data,field))continue;
    const path=data[field];
    if(path===null || path===old?.[field]){result[field]=path;continue;}
    const prefix=id+'/'+actor+'/';
    if(typeof path!=='string'||!path.startsWith(prefix)||!/^[a-f0-9]{64}\.png$/.test(path.slice(prefix.length)))
      throw invalid('Choose an image for this community.');
    const [object]=await query("select 1 from storage.objects where bucket_id='community-artwork' and name=$1 and owner_id=$2",[path,actor]);
    if(!object)throw invalid('The community image did not finish uploading.');
    await validatePostPng(await readStagedImage(path,'community-artwork'),path);
    result[field]=path;
  }
  return result;
}
export async function saveCommunity({auth,data},editing=false){
  admin(auth);
  const name=required(data.name,100,'community name'),description=required(data.description,1000,'description');
  const rules=required(data.rules,2000,'community rules'),audience=data.audience,privacy=data.privacy;
  if(!['Campus','Department'].includes(audience)||!['General','Private'].includes(privacy))throw invalid('Choose the audience and privacy.');
  const icon=data.icon??'groups';
  if(!['groups','school','code','career','sports','book'].includes(icon) || 'department' in data || 'category' in data)throw invalid('Choose a catalog reference and supported icon.');
  const operation=required(data.operationId,100,'operation');
  const id=editing?required(data.communityId,100,'community'):createHash('sha256').update(auth.uid+':'+operation).digest('hex');
  const departmentId=data.departmentId??null;
  let department='All Departments';
  if(audience==='Department'){
    if(!uuid.test(departmentId))throw invalid('Choose a department.');
    const [d]=await query("select name from campus_private.catalog_availability where id=$1 and kind='department' and available",[departmentId]);
    if(!d)throw invalid('Choose an active department.');
    department=d.name;
  }else if(departmentId!==null)throw invalid('Campus-wide communities have no department restriction.');
  const ref=db.doc('communities/'+id),old=(await ref.get()).data();
  const categoryName=editing&&old?.categoryId===data.categoryId?old.category:await communityCategory(data.categoryId);
  const artwork=await approvedArtwork(auth.uid,id,data,old);
  const fields={name,description,rules,icon,audience,privacy,departmentId,department,category:categoryName,categoryId:data.categoryId,...artwork};
  if(!editing&&old){
    if(['imagePath','coverPath'].some(k=>(old[k]??null)!==(artwork[k]??null)))throw conflict();
    if(!Object.entries(fields).every(([k,v])=>(old[k]??null)===(v??null)))throw conflict();
    return {id};
  }
  const digest=v=>createHash('sha256').update(v.toLowerCase()).digest('hex');
  const key=db.doc('communityNames/'+digest(name));
  const cached=(await key.get()).data();
  if(cached&&cached.communityId!==id)throw new CampusError('already-exists','A community already uses that name.');
  if(!cached)await key.create({communityId:id});
  if(!editing){
    await query('insert into campus_private.community_scopes(id,audience,privacy,category_id,department_id,active) values($1,$2,$3,$4,$5,true)',[id,audience,privacy,data.categoryId,departmentId]);
    await ref.create({...fields,status:'Active',revision:1,createdBy:auth.uid,createdAt:Timestamp.now()});
  }else{
    const s=await scope(id);
    if(!old||s.system_default||Number(s.revision)!==data.revision)throw conflict();
    if(s.privacy!==privacy||s.audience!==audience||s.department_id!==departmentId)
      await query("update campus_private.community_memberships set state='Removed',decided_by=$2,revision=revision+1,changed_at=now() where community_id=$1 and state in ('Joined','Requested','Invited')",[id,auth.uid]);
    await query('update campus_private.community_scopes set audience=$2,privacy=$3,department_id=$4,category_id=$5,revision=revision+1 where id=$1',[id,audience,privacy,departmentId,data.categoryId]);
    if(old.name.toLowerCase()!==name.toLowerCase())await db.doc('communityNames/'+digest(old.name)).delete();
    await ref.update({...fields,revision:data.revision+1,updatedAt:Timestamp.now()});
  }
  await audit(auth.uid,editing?'updateCommunity':'createCommunity',id,editing?'Community edited':'Community created');
  return {id};
}
export const updateCommunity=r=>saveCommunity(r,true);
export async function communityStatus({auth,data}){
  admin(auth);
  const s=await scope(data.communityId),reason=required(data.reason,500,'reason');
  if(s.system_default||Number(s.revision)!==data.revision||!['Archived','Restricted','Removed'].includes(data.status))throw conflict();
  await query('update campus_private.community_scopes set active=false,revision=revision+1 where id=$1',[s.id]);
  await db.doc('communities/'+s.id).update({status:data.status,revision:data.revision+1,updatedAt:Timestamp.now()});
  await audit(auth.uid,data.status,s.id,reason);return {saved:true};
}

async function membership(actor,id,member,action,expected,reason){
  // Serialize admission with academic corrections and account lifecycle changes.
  await query('select uid from campus_private.accounts where uid=$1 for share',[member]);
  const s=await scope(id);
  const [m]=await query('select state,revision from campus_private.community_memberships where community_id=$1 and uid=$2 for update',[id,member]);
  const prior=m?.state??'Absent';
  let state;
  if(action==='join'){
    if(!await allowed(member,id,false))throw denied();
    if(prior==='Joined'||prior==='Requested')return {saved:true,state:prior};
    state=s.privacy==='Private'&&prior!=='Invited'?'Requested':'Joined';
  }else if(action==='leave'){
    if(s.system_default||!['Joined','Invited','Requested'].includes(prior))throw denied();
    state='Left';
  }else{
    if(Number(m?.revision??0)!==expected)throw conflict();
    if(action==='approve'&&prior==='Requested'&&await allowed(member,id,false))state='Joined';
    else if(action==='reject'&&prior==='Requested')state='Rejected';
    else if(action==='remove'&&!s.system_default&&prior==='Joined')state='Removed';
    else if(action==='invite'&&s.privacy==='Private'&&!['Joined','Invited'].includes(prior)&&await allowed(member,id,false))state='Invited';
    else throw conflict();
  }
  const decider=action==='join'&&prior==='Invited'?null:actor===member?null:actor;
  await query(`insert into campus_private.community_memberships(community_id,uid,state,decided_by) values($1,$2,$3,$4)
    on conflict(community_id,uid) do update set state=excluded.state,decided_by=case when $5 then campus_private.community_memberships.decided_by else excluded.decided_by end,revision=campus_private.community_memberships.revision+1,changed_at=now()`,[id,member,state,decider,action==='join'&&prior==='Invited']);
  if(actor!==member)await audit(actor,'communityMembership:'+action,id+':'+member,reason);
  return {saved:true,state};
}
export const joinCommunity=({auth,data})=>{
  if(typeof data.join!=='boolean')throw invalid('Choose a membership action.');
  return membership(auth.uid,data.communityId,auth.uid,data.join?'join':'leave');
};
export async function decideMembership({auth,data}){
  admin(auth);if(!uuid.test(data.memberId))throw invalid('Choose a member.');
  return membership(auth.uid,data.communityId,data.memberId,data.decision,data.revision,required(data.reason,500,'decision reason'));
}
export async function communityInviteCandidates({auth,data}){
  admin(auth);
  const search=required(data.search,100,'member name');
  if(search.length<2)throw invalid('Enter at least two letters.');
  const s=await scope(data.communityId);
  if(!s.active||s.privacy!=='Private')throw denied();
  const candidates=await query(`select a.uid as "memberId",p.data->>'name' as name,
    coalesce(m.revision,0)::int as revision from campus_private.accounts a
    join public.campus_records p on p.collection='accounts' and p.id=a.uid::text
    left join campus_private.community_memberships m on m.uid=a.uid and m.community_id=$1
    where a.status='Active' and a.role in ('Student','Alumni')
      and position(lower($2) in lower(p.data->>'name'))>0
      and (m.state is null or m.state in ('Left','Removed','Rejected'))
      and campus_private.community_access(a.uid,$1,false)
    order by lower(p.data->>'name'),a.uid limit 20`,[s.id,search]);
  return {candidates};
}
export async function communityGovernance({auth}){
  const manager=auth.token.admin===true;
  const memberships=await query(`select m.community_id as "communityId",m.uid as "memberId",m.state,m.revision::int, c.data->>'name' as community,
    a.data->>'name' as member from campus_private.community_memberships m
    join public.campus_records c on c.collection='communities' and c.id=m.community_id
    join public.campus_records a on a.collection='accounts' and a.id=m.uid::text
    where ($2::boolean or (m.uid=$1 and campus_private.community_access($1,m.community_id,false)))
    order by (m.state='Requested') desc,m.changed_at desc limit 100`,[auth.uid,manager]);
  const suggestions=await query(`select id,name,state,purpose,justification,category_id as "categoryId",community_id as "communityId"
    from campus_private.community_suggestions where $2::boolean or proposer=$1 order by created_at desc limit 100`,[auth.uid,manager]);
  return {memberships,suggestions};
}
export async function suggestCommunity({auth,data}){
  const {categoryId,id}=data;
  await communityCategory(categoryId);
  if(!uuid.test(id))throw invalid('Invalid suggestion reference.');
  const fields=[id,auth.uid,required(data.name,100,'proposed name'),categoryId,required(data.purpose,1000,'purpose'),required(data.justification,2000,'justification')];
  const rows=await query(`insert into campus_private.community_suggestions(id,proposer,name,category_id,purpose,justification)
    values($1,$2,$3,$4,$5,$6) on conflict(id) do nothing returning id`,fields);
  if(!rows.length){
    const previous=await query('select id from campus_private.community_suggestions where (id,proposer,name,category_id,purpose,justification)=($1,$2,$3,$4,$5,$6)',fields);
    if(!previous.length)throw conflict();
  }
  return {id};
}
export async function reviewSuggestion({auth,data}){
  admin(auth);const [s]=await query('select * from campus_private.community_suggestions where id=$1 for update',[data.id]);
  if(s?.state!=='Pending')throw conflict();
  const reason=required(data.reason,500,'review reason');let id=null;
  if(data.decision==='approve'){
    if(data.community?.categoryId!==s.category_id)throw invalid('Review the proposed category.');
    ({id}=await saveCommunity({auth,data:{...data.community,operationId:s.id}}));
  }else if(data.decision!=='reject')throw invalid('Choose a review decision.');
  await query('update campus_private.community_suggestions set state=$2,community_id=$3,reviewer=$4,reason=$5,decided_at=now() where id=$1',[s.id,id?'Approved':'Rejected',id,auth.uid,reason]);
  await audit(auth.uid,'communitySuggestion:'+data.decision,s.id,reason);return {saved:true,id};
}
