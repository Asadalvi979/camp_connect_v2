import {createHash,randomUUID} from 'node:crypto';
import {Buffer} from 'node:buffer';
import {academicMime,validateAcademic} from './academic_validation.mjs';
import {validateJpeg} from './project_files.mjs';
import {validatePostPng} from './community_media.mjs';
import {pdfRange,verifiedInterval} from './pdf_range.mjs';
import {query,access,identifier,uuid,fail,fields} from './direct_access.mjs';

const mime={...academicMime,png:'image/png',jpeg:'image/jpeg',jpg:'image/jpeg'};
let parsers;
export function configureDirectFiles(loader){parsers=loader;}
function store(path,options={}){
  const secret=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')||JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS')||'{}').default;
  if(!secret)throw Error('Private file storage unavailable');
  return fetch(Deno.env.get('SUPABASE_URL')+'/storage/v1/object/direct-files'+(path?'/'+path:''),{
    ...options,redirect:'error',signal:AbortSignal.timeout(15000),
    headers:{apikey:secret,...(secret.startsWith('sb_secret_')?{}:{Authorization:'Bearer '+secret}),...options.headers}});
}
export async function stageDirectFile({auth,data}){
  fields(data,['id','filename','size','digest']);
  await access(auth,data.id,{send:true,write:true});
  const name=data.filename,format=typeof name==='string'?name.split('.').pop().toLowerCase():'';
  if(typeof name!=='string'||name.length>180||name.length<=format.length+1||/[\\/\x00-\x1f]/.test(name)||!Object.hasOwn(mime,format)||
    !Number.isInteger(data.size)||data.size<1||data.size>2000000||!/^[a-f0-9]{64}$/.test(data.digest??''))
    fail('invalid-argument','Choose a valid image, PDF or Office document up to 2 MB.');
  const id=randomUUID(),path=auth.uid+'/'+id;
  await query('insert into campus_private.direct_files(id,pair,sender,object_key,filename,format,size_bytes,digest) values($1,$2,$3,$4,$5,$6,$7,$8)',
    [id,data.id,auth.uid,path,name,format,data.size,data.digest]);
  return {id,path,mime:mime[format]};
}
async function verified(file,start=0,end=file.size_bytes-1){
  const response=await store(file.object_key);
  if(!response.ok){await response.body?.cancel();if([400,404].includes(response.status))fail('not-found','Attachment unavailable.');throw Error('Private storage unavailable');}
  return verifiedInterval(response,file.size_bytes,file.digest,start,end,createHash('sha256'));
}
export async function bindDirectFiles(auth,pair,message,ids){
  let total=0;
  for(const [slot,id] of ids.entries()){
    const [f]=await query(`select f.*,o.metadata from campus_private.direct_files f join storage.objects o
      on o.bucket_id='direct-files' and o.name=f.object_key and o.owner_id=f.sender::text
      where f.id=$1 and f.pair=$2 and f.sender=$3 and f.message_id is null and not f.reclaiming and f.created_at>clock_timestamp()-interval '24 hours' for update of f`,[id,pair,auth.uid]);
    if(!f)fail('failed-precondition','Select and upload the attachment again.');
    total+=f.size_bytes;
    if(total>25000000||f.metadata?.mimetype!==mime[f.format])fail('invalid-argument','Check attachment size and file type.');
    const bytes=Buffer.from(await verified(f));
    try{
      if(f.format==='png')await validatePostPng(bytes,'direct/'+f.digest+'.png');
      else if(['jpg','jpeg'].includes(f.format))validateJpeg(bytes);
      else await validateAcademic(bytes,f.format,mime[f.format],await parsers(f.format));
    }catch{fail('invalid-argument','This attachment could not be validated.');}
    await query('update campus_private.direct_files set message_id=$2,slot=$3 where id=$1',[id,message,slot]);
  }
}
async function current({auth,data}){
  const a=await access(auth,data.id,{history:true});
  if(!uuid(data.fileId))fail('invalid-argument','Invalid file.');
  const [f]=await query(`select f.* from campus_private.direct_files f join campus_private.direct_messages m on (m.pair,m.id)=(f.pair,f.message_id)
    where f.id=$1 and f.pair=$2 and f.message_id=$3 and not m.removed and not exists(select from campus_private.direct_hides h where h.pair=m.pair and h.id=m.id and h.viewer=$4)`,
    [data.fileId,a.id,identifier(data.messageId),auth.uid]);
  if(!f)fail('not-found','Attachment unavailable.');
  return f;
}
export async function directFileAccess(r){
  const f=await current(r);
  return {digest:f.digest,size:f.size_bytes,format:f.format};
}
export async function directFileDelivery(r){return verified(await current(r));}
export async function directPdfPreview(r){
  const f=await current(r);if(f.format!=='pdf')fail('not-found','PDF unavailable.');
  const etag='"sha256-'+f.digest+'"',range=pdfRange(r.data.ifRange&&r.data.ifRange!==etag?null:r.data.range,f.size_bytes);
  const headers={'Content-Type':'application/pdf','Accept-Ranges':'bytes','ETag':etag,'X-Content-Type-Options':'nosniff'};
  if(range.status===416)return {status:416,bytes:null,headers:{...headers,'Content-Range':'bytes */'+f.size_bytes,'Content-Length':'0'}};
  const bytes=await verified(f,range.start,range.end);
  if(range.status===206)headers['Content-Range']='bytes '+range.start+'-'+range.end+'/'+f.size_bytes;
  return {status:range.status,bytes,headers:{...headers,'Content-Length':String(bytes.length)}};
}
export async function cleanupDirectFiles(){
  const rows=await query(`with expired as (select id from campus_private.direct_files where message_id is null and
    created_at<=clock_timestamp()-interval '24 hours' order by created_at limit 50 for update skip locked)
    update campus_private.direct_files f set reclaiming=true from expired where f.id=expired.id returning f.id,f.object_key`);
  if(!rows.length)return;
  const res=await store('',{method:'DELETE',headers:{'Content-Type':'application/json'},body:JSON.stringify({prefixes:rows.map(r=>r.object_key)})});
  await res.body?.cancel();if(!res.ok)throw Error('Attachment cleanup deferred');
  await query("delete from campus_private.direct_files where message_id is null and id::text in (select jsonb_array_elements_text($1::text::jsonb))",[JSON.stringify(rows.map(r=>r.id))]);
}
