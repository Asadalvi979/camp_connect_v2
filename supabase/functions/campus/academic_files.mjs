import {createHash,randomUUID} from 'node:crypto';
import {CampusError,db,Timestamp} from './database.mjs';
import {pdfRange,verifiedInterval} from './pdf_range.mjs';
import {academicLimit,academicMime,validateAcademic} from './academic_validation.mjs';

const q=(s,v=[])=>db.accountQuery(s,v);
const uuid=/^[\da-f]{8}-[\da-f]{4}-[\da-f]{4}-[\da-f]{4}-[\da-f]{12}$/i;
const visible=state=>['Published','Under Review'].includes(state);
function requireInput(value,message='Check the resource fields.') { if(!value) throw new CampusError('invalid-argument',message); }
function unavailable(){throw new CampusError('not-found','The resource or its current file is unavailable.');}
function field(value,max) {
  requireInput(typeof value==='string' && value.trim().length>0 && value.trim().length<=max && !/https?:\/\/|\/object\/sign\//i.test(value));
  return value.trim();
}
let loadParsers;
export function configureAcademicValidation(loader){loadParsers=loader;}
function store(key,options={}) {
  const secret=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS')||'{}').default;
  if(!secret) throw new Error('Academic storage unavailable');
  return fetch(Deno.env.get('SUPABASE_URL')+'/storage/v1/object/academic-files'+(key?'/'+key:''),{
    ...options,headers:{apikey:secret,...(secret.startsWith('sb_secret_')?{}:{Authorization:'Bearer '+secret}),...options.headers}});
}
async function bytesFor(row) {
  const response=await store(row.object_key);
  if(!response.ok) {
    await response.body?.cancel();
    if([400,404].includes(response.status)) unavailable();
    throw new CampusError('failed-precondition','File storage is temporarily unavailable.');
  }
  const reader=response.body.getReader(), bytes=new Uint8Array(row.size_bytes); let count=0;
  try {
    while(true){const {value,done}=await reader.read(); if(done) break;
      if(count+value.length>bytes.length) unavailable();
      bytes.set(value,count);count+=value.length;}
  } finally {await reader.cancel();}
  if(count!==bytes.length || createHash('sha256').update(bytes).digest('hex')!==row.digest) unavailable();
  return bytes;
}
function descriptor(data) {
  requireInput(uuid.test(data.operation) && Object.hasOwn(academicMime,data.format) &&
    Number.isInteger(data.size) && data.size>0 && data.size<=academicLimit &&
    typeof data.digest==='string' && /^[a-f0-9]{64}$/.test(data.digest),'Select a supported file of up to 10 MB.');
}
export async function beginAcademicUpload({auth,data}) {
  descriptor(data);
  const key=auth.uid+'/'+randomUUID()+'.'+data.format;
  await q(`insert into campus_private.academic_files(owner_id,epoch,operation,object_key,format,size_bytes,digest)
    values($1,$2,$3,$4,$5,$6,$7) on conflict(operation) do nothing`,
    [auth.uid,auth.epoch,data.operation,key,data.format,data.size,data.digest]);
  const [f]=await q(`select * from campus_private.academic_files where operation=$1 and owner_id=$2 and epoch=$3
    and expires_at>now() and state in ('staged','validated')`,[data.operation,auth.uid,auth.epoch]);
  if(!f || f.digest!==data.digest || f.format!==data.format || f.size_bytes!==data.size)
    throw new CampusError('already-exists','The upload has expired or belongs to another submission.');
  const [object]=await q("select 1 from storage.objects where bucket_id='academic-files' and name=$1 and owner_id=$2",[f.object_key,auth.uid]);
  return {stage:object?null:f.object_key,validated:f.state==='validated'};
}
export async function validateAcademicUpload({auth,data}) {
  requireInput(uuid.test(data.operation));
  const [f]=await q(`select * from campus_private.academic_files where operation=$1 and owner_id=$2 and epoch=$3
    and state in ('staged','validated') and expires_at>now() for update`,[data.operation,auth.uid,auth.epoch]);
  if(!f) unavailable();
  if(f.state==='validated') return {validated:true};
  const [o]=await q("select metadata from storage.objects where bucket_id='academic-files' and name=$1 and owner_id=$2",[f.object_key,auth.uid]);
  if(!o) throw new CampusError('failed-precondition','Upload the selected document first.');
  try {
    await validateAcademic(await bytesFor(f),f.format,o.metadata?.mimetype,await loadParsers(f.format));
  } catch(e) {
    if(!(e instanceof CampusError) || !['invalid-argument','not-found'].includes(e.code)) throw e;
    await q("update campus_private.academic_files set state='rejected' where id=$1",[f.id]);
    return {validated:false};
  }
  await q("update campus_private.academic_files set state='validated' where id=$1",[f.id]);
  return {validated:true};
}
export const resourceFields=['title','description','departmentId','programId','semesterId','offeringId','categoryId','academicSession',
  'sharingConfirmed','format','size','digest','editId','expectedRevision','keepVersion'];
export async function publishAcademic({auth,data},op) {
  const title=field(data.title,120), description=field(data.description,1200);
  const academicSession=data.academicSession?field(data.academicSession,30):'';
  requireInput(data.sharingConfirmed===true,'Confirm permission to share this file.');
  const ids=['departmentId','programId','semesterId','offeringId','categoryId'].map(k=>data[k]);
  requireInput(ids.every(x=>typeof x==='string' && uuid.test(x)));
  const [labels]=await q(`select d.name as department,p.name as program,s.ordinal as semester,c.name as course,
    c.id as "courseId",k.name as type from campus_private.catalog_availability d
    join campus_private.catalog_availability p on p.parent_id=d.id and p.kind='program' and p.available
    join campus_private.catalog_availability s on s.parent_id=p.id and s.kind='semester' and s.available
    join campus_private.catalog_availability o on o.parent_id=s.id and o.kind='offering' and o.available
    join campus_private.catalog_availability c on c.id=o.course_id and c.kind='course' and c.available
    join campus_private.catalog_availability k on k.id=$5 and k.kind='category' and k.domain='resource' and k.available
    where d.id=$1 and d.kind='department' and d.available and p.id=$2 and s.id=$3 and o.id=$4`,ids);
  requireInput(labels,'Choose an active resource category and a course offered in the selected semester.');
  const entity=data.editId??op;
  requireInput(typeof entity==='string' && /^[\w-]{1,128}$/.test(entity));
  const ref=db.doc('resources/'+entity), existing=(await ref.get()).data();
  const [prior]=await q('select * from campus_private.academic_resources where id=$1 for update',[entity]);
  if(data.editId) {
    const owner=prior?.owner_id??existing?.authorId;
    if(owner!==auth.uid || !visible(prior?.status??existing?.status)) throw new CampusError('permission-denied','Only the author can edit an available managed resource.');
    if((prior?.revision??existing?.revision??0)!==data.expectedRevision) throw new CampusError('invalid-argument','A newer revision exists. Reopen the latest resource.');
  } else if(existing || prior) throw new CampusError('already-exists','Resource already exists.');
  let f;
  if(data.keepVersion) {
    requireInput(prior && prior.current_file===data.keepVersion);
    [f]=await q("select * from campus_private.academic_files where id=$1 and owner_id=$2 and state='attached'",[prior.current_file,auth.uid]);
  } else {
    descriptor({...data,operation:op});
    [f]=await q(`select * from campus_private.academic_files where operation=$1 and owner_id=$2 and epoch=$3
      and digest=$4 and size_bytes=$5 and format=$6 and state='validated' and expires_at>now() for update`,
      [op,auth.uid,auth.epoch,data.digest,data.size,data.format]);
  }
  if(!f) throw new CampusError('failed-precondition','A validated file owned by this submission is required.');
  if(!data.keepVersion) {
    await q("update campus_private.academic_files set state='attached' where id=$1",[f.id]);
    if(prior) await q("update campus_private.academic_files set state='retired' where id=$1",[prior.current_file]);
  }
  const [r]=await q(`insert into campus_private.academic_resources
    (id,owner_id,current_file,department_id,program_id,semester_id,offering_id,category_id,title,description,academic_year,sharing_confirmed,status)
    values($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,true,'Published')
    on conflict(id) do update set current_file=excluded.current_file,category_id=excluded.category_id,
    department_id=excluded.department_id,program_id=excluded.program_id,semester_id=excluded.semester_id,
    offering_id=excluded.offering_id,title=excluded.title,description=excluded.description,academic_year=excluded.academic_year,
    revision=academic_resources.revision+1,updated_at=now() returning revision,status`,
    [entity,auth.uid,f.id,...ids,title,description,academicSession]);
  const author=(await db.doc('accounts/'+auth.uid).get()).data();
  await ref.set({title,description,departmentId:ids[0],programId:ids[1],semesterId:ids[2],offeringId:ids[3],
    categoryId:ids[4],...labels,subject:labels.course,academicSession,revision:r.revision,status:r.status,
    authorId:auth.uid,authorName:author.name,authorCategory:author.category,createdAt:existing?.createdAt??Timestamp.now(),updatedAt:Timestamp.now(),
    format:f.format,bytes:f.size_bytes,sha256:f.digest,version:f.id,fileAvailable:true});
  return entity;
}
async function currentFile(data) {
  requireInput(typeof data.id==='string' && data.id.length<=128 && uuid.test(data.version) &&
    ['preview','download','open'].includes(data.purpose));
  const [f]=await q(`select f.* from campus_private.academic_resources r join campus_private.academic_files f
    on (f.id,f.owner_id)=(r.current_file,r.owner_id) where r.id=$1 and f.id=$2 and r.status in ('Published','Under Review')
    and f.state='attached'`,[data.id,data.version]);
  if(!f || (data.purpose==='preview' && f.format!=='pdf')) unavailable();
  return f;
}
export async function academicDelivery({data}) {return bytesFor(await currentFile(data));}
export async function academicPdfPreview({data}) {
  requireInput(data.purpose === 'preview');
  const file = await currentFile(data);
  const size = Number(file.size_bytes);
  requireInput(Number.isSafeInteger(size) && size > 0 && size <= academicLimit);
  const tag = '"sha256-' + file.digest + '"';
  const range = pdfRange(data.ifRange === null || data.ifRange === tag ? data.range : null, size);
  const headers = {'Accept-Ranges': 'bytes', 'Cache-Control': 'private, no-store',
    'Content-Type': 'application/pdf', 'X-Content-Type-Options': 'nosniff', ETag: tag};
  if (range.status === 416) {
    return {status: 416, headers: {...headers, 'Content-Range': 'bytes */' + size, 'Content-Length': '0'}, bytes: null};
  }
  const response = await store(file.object_key, {redirect: 'error'});
  const bytes = await verifiedInterval(response, size, file.digest, range.start, range.end, createHash('sha256'));
  if (range.status === 206) headers['Content-Range'] = 'bytes ' + range.start + '-' + range.end + '/' + size;
  headers['Content-Length'] = String(bytes.byteLength);
  return {status: range.status, headers, bytes};
}
export async function academicFileAccess({data}) {
  const file=await currentFile(data);
  const [object]=await q("select 1 from storage.objects where bucket_id='academic-files' and name=$1",[file.object_key]);
  if(!object) unavailable();
  return {digest:file.digest,size:file.size_bytes};
}
export async function cleanupAcademic() {
  const rows=await q(`select o.name from storage.objects o left join campus_private.academic_files f on f.object_key=o.name
    where o.bucket_id='academic-files' and (f.state='rejected' or
    (f.state in ('staged','validated') and f.expires_at<now()-interval '1 hour') or
    (f.id is null and o.created_at<now()-interval '2 days')) order by o.created_at limit 32`);
  if(!rows.length) return;
  const res=await store('',{method:'DELETE',headers:{'Content-Type':'application/json'},body:JSON.stringify({prefixes:rows.map(r=>r.name)})});
  if(!res.ok) throw new Error('Academic cleanup deferred');
}
export async function resourceLibrary({auth,data}) {
  const term=typeof data.term==='string'?data.term.trim():'';
  const ascending=data.sort==='oldest';
  requireInput(term.length<=100 && (!data.sort || ['newest','oldest'].includes(data.sort)));
  const args=[auth.uid,term]; const terms=["r.collection='resources'","r.data->>'status' in ('Published','Under Review')",
    "strpos(lower(concat_ws(' ',r.data->>'title',r.data->>'subject',r.data->>'description',r.data->>'department')),lower($2))>0"];
  if(data.scope==='My uploads')terms.push("r.data->>'authorId'=$1::text");
  if(data.scope==='Saved resources')terms.push("exists(select from public.campus_records b where b.collection='accounts/'||$1::text||'/savedResources' and b.id=r.id)");
  for(const key of ['departmentId','programId','semesterId','offeringId','categoryId']) if(data[key]){
    requireInput(uuid.test(data[key]));terms.push("r.data->>'"+key+"'=$"+args.push(data[key]));
  }
  const stamp="case when r.data->>'createdAt' ~ '^[0-9]{1,16}$' then (r.data->>'createdAt')::bigint else 0 end";
  if(data.cursor) {
    const {time,id}=data.cursor; requireInput(Number.isSafeInteger(time) && typeof id==='string' && id.length<=128);
    const ti=args.push(time),ix=args.push(id);
    terms.push('('+stamp+',r.id) '+(ascending?'>':'<')+' ($'+ti+'::bigint,$'+ix+')');
  }
  const dir=ascending?'asc':'desc';
  const rows=await q(`select r.id,r.data,(${stamp})::text as time,exists(select from public.campus_records b
    where b.collection='accounts/'||$1::text||'/savedResources' and b.id=r.id) as saved
    from public.campus_records r where ${terms.join(' and ')} order by ${stamp} ${dir},r.id ${dir} limit 21`,args);
  const page=rows.slice(0,20),last=page.at(-1);
  return {items:page.map(r=>({...r.data,id:r.id,saved:r.saved})),cursor:rows.length>20?{time:Number(last.time),id:last.id}:null};
}
