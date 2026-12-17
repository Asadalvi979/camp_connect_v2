import {createHash,randomUUID} from 'node:crypto';
import {Buffer} from 'node:buffer';
import {CampusError,db} from './database.mjs';
import {workspaceAccess} from './projects.mjs';
import {validatePostPng} from './community_media.mjs';
import {validateAcademic} from './academic_validation.mjs';

const q=(sql,args=[])=>db.accountQuery(sql,args);
const mime={pdf:'application/pdf',jpg:'image/jpeg',png:'image/png'};
const validId=v=>typeof v==='string' && /^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i.test(v);
const invalid=()=>{throw new CampusError('invalid-argument','Choose one valid PDF, JPEG or PNG up to 5 MB.');};
const unavailable=()=>{throw new CampusError('not-found','This project attachment is unavailable.');};
let pdfParser;
export function configureProjectFiles(loadPdf){pdfParser=loadPdf;}
function store(key,options={}) {
  const secret=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')||JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS')||'{}').default;
  if(!secret) throw Error('Project storage unavailable');
  return fetch(Deno.env.get('SUPABASE_URL')+'/storage/v1/object/project-workspace'+(key?'/'+key:''),{...options,redirect:'error',signal:AbortSignal.timeout(15000),
    headers:{apikey:secret,...(secret.startsWith('sb_secret_')?{}:{Authorization:'Bearer '+secret}),...options.headers}});
}
async function bytes(row) {
  const res=await store(row.object_key);
  if(!res.ok) {await res.body?.cancel();if([400,404].includes(res.status)) unavailable();throw Error('Project storage unavailable');}
  const b=Buffer.alloc(row.size_bytes), reader=res.body.getReader();
  let offset=0;
  try {for(;;){const {done,value}=await reader.read();if(done)break;if(offset+value.length>b.length)invalid();b.set(value,offset);offset+=value.length;}}
  finally {await reader.cancel();}
  if(offset!==b.length || createHash('sha256').update(b).digest('hex')!==row.digest) invalid();
  return b;
}
// Walk segment lengths and scan boundaries, including progressive scans.
// Reject truncation, trailing payloads and invalid frame dimensions.
export function validateJpeg(b) {
  if(b.length<4 || b.readUInt16BE(0)!==0xffd8) invalid();
  let at=2,frame=false,scan=false;
  while(at<b.length) {
    if(b[at++]!==255) invalid();
    while(b[at]===255) at++;
    const marker=b[at++];
    if(marker===217) {if(frame&&scan&&at===b.length)return;invalid();}
    if(!marker||marker===216||marker>=208&&marker<=215||at+2>b.length) invalid();
    const size=b.readUInt16BE(at);
    if(size<2||at+size>b.length) invalid();
    if([192,193,194].includes(marker)) {
      if(frame||size<11||!b.readUInt16BE(at+3)||!b.readUInt16BE(at+5)||size!==8+3*b[at+7])invalid();
      frame=true;
    }
    if(marker!==218){at+=size;continue;}
    if(!frame||size<8||size!==6+2*b[at+2])invalid();
    scan=true;at+=size;
    for(;;){at=b.indexOf(255,at);if(at<0||at+1>=b.length)invalid();
      if(b[at+1]===255){at++;continue;}
      if(b[at+1]===0||b[at+1]>=208&&b[at+1]<=215){at+=2;continue;}break;}
  }
  invalid();
}
export async function stageProjectFile({auth,data}) {
  const p=await workspaceAccess(auth,data.id,true);
  if(!Object.hasOwn(mime,data.format)||!Number.isSafeInteger(data.size)||data.size<1||data.size>5000000||!/^[0-9a-f]{64}$/.test(data.digest??''))invalid();
  const upload=randomUUID(),key=auth.uid+'/'+upload+'/'+data.digest+'.'+data.format;
  await q('insert into campus_private.project_uploads(id,project_id,sender,object_key,mime,size_bytes,digest) values($1,$2,$3,$4,$5,$6,$7)',
    [upload,p.id,auth.uid,key,mime[data.format],data.size,data.digest]);
  return {uploadId:upload,path:key};
}
export async function bindProjectFile(auth,pid,mid,upload) {
  if(!validId(upload))invalid();
  const [u]=await q(`select u.* from campus_private.project_uploads u join storage.objects o on o.bucket_id='project-workspace' and o.name=u.object_key and o.owner_id=$2::text
    where u.id=$1 and u.sender::text=$2 and u.project_id=$3 and u.created_at>now()-interval '1 hour' and not exists(select from campus_private.project_attachments a where a.upload_id=u.id)
    for update of u`,[upload,auth.uid,pid]);
  if(!u)unavailable();
  const b=await bytes(u);
  if(u.mime===mime.png) await validatePostPng(b,u.object_key);
  else if(u.mime===mime.jpg) validateJpeg(b);
  else await validateAcademic(b,'pdf',mime.pdf,{pdf:await pdfParser()});
  await q('insert into campus_private.project_attachments(project_id,message_id,object_key,mime,size_bytes,sha256,upload_id) values($1,$2,$3,$4,$5,$6,$7)',[pid,mid,u.object_key,u.mime,u.size_bytes,u.digest,u.id]);
}
export async function projectFileDelivery({auth,data}) {
  await workspaceAccess(auth,data.id);
  const [file]=await q('select object_key,size_bytes,sha256 as digest from campus_private.project_attachments where project_id=$1 and message_id=$2',[data.id,data.messageId]);
  if(!file)unavailable();
  return bytes(file);
}
export async function cleanupProjectFiles() {
  const expired=await q(`select u.object_key from campus_private.project_uploads u where u.created_at<now()-interval '2 days' and not exists
    (select from campus_private.project_attachments f where f.upload_id=u.id) order by u.created_at limit 50`);
  if(!expired.length)return;
  const paths=expired.map(f=>f.object_key);
  const res=await store('',{method:'DELETE',headers:{'Content-Type':'application/json'},body:JSON.stringify({prefixes:paths})});
  await res.body?.cancel();
  if(!res.ok)throw Error('Project storage cleanup deferred');
  await q('delete from campus_private.project_uploads where object_key in (select jsonb_array_elements_text($1::text::jsonb)) and not exists(select from campus_private.project_attachments f where f.upload_id=project_uploads.id)',[JSON.stringify(paths)]);
}
