import {rangeClient,protocol,security} from './academic-range-contract.mjs';
// Safe, ordinary authenticated operations on the owner's disposable local stack.
import assert from 'node:assert/strict';
import {randomUUID,createHash} from 'node:crypto';
import postgres from 'postgres';
import {readFile,writeFile} from 'node:fs/promises';
import {academicMime} from '../functions/campus/academic_validation.mjs';
import {localTarget,fixturePassword} from './local-target.mjs';
import {samplePdf} from './academic-fixtures.mjs';
import {studentSelection} from './synthetic-catalog.mjs';
const cfg=await localTarget(), password=await fixturePassword(), db=postgres(cfg.DB_URL,{max:1,onnotice(){}});
const pass=label=>console.log('PASSED',label);
let stage='startup';
async function req(path,actor,body,method='POST',mime='application/json'){
  return fetch(new URL(path,cfg.API_URL),{method,headers:{apikey:cfg.PUBLISHABLE_KEY,
    ...(actor?{Authorization:'Bearer '+actor.token}:{}),'Content-Type':mime},redirect:'error',signal:AbortSignal.timeout(90000),
    body:body===undefined?undefined:mime==='application/json'?JSON.stringify(body):body});
}
async function good(res){if(!res.ok){const e=await res.json().catch(()=>({}));const trace=/^[0-9a-f-]{36}$/.test(e.requestId)?e.requestId:'no-request-id';throw Error('HTTP '+res.status+' '+(/^[\w-]{1,30}$/.test(e.code)?e.code:'unknown')+' '+trace);}return res.json();}
async function actor(address) {
  const s=await good(await req('/auth/v1/token?grant_type=password',null,{email:address,password}));
  const [a]=await db`select epoch from campus_private.accounts where uid=${s.user.id}`;
  return {uid:s.user.id,epoch:Number(a.epoch),token:s.access_token};
}
const call=(who,action,data)=>{stage=action+(data?.decision?' '+data.decision:'');return req('/functions/v1/campus',who,{action,data});};
const action=async(...args)=>{stage=args[1]+(args[2].decision?' '+args[2].decision:'');return good(await call(...args));};
async function denied(p,status) {const r=await p;if(r.status!==status)throw Error('HTTP '+r.status+' expected-'+status);
  const e=await r.json();assert.ok(e.code);}
try{
  const owner=await actor('p03-student@student.riphahsahiwal.edu.pk'),peer=await actor('p03-alumni@campconnect.invalid'),
    admin=await actor('p03-admin@campconnect.invalid'),pending=await actor('p03-pending@campconnect.invalid');
  const operation=randomUUID(), bytes=await samplePdf(),digest=createHash('sha256').update(bytes).digest('hex');
  const file={operation,format:'pdf',size:bytes.length,digest};
  const payload={title:'Academic field notes '+operation.slice(0,6),description:'Synthetic study handout for local verification.',
    ...studentSelection(),categoryId:'08000000-0000-4000-8000-000000000050',offeringId:'08000000-0000-4000-8000-000000000041',
    sharingConfirmed:true,format:'pdf',size:bytes.length,digest};
  const env={owner:owner.uid,epoch:owner.epoch,kind:'resource',operation,payload};
  const suite=process.argv[2];
  if (['--academic-delivery-contract','--academic-range-access'].includes(suite)) {
    const reference = JSON.parse(await readFile('phase11b-render.json', 'utf8'));
    const [current] = await db`select r.id, f.id as version, f.object_key, f.digest, f.size_bytes from campus_private.academic_resources r
      join campus_private.academic_files f on f.id=r.current_file
      where r.id=${reference.id} and r.owner_id=${owner.uid} and r.status in ('Published','Under Review') and f.format='pdf'`;
    assert.ok(current);
    const preview = {id: current.id, version: current.version, purpose: 'preview'};
    const whole=await call(peer,'academicDelivery',preview);
    assert.equal(whole.status,200);
    const source=Buffer.from(await whole.arrayBuffer());
    assert.equal(createHash('sha256').update(source).digest('hex'),current.digest);
    if(suite==='--academic-range-access') {
      await security({cfg,owner,peer,admin,pending,actor,action,call,db,req,env,payload,reference:{file:preview,bytes:source}});
    } else {
    const [post] = await db`select id from public.campus_records where collection like 'communities/%/posts'
      and data->>'authorId'=${owner.uid} and data->>'status'='Published' limit 1`;
    assert.ok(post);
    await denied(call(peer, 'academicDelivery', {...preview, id: post.id}), 404);
    const raw = await req('/storage/v1/object/authenticated/academic-files/' + current.object_key, peer, undefined, 'GET');
    assert.ok([400, 403, 404].includes(raw.status));
    console.log('OBSERVED published raw object HTTP', raw.status, 'and non-academic parent HTTP 404');
    const waiting = await action(owner, 'beginAcademicUpload', file);
    const changed = await db`update campus_private.academic_files set expires_at=now()-interval '1 minute'
      where operation=${operation} and owner_id=${owner.uid} and state='staged' returning id`;
    assert.equal(changed.length, 1);
    const expired = await req('/storage/v1/object/academic-files/' + waiting.stage, owner, bytes, 'POST', 'application/pdf');
    assert.ok([400, 403].includes(expired.status));
    assert.equal((await db`select 1 from storage.objects where bucket_id='academic-files' and name=${waiting.stage}`).length, 0);
    console.log('OBSERVED expired staging grant upload HTTP', expired.status, 'with zero stored objects');
    const list=await good(await req('/storage/v1/object/list/academic-files',peer,{prefix:owner.uid,limit:10}));
    assert.deepEqual(list,[]);
    const sign=await req('/storage/v1/object/sign/academic-files/'+current.object_key,owner,{expiresIn:60});
    assert.ok([400,403,404].includes(sign.status));
    assert.ok(!(await sign.json()).signedURL);
    pass('Private listing and client signing remain unavailable');
    stage='FILE_ACCESS authorized partial PDF delivery';
    await protocol(rangeClient(cfg),peer,preview,source);
    }
  }
  if (suite === '--academic-replacement-final') {
    async function stageDocument(id, content) {
      const descriptor = {format: 'pdf', size: content.length, digest: createHash('sha256').update(content).digest('hex')};
      const ticket = await action(owner, 'beginAcademicUpload', {operation: id, ...descriptor});
      const upload = await req('/storage/v1/object/academic-files/' + ticket.stage, owner, content, 'POST', 'application/pdf');
      assert.ok(upload.ok, 'Storage HTTP ' + upload.status);
      return descriptor;
    }
    await stageDocument(operation, bytes);
    await action(owner, 'validateAcademicUpload', {operation});
    const otherIntent = randomUUID();
    await action(peer, 'beginAcademicUpload', {...file, operation: otherIntent});
    await denied(call(peer, 'validateAcademicUpload', {operation: otherIntent}), 409);
    const other = {...env, owner: peer.uid, epoch: peer.epoch, operation: otherIntent};
    await denied(call(peer, 'submitDraft', other), 409);
    assert.deepEqual(await action(peer, 'resolveDraft', other), {confirmed: false});
    pass('A fresh peer intent with identical metadata and no uploaded bytes cannot validate, publish or acquire a receipt');
    await action(owner, 'submitDraft', env);
    const edits = [];
    for (const extra of [128, 256]) {
      const id = randomUUID(), content = await samplePdf(bytes.length + extra);
      const descriptor = await stageDocument(id, content);
      assert.deepEqual(await action(owner, 'validateAcademicUpload', {operation: id}), {validated: true});
      edits.push({content, submission: {...env, operation: id, payload: {...payload, ...descriptor, editId: operation, expectedRevision: 1}}});
    }
    const results = await Promise.all(edits.map(edit => call(owner, 'submitDraft', edit.submission)));
    assert.deepEqual(results.map(r => r.status).sort(), [200, 400]);
    const winner = edits[results.findIndex(r => r.status === 200)], late = edits[results.findIndex(r => r.status === 400)];
    assert.deepEqual(await action(owner, 'resolveDraft', winner.submission), {id: operation, confirmed: true});
    assert.deepEqual(await action(owner, 'validateAcademicUpload', {operation: late.submission.operation}), {validated: true});
    await denied(call(owner, 'submitDraft', late.submission), 400);
    assert.deepEqual(await action(owner, 'resolveDraft', late.submission), {confirmed: false});
    const [r] = await db`select r.revision, f.id as version, f.operation from campus_private.academic_resources r
      join campus_private.academic_files f on f.id=r.current_file and f.owner_id=r.owner_id
      where r.id=${operation} and f.state='attached'`;
    assert.equal(r.revision, 2);
    assert.equal(r.operation, winner.submission.operation);
    const delivery = await call(peer, 'academicDelivery', {id: operation, version: r.version, purpose: 'preview'});
    assert.equal(delivery.status, 200);
    assert.deepEqual(Buffer.from(await delivery.arrayBuffer()), winner.content);
    pass('Two distinct validated replacement files competing for one revision give one 200 and one 400; late validation replay preserves the winning bytes and receipt');
  }
  if(suite==='--academic-recovery-start' || suite==='--academic-recovery-resume'){
    const checkpoint='phase11-frozen-recovery.json';
    const checksum=value=>createHash('sha256').update(JSON.stringify(value)).digest('hex');
    async function outcome(id){
      const [counts]=await db`select
        (select count(*)::int from campus_private.academic_resources where id=${id}) as resources,
        (select count(*)::int from campus_private.academic_resources r join campus_private.academic_files f
         on f.id=r.current_file and f.owner_id=r.owner_id join storage.objects o on o.name=f.object_key and o.bucket_id='academic-files'
         where r.id=${id} and f.state='attached') as associations,
        (select count(*)::int from public.campus_records where collection='draftReceipts' and id=${id}) as receipts`;
      console.log('Operation',id,'resources',counts.resources,'associations',counts.associations,'receipts',counts.receipts);
      return {...counts};
    }
    const committed={resources:1,associations:1,receipts:1};
    if(suite==='--academic-recovery-start'){
      // Exclusive creation preserves the original operation even if this process dies.
      await writeFile(checkpoint,JSON.stringify({env,checksum:checksum(env)}),{flag:'wx',mode:0o600});
      const ticket=await action(owner,'beginAcademicUpload',file);
      assert.ok((await req('/storage/v1/object/academic-files/'+ticket.stage,owner,bytes,'POST','application/pdf')).ok);
      assert.deepEqual(await action(owner,'validateAcademicUpload',{operation}),{validated:true});
      assert.deepEqual(await action(owner,'resolveDraft',env),{confirmed:false});
      assert.deepEqual(await outcome(operation),{resources:0,associations:0,receipts:0});
      // Ignore the entire acknowledgement body, including the entity ID.
      const response=await call(owner,'submitDraft',env);
      await response.body?.cancel();
      assert.deepEqual(await outcome(operation),committed);
      pass('Client exits before interpreting acknowledgement; committed publication recorded independently');
    }else{
      const frozen=JSON.parse(await readFile(checkpoint,'utf8'));
      assert.equal(checksum(frozen.env),frozen.checksum);
      const id=frozen.env.operation,confirmed={id,confirmed:true};
      assert.deepEqual(await outcome(id),committed);
      assert.deepEqual(await action(owner,'resolveDraft',frozen.env),confirmed);
      for(const result of await Promise.all([action(owner,'submitDraft',frozen.env),action(owner,'submitDraft',frozen.env)]))assert.deepEqual(result,confirmed);
      await denied(call(owner,'submitDraft',{...frozen.env,payload:{...frozen.env.payload,title:'Different envelope'}}),409);
      assert.deepEqual(await outcome(id),committed);
      pass('Restart and concurrent replay of frozen envelope preserve one resource, association and receipt');
      const [rev]=await db`select version from campus_private.accounts where uid=${owner.uid}`;
      const [row]=await db`select current_file from campus_private.academic_resources where id=${id}`;
      const read={id,version:row.current_file,purpose:'download'};
      assert.equal((await call(owner,'academicDelivery',read)).status,200);
      await action(admin,'setMemberStatus',{uid:owner.uid,version:Number(rev.version),status:'Suspended',reason:'Local receipt recovery qualification'});
      try{
        await denied(call(owner,'resolveDraft',frozen.env),403);
        await denied(call(owner,'submitDraft',frozen.env),403);
        await denied(call(owner,'academicDelivery',read),403);
      }finally{
        await action(admin,'setMemberStatus',{uid:owner.uid,version:Number(rev.version)+1,status:'Active',reason:'Restore isolated recovery fixture'});
      }
      assert.deepEqual(await outcome(id),committed);
      pass('Revoked authenticated owner loses receipt, replay and file access');
    }
  }
  if(suite==='--academic-access-final'){
    const fixture=JSON.parse(await readFile('phase11b-render.json','utf8'));
    const [pdf]=await good(await req('/rest/v1/campus_records?collection=eq.resources&id=eq.'+fixture.id,peer,undefined,'GET'));
    const library=await action(peer,'resourceLibrary',{term:'Campus study guide XLSX'});
    const sheet=library.items.find(x=>x.format==='xlsx' && x.fileAvailable);
    assert.ok(pdf.data.format==='pdf' && sheet);
    const allowed=async(id,version,purpose,digest)=>{
      const response=await call(peer,'academicDelivery',{id,version,purpose});
      assert.equal(response.status,200);
      assert.equal(createHash('sha256').update(Buffer.from(await response.arrayBuffer())).digest('hex'),digest);
    };
    await allowed(pdf.id,pdf.data.version,'preview',pdf.data.sha256);
    await allowed(sheet.id,sheet.version,'download',sheet.sha256);
    await denied(call(peer,'academicDelivery',{id:sheet.id,version:sheet.version,purpose:'preview'}),404);
    await denied(call(peer,'academicFileAccess',{id:pdf.id,version:sheet.version,purpose:'download'}),404);
    await denied(call(peer,'academicDelivery',{id:sheet.id,version:pdf.data.version,purpose:'download'}),404);
    pass('A11/A28 verified PDF preview and Office download; Office preview and mismatched parent/version denied');
  }
  if(suite==='--academic-size'){
    // The private bucket must enforce measured bytes independently of the intent.
    const content=await samplePdf(10000001);
    const ticket=await action(owner,'beginAcademicUpload',{operation,format:'pdf',size:10000000,digest:createHash('sha256').update(content).digest('hex')});
    const response=await req('/storage/v1/object/academic-files/'+ticket.stage,owner,content,'POST','application/pdf');
    const body=await response.json().catch(()=>({}));
    console.log('A09 oversized object HTTP',response.status,'storage status',String(body.statusCode??'unspecified').replace(/[^0-9]/g,''));
    assert.ok(response.status===413 || (response.status===400 && (Number(body.statusCode)===413 || body.code==='EntityTooLarge' || body.error==='Payload too large')));
    assert.equal((await db`select count(*)::int as n from storage.objects where bucket_id='academic-files' and name=${ticket.stage}`)[0].n,0);
    assert.deepEqual(await action(owner,'resolveDraft',env),{confirmed:false});
    pass('A09 private Storage refuses actual 10000001-byte PDF under a 10000000-byte intent; no object or publication');
  }
  if(suite==='--academic-r2'){
    const upload=async operation=>{
      const descriptor={...file,operation};
      const ticket=await action(owner,'beginAcademicUpload',descriptor);
      assert.ok((await req('/storage/v1/object/academic-files/'+ticket.stage,owner,bytes,'POST','application/pdf')).ok);
      return ticket;
    };
    await upload(operation);
    assert.deepEqual(await action(owner,'validateAcademicUpload',{operation}),{validated:true});
    assert.deepEqual(await action(owner,'validateAcademicUpload',{operation}),{validated:true});
    const shared={...env,payload:{...payload,title:'Data systems seminar readings',description:'Seminar notes on relational data, tables and indexing.'}};
    await denied(call(peer,'submitDraft',{...shared,owner:peer.uid,epoch:peer.epoch}),409);
    assert.deepEqual(await action(owner,'submitDraft',shared),{id:operation,confirmed:true});
    const [r]=await good(await req('/rest/v1/campus_records?collection=eq.resources&id=eq.'+operation,peer,undefined,'GET'));
    const read={id:operation,version:r.data.version,purpose:'preview'};
    const response=await call(peer,'academicDelivery',read);
    assert.equal(response.status,200);assert.equal(response.headers.get('location'),null);
    assert.match(response.headers.get('cache-control'),/no-store/);
    assert.deepEqual(Buffer.from(await response.arrayBuffer()),bytes);
    pass('A10 duplicate finalize and owner association; A11/A28 broker preview without URL');
    await action(owner,'setResourceSaved',{id:operation,saved:true});
    await writeFile('phase11b-render.json',JSON.stringify({id:operation,title:shared.payload.title,version:r.data.version}),{mode:0o600,flag:'wx'});
    const edit={...shared,operation:randomUUID(),payload:{...shared.payload,editId:operation,expectedRevision:1,keepVersion:r.data.version}};
    await denied(call(peer,'submitDraft',{...edit,owner:peer.uid,epoch:peer.epoch}),403);
    await denied(call(peer,'moderateResource',{reportId:operation,decision:'restore',reason:'Member review'}),403);
    const results=await Promise.all([call(owner,'submitDraft',edit),call(owner,'submitDraft',{...edit,operation:randomUUID()})]);
    assert.deepEqual(results.map(r=>r.status).sort(),[200,400]);
    const [version]=await db`select revision,current_file from campus_private.academic_resources where id=${operation}`;
    assert.equal(version.revision,2);assert.equal(version.current_file,r.data.version);
    pass('A10/A11 competing revisions resolve once; unauthorized edit and restore denied');
    const expired=randomUUID(),ticket=await upload(expired);
    await db`update campus_private.academic_files set expires_at=now()-interval '2 hours' where operation=${expired} and owner_id=${owner.uid} and state='staged'`;
    await denied(call(owner,'validateAcademicUpload',{operation:expired}),404);
    const [state]=await db`select state from campus_private.academic_files where operation=${expired}`;
    assert.equal(state.state,'staged');
    for(let n=0;n<2;n++)await action(owner,'beginAcademicUpload',{...file,operation:randomUUID()});
    for(let i=0;i<12;i++){
      if(!(await db`select 1 from storage.objects where bucket_id='academic-files' and name=${ticket.stage}`).length)break;
      await new Promise(done=>setTimeout(done,500));
    }
    assert.equal((await db`select 1 from storage.objects where bucket_id='academic-files' and name=${ticket.stage}`).length,0);
    assert.equal((await call(peer,'academicDelivery',read)).status,200);
    pass('Expired stage cannot finalize; repeated cleanup removes its bytes and preserves current publication');
  }
  if(suite==='--academic-files'){
  stage='staging';
  const ticket=await action(owner,'beginAcademicUpload',file);
  assert.ok(ticket.stage.startsWith(owner.uid+'/'));
  assert.ok((await req('/storage/v1/object/academic-files/'+ticket.stage,owner,bytes,'POST','application/pdf')).ok);
  assert.deepEqual(await action(owner,'validateAcademicUpload',{operation}),{validated:true});
  pass('Owner stages an immutable PDF; trusted validation verifies the actual bytes');
  const staged=await req('/storage/v1/object/authenticated/academic-files/'+ticket.stage,peer,undefined,'GET');
  assert.ok([400,403,404].includes(staged.status),'Staged GET returned '+staged.status);
  assert.equal((await db`select count(*)::int as n from storage.objects where bucket_id='academic-files' and name=${ticket.stage}`)[0].n,1);
  pass('Unpublished stored file is present and unavailable to another Active member');
  stage='receipt';
  assert.deepEqual(await action(owner,'resolveDraft',env),{confirmed:false});
  const receipts=await Promise.all([action(owner,'submitDraft',env),action(owner,'submitDraft',env)]);
  assert.deepEqual(receipts,[{id:operation,confirmed:true},{id:operation,confirmed:true}]);
  assert.deepEqual(await action(owner,'resolveDraft',env),receipts[0]);
  pass('Concurrent publication and lost-acknowledgement lookup return one authoritative receipt');
  stage='read and discovery';
  const [row]=await good(await req('/rest/v1/campus_records?collection=eq.resources&id=eq.'+operation,peer,undefined,'GET'));
  assert.equal(row.data.sha256,digest);assert.equal(row.data.url,undefined);
  const fileRequest={id:operation,version:row.data.version,purpose:'download'};
  const delivery=await call(peer,'academicDelivery',fileRequest);
  assert.equal(delivery.status,200);assert.deepEqual(Buffer.from(await delivery.arrayBuffer()),bytes);
  const lib=await action(peer,'resourceLibrary',{term:payload.title,...studentSelection()});
  assert.equal(lib.items[0].id,operation);
  pass('Active alumni receive the published bytes and discover the same resource through academic filters');
  stage='current entitlement';
  await denied(call(null,'academicDelivery',fileRequest),401);
  await denied(call(pending,'academicDelivery',fileRequest),403);
  const [bucket]=await db`select public,file_size_limit from storage.buckets where id='academic-files'`;
  assert.equal(bucket.public,false);assert.equal(Number(bucket.file_size_limit),10000000);
  // Inspect the effective privileges as a member; no bearer-link issuance or bypass is attempted.
  const privilege=await db.begin(async tx=>{
    await tx`set local role authenticated`;
    await tx`select set_config('request.jwt.claim.sub',${peer.uid},true)`;
    return tx`select count(*)::int as n from storage.objects where bucket_id='academic-files'`;
  });
  assert.equal(privilege[0].n,0);
  pass('Anonymous and pending requests denied; private bucket configuration and member listing verified');
  const suspended=await actor('p03-suspended@student.riphahsahiwal.edu.pk');
  await denied(call(suspended,'academicDelivery',fileRequest),403);
  const savedPath='/rest/v1/campus_records?collection=eq.resources&id=eq.'+operation;
  await denied(req(savedPath,peer,{data:{status:'Published'}},'PATCH'),403);
  const ownList=await good(await req('/storage/v1/object/list/academic-files',owner,{prefix:owner.uid,limit:10,offset:0}));
  assert.deepEqual(ownList,[]);
  const sign=await req('/storage/v1/object/sign/academic-files/'+ticket.stage,owner,{expiresIn:60});
  const signing=await sign.json();
  assert.ok([400,403,404].includes(sign.status) && !signing.signedURL);
  assert.equal((await call(peer,'academicDelivery',fileRequest)).status,200);
  pass('Suspended member denied, direct resource mutation denied, private listing empty and no owner signing grant');
  const [policy]=await db`select has_table_privilege('authenticated','campus_private.academic_files','SELECT') as files,
    has_table_privilege('authenticated','campus_private.academic_resources','UPDATE') as writer`;
  assert.deepEqual({...policy},{files:false,writer:false});
  await denied(call(peer,'submitDraft',{...env,owner:peer.uid,epoch:peer.epoch}),409);
  await denied(call(owner,'submitDraft',{...env,payload:{...payload,title:'Different submission'}}),409);
  pass('Stage association and frozen receipt remain bound to the original operation owner');
  stage='bookmarks';
  await action(peer,'setResourceSaved',{id:operation,saved:true});
  assert.ok((await action(peer,'resourceLibrary',{term:payload.title})).items[0].saved);
  await action(peer,'setResourceSaved',{id:operation,saved:false});
  pass('Account bookmark round trip');
  stage='moderation';
  await action(peer,'reportResource',{id:operation,reason:'Review the synthetic resource.'});
  assert.equal((await call(peer,'academicDelivery',fileRequest)).status,200);
  const reportId=createHash('sha256').update('resource:'+peer.uid+':'+operation).digest('hex');
  await action(admin,'moderateResource',{reportId,decision:'review',reason:'Begin academic review'});
  assert.equal((await call(peer,'academicDelivery',fileRequest)).status,200);
  await action(admin,'moderateResource',{reportId,decision:'restrict',reason:'Local review'});
  await denied(call(peer,'academicDelivery',fileRequest),404);
  assert.equal((await action(peer,'resourceLibrary',{term:payload.title})).items.length,0);
  await action(admin,'moderateResource',{reportId,decision:'restore',reason:'Reviewed synthetic document'});
  assert.equal((await call(peer,'academicDelivery',fileRequest)).status,200);
  const edit=randomUUID(), replacement=await samplePdf(bytes.length+256);
  const proposed={operation:edit,format:'pdf',size:replacement.length,digest:createHash('sha256').update(replacement).digest('hex')};
  const editTicket=await action(owner,'beginAcademicUpload',proposed);
  const update={...env,operation:edit,payload:{...payload,editId:operation,expectedRevision:4,size:proposed.size,digest:proposed.digest}};
  await denied(call(owner,'submitDraft',update),409);
  assert.deepEqual(Buffer.from(await (await call(peer,'academicDelivery',fileRequest)).arrayBuffer()),bytes);
  pass('Interrupted replacement preserves previously published file and bytes');
  assert.ok((await req('/storage/v1/object/academic-files/'+editTicket.stage,owner,replacement,'POST','application/pdf')).ok);
  assert.deepEqual(await action(owner,'validateAcademicUpload',{operation:edit}),{validated:true});
  assert.deepEqual(await action(owner,'submitDraft',update),{id:operation,confirmed:true});
  await denied(call(peer,'academicDelivery',fileRequest),404);
  const [updated]=await good(await req(savedPath,peer,undefined,'GET'));
  fileRequest.version=updated.data.version;
  assert.deepEqual(Buffer.from(await (await call(peer,'academicDelivery',fileRequest)).arrayBuffer()),replacement);
  pass('Validated replacement changes version atomically and retires prior delivery');
  await action(owner,'removeResource',{id:operation,expectedRevision:5});
  await denied(call(owner,'academicDelivery',fileRequest),404);
  pass('Reporting preserves access; restriction, restoration and owner removal control new requests');
  }
  if(['--academic-formats','--academic-documents'].includes(suite)){
  async function stageFile(format,content,validate=true) {
    const operation=randomUUID(), file={operation,format,size:content.length,digest:createHash('sha256').update(content).digest('hex')};
    const ticket=await action(owner,'beginAcademicUpload',file);
    const r=await req('/storage/v1/object/academic-files/'+ticket.stage,owner,content,'POST',academicMime[format]);
    assert.ok(r.ok,'Staging upload returned HTTP '+r.status);
    const result=await action(owner,'validateAcademicUpload',{operation});
    assert.equal(result.validated,validate);
    return {file,ticket};
  }
  if(suite==='--academic-formats')for(const size of [9999999,10000000]) {
    await stageFile('pdf',await samplePdf(size));
    pass('A09 Storage and validator accepted '+size+' actual PDF bytes');
  }
  await denied(call(owner,'beginAcademicUpload',{...file,operation:randomUUID(),size:10000001}),400);
  pass('A09 trusted intent refuses 10000001 bytes');
  const bad=await stageFile('pdf',Buffer.from('Harmless plain study notes'),false);
  for(let i=0;i<12;i++){
    const rows=await db`select 1 from storage.objects where bucket_id='academic-files' and name=${bad.ticket.stage}`;
    if(!rows.length)break;
    await new Promise(r=>setTimeout(r,500));
  }
  assert.equal((await db`select 1 from storage.objects where bucket_id='academic-files' and name=${bad.ticket.stage}`).length,0);
  pass('Rejected harmless text never becomes attachable and its object is reclaimed');
  for(const format of ['docx','pptx','xlsx','pdf']){
    const content=format==='pdf'?await samplePdf():await readFile(new URL('./fixtures/academic.'+format,import.meta.url));
    const {file}=await stageFile(format,content), {operation,...descriptor}=file;
    const title='Campus study guide '+format.toUpperCase()+' '+operation.slice(0,6);
    const submission={...env,operation,payload:{...payload,...descriptor,title}};
    if(format==='docx'){
      const original=await action(owner,'resolveDraft',submission);
      assert.deepEqual(original,{confirmed:false});
      // Use ordinary submission with another eligible actor before any receipt exists.
      await denied(call(peer,'submitDraft',{...submission,owner:peer.uid,epoch:peer.epoch}),409);
      assert.deepEqual(await action(owner,'resolveDraft',submission),original);
      pass('A28 another eligible publisher cannot associate the staged file; owner can still publish');
    }
    await action(owner,'submitDraft',submission);
    const [record]=await good(await req('/rest/v1/campus_records?collection=eq.resources&id=eq.'+operation,peer,undefined,'GET'));
    const delivered=await call(peer,'academicDelivery',{id:operation,version:record.data.version,purpose:'download'});
    assert.equal(delivered.status,200);assert.deepEqual(Buffer.from(await delivered.arrayBuffer()),content);
    if(format==='pdf'){
      const preview = {id:operation,version:record.data.version,purpose:'preview'};
      const range = await rangeClient(cfg)(peer,preview,'bytes=0-15');
      assert.equal(range.status,206);
      assert.deepEqual(Buffer.from(await range.arrayBuffer()),content.subarray(0,16));
      pass('Academic PDF preview serves the original authenticated byte range');
      await action(owner,'setResourceSaved',{id:operation,saved:true});
      await writeFile('phase11-render.json',JSON.stringify({id:operation,title,version:record.data.version}),{mode:0o600});
    }
    pass('A11 published and retrieved verified '+format.toUpperCase()+' bytes');
  }
  }
} catch(e) {console.error('FAILED',stage,e.name,/^HTTP [0-9]{3}( [\w-]{0,40}){0,2}$/.test(e.message)?e.message:'assertion or service error',e.stack?.match(/phase11.mjs:\d+/)?.[0]);process.exitCode=1;}
finally {await db.end();}
