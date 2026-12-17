import assert from 'node:assert/strict';
import {createHash,randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import {PDFDocument} from 'pdf-lib';
import {samplePdf} from './academic-fixtures.mjs';

export function rangeClient(cfg) {
  return (actor, file, range, extra = {}) => {
    const url = new URL('/functions/v1/campus/academic-preview', cfg.API_URL);
    url.search = new URLSearchParams(file);
    return fetch(url,{redirect:'error',signal:AbortSignal.timeout(90000),headers:{
      apikey:cfg.PUBLISHABLE_KEY,...(actor ? {authorization:'Bearer '+actor.token} : {}),
      ...(range ? {Range:range} : {}),...extra}});
  };
}
export async function protocol(get, peer, preview, source) {
  assert.equal(source.length,8192);
  for (const [field,status,start,end] of [
    ['bytes=0-15',206,0,15],['bytes=100-199',206,100,199],['bytes=0-0',206,0,0],
    ['bytes=8000-',206,8000,8191],['bytes=-64',206,8128,8191],['bytes=8188-99999',206,8188,8191],
    ['bytes=8192-9000',416],['bytes=-0',416],['bytes=999999999999999999999-',416],
    [null,200],['pages=0-1',200],['bytes=7-3',200],['bytes=0-4,8-9',200],
    ['bytes=x-',200],['bytes='+'1'.repeat(513)+'-',200]]) {
    const r=await get(peer,preview,field);
    console.log('OBSERVED range',field?.length>60?'overlong':field??'absent','HTTP',r.status,'length',r.headers.get('content-length'),'content-range',r.headers.get('content-range'));
    assert.equal(r.status,status); assert.equal(r.headers.get('content-type'),'application/pdf');
    assert.equal(r.headers.get('accept-ranges'),'bytes');assert.match(r.headers.get('cache-control'),/private, no-store/);
    assert.equal(r.headers.get('content-range'),status===206?'bytes '+start+'-'+end+'/8192':status===416?'bytes */8192':null);
    const expected=status===206?source.subarray(start,end+1):status===416?Buffer.alloc(0):source;
    assert.equal(Number(r.headers.get('content-length')),expected.length);
    assert.deepEqual(Buffer.from(await r.arrayBuffer()),expected);
  }
  const tag='"sha256-'+createHash('sha256').update(source).digest('hex')+'"';
  for(const [validator,status] of [[tag,206],['W/'+tag,200],['"previous-version"',200],['Sun, 06 Nov 1994 08:49:37 GMT',200]]) {
    const r=await get(peer,preview,'bytes=0-15',{'If-Range':validator});
    assert.equal(r.status,status);assert.equal(r.headers.get('etag'),tag);
    assert.deepEqual(Buffer.from(await r.arrayBuffer()),status===206?source.subarray(0,16):source);
  }
  console.log('PASSED exact range bytes and headers, complete representation, 416 and strong If-Range');
}
async function multiPage() {
  const pdf=await PDFDocument.create();
  for(let n=1;n<=3;n++) {
    const page=pdf.addPage([480,640]);
    page.drawText('Academic field notes',{x:42,y:545,size:23});
    page.drawText('Reading '+n+' of 3',{x:42,y:490,size:16});
    page.drawText(['Campus collection','Study methods','References'][n-1],{x:42,y:450,size:14});
    page.node.addContentStream(pdf.context.register(pdf.context.stream('% local fixture\n'.repeat(8500))));
  }
  return Buffer.from(await pdf.save({useObjectStreams:false}));
}
export async function security({cfg,owner,peer,admin,pending,actor,action,call,db,req,env,payload,reference}) {
  const get=rangeClient(cfg);
  async function allow(who,file,content,start=0) {
    const r=await get(who,file,'bytes='+start+'-'+(start+15));
    assert.equal(r.status,206);
    assert.deepEqual(Buffer.from(await r.arrayBuffer()),content.subarray(start,start+16));
  }
  async function deny(label,who,file,codes) {
    const r=await get(who,file,'bytes=16-31');
    console.log('OBSERVED',label,'HTTP',r.status);
    assert.ok(codes.includes(r.status));
    for (const h of ['etag','content-range','accept-ranges']) assert.equal(r.headers.get(h),null);
    assert.ok(!r.headers.get('content-type')?.includes('application/pdf'));
  }
  async function publish(content,title,previous) {
    const operation=randomUUID(),descriptor={format:'pdf',size:content.length,digest:createHash('sha256').update(content).digest('hex')};
    const ticket=await action(owner,'beginAcademicUpload',{operation,...descriptor});
    assert.ok((await req('/storage/v1/object/academic-files/'+ticket.stage,owner,content,'POST','application/pdf')).ok);
    assert.deepEqual(await action(owner,'validateAcademicUpload',{operation}),{validated:true});
    const data={...payload,...descriptor,title,...(previous?{editId:previous.id,expectedRevision:previous.revision}:{})};
    const receipt=await action(owner,'submitDraft',{...env,operation,payload:data});
    const [r]=await db`select current_file as version,revision from campus_private.academic_resources where id=${receipt.id}`;
    return {file:{id:receipt.id,version:r.version},revision:r.revision};
  }
  const {file:base,bytes}=reference;
  const original=await samplePdf(9200);
  const editable=await publish(original,'Range lifecycle control');
  await allow(peer,editable.file,original);
  await deny('anonymous',null,base,[401]);await deny('pending applicant',pending,base,[403]);
  await deny('invalid purpose',peer,{...base,purpose:'download'},[400]);
  await deny('unknown resource',peer,{...base,id:randomUUID()},[404]);
  await deny('other current version',peer,{...base,version:editable.file.version},[404]);
  const [post]=await db`select id from public.campus_records where collection like 'communities/%/posts' limit 1`;
  await deny('community parent',peer,{...base,id:post.id},[404]);
  const [office]=await db`select r.id,r.current_file as version from campus_private.academic_resources r join campus_private.academic_files f on f.id=r.current_file where f.format='xlsx' and r.status='Published' limit 1`;
  await deny('Office preview',peer,office,[404]);
  const readerEmail='p03-outsider@student.riphahsahiwal.edu.pk';
  for (const status of ['Suspended','Deactivated']) {
    const reader=await actor(readerEmail);
    await allow(reader,editable.file,original);
    const [a]=await db`select version from campus_private.accounts where uid=${reader.uid}`;
    const change=(state,version)=>action(admin,'setMemberStatus',{uid:reader.uid,status:state,version,reason:'Local academic range check'});
    await change(status,Number(a.version));
    try {
      await deny(status+' between ranges',reader,editable.file,[401,403]);
      await allow(owner,base,bytes,16);
    } finally { await change('Active',Number(a.version)+1); }
    await deny('old session after restoration',reader,editable.file,[401,403]);
    await allow(await actor(readerEmail),editable.file,original,16);
  }
  const next=await samplePdf(10347);
  const updated=await publish(next,'Revised range control',{id:editable.file.id,revision:editable.revision});
  await deny('retired version',peer,editable.file,[404]);await allow(peer,updated.file,next,16);
  await action(owner,'removeResource',{id:updated.file.id,expectedRevision:updated.revision});
  await deny('removed resource',peer,updated.file,[404]);
  const content=await multiPage(),title='Campus field notes '+randomUUID().slice(0,8);
  const fixture=await publish(content,title);
  await action(peer,'reportResource',{id:fixture.file.id,reason:'Local PDF access review'});
  const reportId=createHash('sha256').update('resource:'+peer.uid+':'+fixture.file.id).digest('hex');
  await action(admin,'moderateResource',{reportId,decision:'restrict',reason:'Local range verification'});
  try { await deny('restricted resource',peer,fixture.file,[404]); await allow(owner,base,bytes,16); }
  finally {await action(admin,'moderateResource',{reportId,decision:'restore',reason:'Restore synthetic reader fixture'});}
  await allow(peer,fixture.file,content,16);
  await writeFile('phase11d-render.json',JSON.stringify({...fixture.file,title,reportId,size:content.length}),{mode:0o600});
  console.log('PASSED new-range revocation, independent positive controls, replacement, removal, restored three-page PDF');
}
