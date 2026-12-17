import {CampusError, db} from './database.mjs';
import {notifyEvent} from './notifications.mjs';

const query = (sql, values) => db.accountQuery(sql, values);
const fail = (code, message) => { throw new CampusError(code, message); };
const invalid = message => fail('invalid-argument', message);
export const mentorshipFields = ['mentorId','categoryId','subject','purpose','guidance'];
const uuid = value => typeof value === 'string' && /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(value);
function numericSetting(key, fallback, min) {
  const raw = globalThis.Deno?.env.get(key);
  const value = raw == null || raw === '' ? fallback : Number(raw);
  if (!Number.isSafeInteger(value) || value < min) throw Error('Invalid mentorship configuration');
  return value;
}
const pendingLimit = numericSetting('MENTORSHIP_PENDING_LIMIT',3,1);
const cooldownDays = numericSetting('MENTORSHIP_COOLDOWN_DAYS',3,0);
const capMessage = `You can have ${pendingLimit} pending requests. Resolve one before sending another.`;
const cooldownMessage = `You can request this mentor again ${cooldownDays} days after rejection.`;
function required(value,max) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length>max) invalid('Check the required mentorship fields and their length.');
  return value.trim();
}
async function eligibility(student,mentor) {
  const rows = await query('select uid,role,status from campus_private.accounts where uid in ($1,$2) order by uid for share',[student,mentor]);
  if (!rows.some(r=>r.uid===student && r.role==='Student' && r.status==='Active') ||
      !rows.some(r=>r.uid===mentor && r.role==='Alumni' && r.status==='Active'))
    fail('permission-denied','These accounts are ineligible for mentorship.');
}
async function blocked(student,mentor) {
  return (await query('select from campus_private.direct_access where viewer=$1 and peer=$2 and blocked',[student,mentor])).length>0;
}
export async function mentorshipGrant(first, second) {
  const rows = await query(`select 1 from campus_private.mentorships where
    ((student=$1 and mentor=$2) or (student=$2 and mentor=$1)) and state in ('Accepted','Completed','Ended') limit 1`,[first,second]);
  return rows.length===1;
}
export async function setMentorshipAvailability({auth,data}) {
  if (typeof data.available!=='boolean' || Object.keys(data).some(k=>!['available','topics'].includes(k))) invalid('Review your mentorship preferences.');
  const [account] = await query('select role from campus_private.accounts where uid=$1 for update',[auth.uid]);
  if(account?.role!=='Alumni') fail('permission-denied','Only Alumni can change availability.');
  if (data.topics!==undefined) {
    if(!Array.isArray(data.topics) || !data.topics.every(uuid)) invalid('Choose managed mentorship categories.');
    const ids=[...new Set(data.topics)];
    const topics=await query("select id from campus_private.catalog_availability where id in (select jsonb_array_elements_text($1::text::jsonb)::uuid) and domain='mentorship' and available",[JSON.stringify(ids)]);
    if(topics.length!==ids.length) invalid('Choose active mentorship categories.');
    await query('delete from campus_private.mentor_topics where mentor=$1',[auth.uid]);
    for(const {id} of topics) await query('insert into campus_private.mentor_topics values($1,$2)',[auth.uid,id]);
  }
  await db.doc('accounts/'+auth.uid).update({mentorshipAvailable:data.available});
  await query("select realtime.send('{}'::jsonb,'changed','campus-members',true)");
  return {saved:true};
}
export async function listMentors({auth,data}) {
  const {term='',cursor=null,department=null,program=null,categoryId=null,availableOnly=false,mentorId=null,limit=25}=data;
  if(typeof term!=='string'||term.length>100||typeof availableOnly!=='boolean'||!Number.isInteger(limit)||limit<1||limit>50 ||
      [cursor,department,program,categoryId,mentorId].some(v=>v!==null&&!uuid(v))) invalid('Check the directory filters.');
  const rows=await query(`select a.uid as id, p.data as profile, coalesce((own.data->>'mentorshipAvailable')::boolean,true) as available,
    coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'name',c.name,'kind','category') order by c.name,c.id)
      from campus_private.mentor_topics t join campus_private.catalog_availability c on c.id=t.category_id and c.available where t.mentor=a.uid),'[]') as topics,
    viewer.role='Student' as student, pair.id as "relationshipId", pair.state as "relationshipState",
    exists(select from campus_private.mentorships r where r.student=viewer.uid and r.mentor=a.uid
      and r.state='Rejected' and r.changed_ms>$10::bigint) as cooling,
    (select count(*) from campus_private.mentorships m where m.student=$1 and m.state='Pending') >= $11 as capped
    from campus_private.accounts a join public.campus_records p on p.collection='profiles' and p.id=a.uid::text
    join public.campus_records own on own.collection='accounts' and own.id=p.id
    join campus_private.accounts viewer on viewer.uid=$1 and viewer.status='Active' and viewer.role in ('Student','Alumni')
    left join campus_private.mentorships pair on pair.student=viewer.uid and pair.mentor=a.uid and pair.state in ('Pending','Accepted')
    left join campus_private.academic_assignments x on x.uid=a.uid
    where a.role='Alumni' and a.status='Active' and ($2::uuid is null or a.uid>$2) and ($3::uuid is null or x.department_id=$3)
      and ($4::uuid is null or x.program_id=$4) and ($5::uuid is null or exists(select from campus_private.mentor_topics t
        join campus_private.catalog_availability c on c.id=t.category_id and c.available where t.mentor=a.uid and t.category_id=$5))
      and (not $6::boolean or coalesce((own.data->>'mentorshipAvailable')::boolean,true))
      and ($7::uuid is null or a.uid=$7)
      and position(lower($8) in lower(concat_ws(' ',p.data->>'name',p.data->>'skills',p.data->>'company',p.data->>'industry',p.data->>'jobTitle',p.data->>'graduationYear')))>0
      and not exists(select from campus_private.direct_access b where b.viewer=viewer.uid and b.peer=a.uid and b.blocked)
    order by a.uid limit $9`,[auth.uid,cursor,department,program,categoryId,availableOnly,mentorId,term.trim(),limit,Date.now()-cooldownDays*86400000,pendingLimit]);
  const mentors=rows.map(({id,profile,topics,available,student,relationshipId,relationshipState,cooling,capped})=>({id,category:'Alumni',topics,available,
    canRequest:available&&student&&!relationshipId&&!cooling&&!capped,
    ...(relationshipId?{relationshipId,relationshipState}:{}),
    ...(student&&available&&!relationshipId&&cooling?{requestRestriction:'cooldown',restrictionMessage:cooldownMessage}:
      student&&available&&!relationshipId&&capped?{requestRestriction:'pendingLimit',restrictionMessage:capMessage}:{}),
    ...Object.fromEntries(['name','department','degree','skills','industry','company','jobTitle','graduationYear','bio'].map(k=>[k,profile[k]??'']))}));
  return {mentors,cursor:rows.length===limit?rows.at(-1).id:null};
}
async function recordEvent(row,actor,reason) {
  const at=Number(row.changed_ms);
  await query('insert into campus_private.mentorship_history(mentorship_id,revision,actor,state,at_ms,reason) values($1,$2,$3,$4,$5,$6)',
    [row.id,row.revision,actor,row.state,at,reason]);
  const history=await query('select actor,state,at_ms::float8 as at,reason from campus_private.mentorship_history where mentorship_id=$1 order by revision',[row.id]);
  const [student,mentor]=await db.getAll(db.doc('accounts/'+row.student),db.doc('accounts/'+row.mentor));
  const [category]=await query('select name from campus_private.catalog_items where id=$1',[row.category_id]);
  await db.runTransaction(async tx=>{
    tx.set(db.doc('mentorshipRequests/'+row.id),{requesterId:row.student,mentorId:row.mentor,requesterName:student.data().name,mentorName:mentor.data().name,
      categoryId:row.category_id,categoryName:category?.name??null,subject:row.subject,purpose:row.purpose,guidance:row.guidance,
      revision:row.revision,status:row.state,createdAt:Number(row.created_ms),updatedAt:at,history,historical:!!row.legacy_id,
      conversationAuthorized:['Accepted','Completed','Ended'].includes(row.state)});
    notifyEvent(tx,actor===row.student?row.mentor:row.student,actor,'mentorship',row.id,
      row.state==='Pending'?'New mentorship request':'Mentorship '+row.state.toLowerCase(),'Open Mentorship to review the update.');
  });
  return {id:row.id,saved:true};
}
export async function requestMentorship({auth,data}) {
  const {mentorId,categoryId}=data;
  if(Object.keys(data).some(k=>!mentorshipFields.includes(k))||!uuid(mentorId)||!uuid(categoryId)||mentorId===auth.uid) invalid('Choose an eligible mentor and category.');
  const fields=[required(data.subject,200),required(data.purpose,2000),required(data.guidance,2000)];
  await eligibility(auth.uid,mentorId);
  if(await blocked(auth.uid,mentorId)) fail('permission-denied','This mentorship is unavailable.');
  const mentor=(await db.doc('accounts/'+mentorId).get()).data();
  if(mentor?.mentorshipAvailable===false) fail('failed-precondition','This mentor is unavailable for new requests.');
  const [category]=await query("select campus_private.category_available($1,'mentorship') as ok",[categoryId]);
  if(!category.ok) invalid('Choose an active mentorship category.');
  const [limits]=await query(`select count(*) filter(where state='Pending')::int as pending,
    count(*) filter(where mentor=$2 and state in ('Pending','Accepted'))::int as pair,
    max(changed_ms) filter(where mentor=$2 and state='Rejected') as rejected from campus_private.mentorships where student=$1`,[auth.uid,mentorId]);
  if(limits.pair) fail('already-exists','You already have a pending or active mentorship with this mentor.');
  if(limits.rejected && Date.now()-Number(limits.rejected)<cooldownDays*86400000) fail('failed-precondition',cooldownMessage);
  if(limits.pending>=pendingLimit) fail('resource-exhausted',capMessage);
  const [row]=await query(`insert into campus_private.mentorships(student,mentor,category_id,subject,purpose,guidance,state,created_ms,changed_ms)
    values($1,$2,$3,$4,$5,$6,'Pending',$7,$7) returning *`,[auth.uid,mentorId,categoryId,...fields,Date.now()]);
  return recordEvent(row,auth.uid,null);
}
const transitions={accept:['Pending','Accepted','mentor'],reject:['Pending','Rejected','mentor'],cancel:['Pending','Cancelled','student'],
  complete:['Accepted','Completed'],end:['Accepted','Ended']};
export async function respondMentorship({auth,data}) {
  const {id,action,revision}=data;
  if(typeof id!=='string'||id.length>128||!Object.hasOwn(transitions,action)||!Number.isSafeInteger(revision)||revision<1||
      Object.keys(data).some(k=>!['id','action','revision','reason'].includes(k))) invalid('Refresh the request and review the action.');
  const reason=data.reason==null?null:required(data.reason,500);
  const [row]=await query('select * from campus_private.mentorships where id=$1 and $2 in (student,mentor) for update',[id,auth.uid]);
  const [from,to,role]=transitions[action];
  if(!row || (role && row[role]!==auth.uid)) fail('permission-denied','This action is unavailable.');
  await eligibility(row.student,row.mentor);
  if(row.state!==from || row.revision!==revision) fail('failed-precondition','This request changed. Review its current status.');
  if(action==='accept' && await blocked(row.student,row.mentor)) fail('permission-denied','This mentorship is unavailable.');
  const [next]=await query(`update campus_private.mentorships set state=$2,revision=revision+1,changed_ms=greatest(changed_ms,$3),
    accepted_ms=case when $2='Accepted' then greatest(changed_ms,$3) else accepted_ms end where id=$1 returning *`,[id,to,Date.now()]);
  return recordEvent(next,auth.uid,reason);
}

export async function mentorshipWorkspace({auth,data}) {
  const groups={Pending:['Pending'],Active:['Accepted'],Completed:['Completed'],History:['Rejected','Cancelled','Ended']};
  const {group='Pending',limit=25,afterId=null,afterStamp=null}=data;
  if(!Object.hasOwn(groups,group)||!Number.isInteger(limit)||limit<1||limit>50||
    (afterId!==null && (typeof afterId!=='string'||!Number.isSafeInteger(afterStamp)))) invalid('Invalid mentorship page.');
  const rows=await query(`select m.id,r.data->>'mentorName' as "mentorName",r.data->>'requesterName' as "requesterName",
    m.student as "requesterId",m.state as status,m.subject,c.name as category,m.changed_ms::float8 as stamp
    from campus_private.mentorships m join public.campus_records r on r.collection='mentorshipRequests' and r.id=m.id
    left join campus_private.catalog_items c on c.id=m.category_id
    where $1 in (m.student,m.mentor) and m.state in (select jsonb_array_elements_text($2::text::jsonb))
    and ($3::text is null or (m.changed_ms,m.id)<($4::bigint,$3::text)) order by m.changed_ms desc,m.id desc limit $5`,
    [auth.uid,JSON.stringify(groups[group]),afterId,afterStamp,limit]);
  return {rows};
}
export async function mentorshipSummary({auth}) {
  const [counts]=await query(`select count(*) filter(where state='Pending')::int as pending,
    count(*) filter(where state='Accepted')::int as active from campus_private.mentorships where $1 in (student,mentor)`,[auth.uid]);
  return counts;
}
export async function mentorshipContact({auth,data}) {
  if(!uuid(data.peerId)) invalid('Select a member.');
  const [peer]=await query("select uid from campus_private.accounts where uid=$1 and status='Active' and role in ('Student','Alumni')",[data.peerId]);
  return {allowed:!!peer && await mentorshipGrant(auth.uid,data.peerId) && !await blocked(auth.uid,data.peerId)};
}
