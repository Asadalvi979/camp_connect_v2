// This runner accepts service settings only from the owner-checked loopback helper.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {localTarget,fixturePassword} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {samplePdf} from './academic-fixtures.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {socketJoin} from './transport.mjs';
const cfg=await localTarget(),password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:1,onnotice(){}});

let step='fixture setup';
const failures=[];
const pass=name=>console.log('PASSED',name);
async function http(path,actor,body,method=body===undefined?'GET':'POST',key=cfg.PUBLISHABLE_KEY) {
  return fetch(new URL(path,cfg.API_URL),{method,redirect:'error',signal:AbortSignal.timeout(30000),
    headers:{apikey:key,'Content-Type':'application/json',...(actor?{Authorization:'Bearer '+actor.token}:{})},
    body:body===undefined?undefined:JSON.stringify(body)});
}
async function expect(response,status){
  const r=await response;
  if(r.status!==status){
    const body=await r.json().catch(()=>({}));
    throw Error(step+' expected '+status+' received '+r.status+' '+String(body.code??'')+' '+String(body.requestId??''));
  }
  return r.status===204?null:r.json();
}
async function signIn(email){
  const session=await expect(http('/auth/v1/token?grant_type=password',null,{email,password}),200);
  const [row]=await sql`select epoch from campus_private.accounts where uid=${session.user.id}`;
  return {id:session.user.id,epoch:Number(row.epoch),token:session.access_token,email};
}
async function make(name,role,status='Active'){
  const id=randomUUID(),email='p14-'+id+(role==='Student'?'@student.riphahsahiwal.edu.pk':'@campconnect.invalid');
  await expect(http('/auth/v1/admin/users',{token:cfg.SERVICE_ROLE_KEY},{id,email,password,email_confirm:true},'POST',cfg.SERVICE_ROLE_KEY),200);
  await sql.begin(tx=>fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:id,role,status,details:{name,department:'Computing',degree:'Software Engineering'}}));
  return signIn(email);
}
const edge=(a,action,data,status=200)=>expect(http('/functions/v1/campus',a,{action,data}),status);
const records=(a,group,id)=>expect(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id,data',collection:'eq.'+group,...(id?{id:'eq.'+id}:{})}),a),200);
const JPEG='/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAACAAIDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDlqKKK7jyD/9k=';
const digest=b=>createHash('sha256').update(b).digest('hex');
async function done(label,run){
  step=label;
  try {await run();pass(label);}
  catch (error) {
    failures.push(label);
    console.log('FAILED',label,String(error.message).replace(/\s+/g,' ').slice(0,170),error.stack?.match(/phase14.mjs:\d+/)?.[0]??'');
  }
}
try{
  if(process.argv.includes('--messaging-policy-review')) {
    // Isolate policy evidence from general directory fixtures. The browser selects the exact participant ID.
    const senderName='Amna Tareen Naqvi',recipientName='Omar Saad Latif';
    const sender=await make(senderName,'Student'),recipient=await make(recipientName,'Alumni'),fresh=await make('Maryam Amin','Student');
    await writeFile('phase14-policy-review.json',JSON.stringify({sender:sender.email,recipient:recipient.email,fresh:fresh.email,senderName,recipientName}),{mode:0o600});
    pass('isolated private request policy fixture');
  } else if(process.argv.includes('--messaging-file-review')) {
    // A dedicated empty thread makes every visible file and menu attributable to this upload.
    const owner=await make('Amina Qureshi','Student'),peer=await make('Omar Raza','Alumni');
    const pair=await edge(owner,'openConversation',{peerId:peer.id,intro:'May we discuss the field study?'});
    await edge(peer,'respondMessageRequest',{...pair,decision:'accept'});
    await writeFile('phase14-file-review.json',JSON.stringify({sender:owner.email,recipient:peer.email,id:pair.id}),{mode:0o600});
    pass('isolated granted conversation for private attachment actions');
  } else if(process.argv.includes('--messaging-review')) await seedReview();
  else if(process.argv.includes('--messaging-visibility')) await visibility();
  else {
  const sender=await make('Amina Qureshi','Student'),recipient=await make('Omar Raza','Alumni'),other=await make('Zara Malik','Student'),
    admin=await make('Campus reviewer','Admin'),pending=await make('Awaiting review','Alumni','Pending Admin Review');
  const ask=(from,to,intro)=>edge(from,'openConversation',{peerId:to.id,intro});
  const {id}=await ask(sender,recipient,'Would you review my campus research poster?');
  const history=(actor,args={})=>edge(actor,'directHistory',{id,...args});
  const send=(actor,content)=>edge(actor,'sendMessage',{id,operationId:randomUUID(),content});
  const upload=async(name,bytes)=>{
    const f=await edge(sender,'stageDirectFile',{id,filename:name,size:bytes.length,digest:digest(bytes)});
    const r=await fetch(new URL('/storage/v1/object/direct-files/'+f.path,cfg.API_URL),{method:'POST',
      headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+sender.token,'Content-Type':f.mime},body:bytes});
    assert.equal(r.status,200);await r.body?.cancel();return f;
  };
  async function verifyStaging(mid){
    const bytes=Buffer.from(JPEG,'base64');
    for(const extension of ['jpg','jpeg']){
      const f=await upload('Campus sketch.'+extension,bytes);
      const m=await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:[f.id]});
      const target={id,messageId:m.id,fileId:f.id};
      assert.equal((await edge(sender,'directFileAccess',target)).digest,digest(bytes));
      const r=await http('/functions/v1/campus',recipient,{action:'directFileDelivery',data:target});
      assert.equal(r.status,200);assert.deepEqual(Buffer.from(await r.arrayBuffer()),bytes);
      const list=await http('/storage/v1/object/list/direct-files',other,{prefix:sender.id,limit:5});
      assert.equal(list.status,200);assert.deepEqual(await list.json(),[]);
      const sign=await http('/storage/v1/object/sign/direct-files/'+f.path,other,{expiresIn:60});
      assert.ok([400,403,404].includes(sign.status));assert.match(JSON.stringify(await sign.json()),/not.?found|denied|unauthori/i);
      await edge(recipient,'directFileDelivery',{...target,messageId:mid},404);
    }
    const stage=await upload('Abandoned.jpeg',bytes);
    await sql`update campus_private.direct_files set created_at=clock_timestamp()-interval '25 hours' where id=${stage.id}`;
    await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:[stage.id]},409);
    await edge(sender,'stageDirectFile',{id,filename:'Trigger.jpg',size:bytes.length,digest:digest(bytes)});
    for(let i=0;i<16;i++){
      const [r]=await sql`select exists(select from storage.objects where bucket_id='direct-files' and name=${stage.path}) present`;
      if(!r.present)break;
      if(i===15)throw Error('Expired upload still present.');
      await new Promise(r=>setTimeout(r,500));
    }
    for(const [filename,size] of [['Empty.png',0],['Artwork.svg',100]])
      await edge(sender,'stageDirectFile',{id,filename,size,digest:digest(bytes)},400);
  }
  if(process.argv.includes('--messaging-staging')){
    await edge(recipient,'respondMessageRequest',{id,decision:'accept'});
    const control=await send(sender,'Separate message without a file.');
    await done('JPEG, restricted Storage capabilities and abandoned staging',()=>verifyStaging(control.id));
  } else {
  if(process.argv.includes('--messaging-concurrency')) {
    await edge(recipient,'respondMessageRequest',{id,decision:'accept'});
  } else {
  await done('request, participant roles and private session boundaries',async()=>{
    assert.equal((await history(recipient)).conversation.state,'Pending');
    assert.equal((await ask(sender,recipient,'A second intro')).id,id);
    assert.equal((await history(recipient)).conversation.intro,'Would you review my campus research poster?');
    await edge(sender,'sendMessage',{id,operationId:randomUUID(),content:'Premature'},403);
    await edge(sender,'stageDirectFile',{id,filename:'poster.pdf',size:1,digest:'0'.repeat(64)},403);
    for(const status of ['Suspended','Deactivated']){
      const restricted=await make('Restricted campus member','Student',status);
      await edge(restricted,'directHistory',{id},403);
      await edge(restricted,'openConversation',{peerId:sender.id,intro:'Discuss the reading?'},403);
    }
    for(const actor of [other,admin,pending])await edge(actor,'directHistory',{id},403);
    await edge(sender,'directHistory',{id:randomUUID()},403);
    assert.deepEqual(await records(other,'conversations',id),[]);
    assert.deepEqual(await records(admin,'conversations',id),[]);
    await edge(other,'deleteDirectMessage',{id,messageId:'absent',scope:'me'},403);
    const attempted=await http('/rest/v1/campus_records',other,{collection:'conversations',id:randomUUID(),data:{status:'Accepted'}});
    assert.ok([401,403].includes(attempted.status));await attempted.body?.cancel();
    await edge(null,'directHistory',{id},401);
    await edge(sender,'openConversation',{peerId:other.id,intro:'Hi',senderId:other.id},400);
    await edge(other,'respondMessageRequest',{id,decision:'accept'},403);
    const requestId=(await history(recipient)).conversation.requestId;
    const results=await Promise.all(['accept','accept'].map(decision=>http('/functions/v1/campus',recipient,{action:'respondMessageRequest',data:{id,decision,requestId}})));
    assert.deepEqual(results.map(r=>r.status).sort(),[200,403]);for(const r of results)await r.body?.cancel();
    assert.equal((await history(sender)).conversation.canSend,true);
  });
  const envelope={owner:sender.id,epoch:sender.epoch,operation:randomUUID(),kind:'directMessage',payload:{id,content:'The diagram is ready for review.',files:[]}};
  const {id:mid}=await edge(sender,'submitDraft',envelope);
  await done('receipt recovery, notifications and recipient device acknowledgements',async()=>{
    assert.equal((await edge(sender,'resolveDraft',envelope)).id,mid);
    assert.equal((await edge(sender,'submitDraft',envelope)).id,mid);
    assert.equal((await history(sender)).rows.length,1);
    assert.equal((await edge(recipient,'directUnread',{})).unread,1);
    const message=(await history(recipient)).rows[0];assert.ok(message.ack);
    await edge(recipient,'markConversationRead',{id,tokens:[message.ack],state:'Delivered'});
    assert.equal((await history(sender)).rows[0].delivered,true);
    assert.equal((await history(sender)).rows[0].read,false);
    await edge(sender,'markConversationRead',{id,tokens:[message.ack],state:'Read'});
    assert.equal((await history(sender)).rows[0].read,false);
    await edge(recipient,'markConversationRead',{id,tokens:[message.ack],state:'Read'});
    assert.equal((await history(sender)).rows[0].read,true);
    const notices=await records(recipient,'accounts/'+recipient.id+'/notifications');
    assert.equal(notices.filter(n=>n.data.title==='New private message').length,1);
    assert.ok(!JSON.stringify(notices).includes(envelope.payload.content));
  });
  await done('protected typing expiry, block precedence, retained history and restored grant',async()=>{
    await edge(sender,'directTyping',{id,typing:true});assert.ok((await history(recipient)).typingMs>0);
    await new Promise(r=>setTimeout(r,5100));assert.equal((await history(recipient)).typingMs,0);
    await edge(recipient,'setConversationBlock',{id,blocked:true});
    assert.equal((await history(recipient)).rows.length,1);await edge(sender,'directTyping',{id,typing:true},403);
    await edge(sender,'sendMessage',{id,content:'Unavailable',operationId:randomUUID()},403);
    await edge(recipient,'setConversationBlock',{id,blocked:false});assert.equal((await history(sender)).conversation.canSend,true);
  });
  await done('per-account hide, submitted evidence and 24-hour tombstones',async()=>{
    await edge(recipient,'reportMessage',{id,messageId:mid,reason:'Inappropriate content',evidence:envelope.payload.content});
    await edge(recipient,'deleteDirectMessage',{id,messageId:mid,scope:'everyone'},403);
    await edge(recipient,'deleteDirectMessage',{id,messageId:mid,scope:'me'});assert.equal((await history(recipient)).rows.length,0);
    assert.equal((await history(sender)).rows[0].body,envelope.payload.content);
    await edge(sender,'deleteDirectMessage',{id,messageId:mid,scope:'everyone'});assert.equal((await history(sender)).rows[0].body,null);
    const [report]=await sql`select id,data->>'assignedTo' reviewer from public.campus_records where collection='reports' and data->>'messageId'=${mid}`;
    assert.equal((await records(sender,'reports',report.id)).length,0);
    const [assigned]=await sql`select email from auth.users where id=${report.reviewer}`;
    const reviewer=await signIn(assigned.email);
    assert.equal((await records(reviewer,'reports',report.id))[0].data.snapshot,envelope.payload.content);
    const unassigned=admin.id===reviewer.id?await make('Second reviewer','Admin'):admin;
    assert.equal((await records(unassigned,'reports',report.id)).length,0);
    const old=await send(sender,'Previous semester discussion');
    await sql`update campus_private.direct_messages set sent_at=clock_timestamp()-interval '24 hours' where pair=${id} and id=${old.id}`;
    await edge(sender,'deleteDirectMessage',{id,messageId:old.id,scope:'everyone'},403);
  });
  await done('bounded history pages and concurrent submissions',async()=>{
    for(let i=0;i<31;i+=2)await Promise.all([send(sender,'Poster note '+i),send(recipient,'Reviewer note '+(i+1))]);
    const first=await history(recipient),second=await history(recipient,{cursor:first.cursor});
    assert.equal(first.rows.length,30);assert.ok(second.rows.length>=2);
    assert.equal(new Set([...first.rows,...second.rows].map(r=>r.id)).size,first.rows.length+second.rows.length);
  });
  await done('private file validation, byte integrity, range access and revocation',async()=>{
    const pdf=await samplePdf(2000000),f=await upload('Poster.pdf',pdf);
    const docs=[];
    for(const ext of ['docx','pptx','xlsx']){const bytes=await readFile(new URL('./fixtures/academic.'+ext,import.meta.url));docs.push([await upload('Notes.'+ext,bytes),bytes]);}
    const png=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGYBAAAOAAgq0OO4AAAAAElFTkSuQmCC','base64');
    docs.push([await upload('Sketch.png',png),png]);
    const m=await edge(sender,'sendMessage',{id,operationId:randomUUID(),content:'',files:[f.id,...docs.map(([u])=>u.id)]});
    for(const [u,bytes] of [[f,pdf],...docs]){
      const response=await http('/functions/v1/campus',recipient,{action:'directFileDelivery',data:{id,messageId:m.id,fileId:u.id}});
      assert.equal(response.status,200);assert.equal(digest(Buffer.from(await response.arrayBuffer())),digest(bytes));
    }
    const target={id,messageId:m.id,fileId:f.id};
    for(const actor of [other,admin])await edge(actor,'directFileDelivery',target,403);
    const range=await fetch(new URL('/functions/v1/campus/direct-preview?'+new URLSearchParams({id,messageId:m.id,version:f.id}),cfg.API_URL),{headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+recipient.token,Range:'bytes=0-15'}});
    assert.equal(range.status,206);assert.equal(range.headers.get('etag'),'"sha256-'+digest(pdf)+'"');assert.deepEqual(Buffer.from(await range.arrayBuffer()),pdf.subarray(0,16));
    const raw=await http('/storage/v1/object/authenticated/direct-files/'+f.path,recipient);
    assert.ok([400,403,404].includes(raw.status));await raw.body?.cancel();
    await edge(recipient,'setConversationBlock',{id,blocked:true});
    const blocked=await http('/functions/v1/campus',recipient,{action:'directFileDelivery',data:target});assert.equal(blocked.status,200);await blocked.body?.cancel();
    await edge(recipient,'setConversationBlock',{id,blocked:false});
    await edge(recipient,'deleteDirectMessage',{id,messageId:m.id,scope:'me'});await edge(recipient,'directFileDelivery',target,404);
    await edge(sender,'deleteDirectMessage',{id,messageId:m.id,scope:'everyone'});await edge(sender,'directFileDelivery',target,404);
    const invalid=await upload('Invalid.pdf',Buffer.from('Ordinary synthetic text.'));
    await edge(sender,'sendMessage',{id,operationId:randomUUID(),content:'',files:[invalid.id]},400);
    await edge(sender,'stageDirectFile',{id,filename:'Too large.pdf',size:2000001,digest:digest(pdf)},400);
  });
  await done('JPEG, restricted Storage capabilities and abandoned staging',()=>verifyStaging(mid));
  await done('immutable attachment associations, format checks and concurrent removal',async()=>{
    const clean=Buffer.from(JPEG,'base64');
    for(const suffix of ['jpg','png','docx','pptx','xlsx']){
      const f=await upload('Invalid.'+suffix,Buffer.from('Harmless text with the wrong format.'));
      await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:[f.id]},400);
    }
    const f=await upload('Seminar.jpg',clean),message=await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:[f.id]});
    await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:[f.id]},409);
    await edge(sender,'sendMessage',{id,content:'',operationId:randomUUID(),files:Array.from({length:6},()=>randomUUID())},400);
    const file={id,messageId:message.id,fileId:f.id};
    const device=await signIn(recipient.email);
    await expect(http('/auth/v1/logout?scope=local',device,{}),204);
    await edge(device,'directFileAccess',file,401);
    const [download,removal]=await Promise.all([
      http('/functions/v1/campus',recipient,{action:'directFileDelivery',data:file}),
      http('/functions/v1/campus',sender,{action:'deleteDirectMessage',data:{id,messageId:message.id,scope:'everyone'}}),
    ]);
    assert.equal(removal.status,200);await removal.body?.cancel();
    if(download.status===200)assert.deepEqual(Buffer.from(await download.arrayBuffer()),clean);
    else {assert.equal(download.status,404);await download.body?.cancel();}
    await edge(recipient,'directFileAccess',file,404);await edge(sender,'directFileAccess',file,404);
  });
  await done('revoked Auth session and current participant positive control',async()=>{
    const device=await signIn(sender.email);
    await expect(http('/auth/v1/logout?scope=local',device,{}),204);
    await edge(device,'directHistory',{id},401);
    assert.equal((await records(device,'conversations',id)).length,0);
    assert.ok((await history(sender)).conversation.granted);
  });
  }
  await done('atomic sender cap, competing withdrawal and eligible Student-to-Student messaging',async()=>{
    const actor=await make('Reading group organiser','Student');
    const peers=[sender,other,recipient];
    for(let i=0;i<8;i++)peers.push(await make('Research colleague '+i,'Student'));
    for(const peer of peers.slice(0,9))await ask(actor,peer,'Could we compare notes?');
    const responses=await Promise.all(peers.slice(9).map(peer=>http('/functions/v1/campus',actor,{action:'openConversation',data:{peerId:peer.id,intro:'Discuss the poster session?'}})));
    assert.deepEqual(responses.map(r=>r.status).sort(),[200,429]);for(const r of responses)await r.body?.cancel();
    const pending=await ask(actor,sender,'');
    const requestId=(await edge(actor,'directHistory',pending)).conversation.requestId;
    const decisions=await Promise.all([[actor,'withdraw'],[sender,'accept']].map(([who,decision])=>http('/functions/v1/campus',who,{action:'respondMessageRequest',data:{...pending,requestId,decision}})));
    assert.deepEqual(decisions.map(r=>r.status).sort(),[200,403]);for(const r of decisions)await r.body?.cancel();
    const pair=await ask(other,sender,'Discuss the library workshop?');
    await edge(sender,'respondMessageRequest',{...pair,decision:'accept'});
    await edge(other,'sendMessage',{...pair,content:'I reserved a table on Thursday.',operationId:randomUUID()});
  });
  await done('rejection cooldown, withdrawal and eligible Alumni-to-Alumni conversation',async()=>{
    const alumni=await make('Architecture alumna','Alumni');
    const pair=await ask(alumni,recipient,'Could we compare our workshop plans?');
    const original=(await edge(recipient,'directHistory',pair)).conversation.requestId;
    await edge(recipient,'respondMessageRequest',{...pair,requestId:original,decision:'reject'});
    await edge(alumni,'openConversation',{peerId:recipient.id,intro:'New workshop?'},409);
    await sql`update campus_private.direct_requests set decided_at=clock_timestamp()-interval '72 hours' where id=${original}`;
    await ask(alumni,recipient,'Discuss our next workshop?');
    const second=(await edge(alumni,'directHistory',pair)).conversation.requestId;
    await edge(alumni,'respondMessageRequest',{...pair,requestId:second,decision:'withdraw'});
    await ask(alumni,recipient,'Discuss our summer workshop?');
    const third=(await edge(recipient,'directHistory',pair)).conversation.requestId;
    await edge(recipient,'respondMessageRequest',{...pair,requestId:third,decision:'accept'});
    await edge(alumni,'sendMessage',{...pair,operationId:randomUUID(),content:'Thursday works for me.'});
    assert.deepEqual((await sql`select state from campus_private.direct_requests where pair=${pair.id} order by created_at,id`).map(r=>r.state),['Rejected','Withdrawn','Accepted']);
  });
  await done('send versus block and monotonically visible deletion during read',async()=>{
    const op=randomUUID(),text='Reserve the seminar room.';
    const issue=(who,action,data)=>http('/functions/v1/campus',who,{action,data});
    const [sent,blocked]=await Promise.all([
      issue(sender,'sendMessage',{id,content:text,operationId:op}),
      issue(recipient,'setConversationBlock',{id,blocked:true}),
    ]);
    assert.equal(blocked.status,200);await blocked.body?.cancel();
    assert.ok([200,403].includes(sent.status));await sent.body?.cancel();
    const [n]=await sql`select count(*)::int n from campus_private.direct_messages where pair=${id} and body=${text}`;
    assert.equal(n.n,sent.status===200?1:0);
    await edge(sender,'sendMessage',{id,operationId:randomUUID(),content:'After the block'},403);
    await edge(recipient,'setConversationBlock',{id,blocked:false});
    const message=await send(sender,'Review the updated bibliography.');
    const token=(await history(recipient)).rows.find(m=>m.id===message.id).ack;
    const [del,ack]=await Promise.all([
      issue(sender,'deleteDirectMessage',{id,messageId:message.id,scope:'everyone'}),
      issue(recipient,'markConversationRead',{id,state:'Read',tokens:[token]}),
    ]);
    assert.equal(del.status,200);assert.equal(ack.status,200);
    await del.body?.cancel();await ack.body?.cancel();
    assert.equal((await history(recipient)).rows.find(m=>m.id===message.id).body,null);
    assert.equal((await history(sender)).rows.find(m=>m.id===message.id).removed,true);
  });
  await done('independent Realtime personal topic authorization',async()=>{
    // A cold tenant can take longer than the historic 15-second socket budget.
    const started=Date.now();
    assert.equal(await socketJoin(cfg,recipient.token,'campus-user-'+recipient.id,45000),'ok');
    console.log('Observed participant topic acknowledgment in',Date.now()-started,'ms');
    assert.equal(await socketJoin(cfg,other.token,'campus-user-'+recipient.id,45000),'error');
  });
  }
  }
  if(failures.length) {console.log('FAILED groups:',failures.length);process.exitCode=1;}
}finally{await sql.end();}

async function seedReview(){
  const owner=await make('Amina Qureshi','Student'),peer=await make('Omar Raza','Alumni'),applicant=await make('Hira Shah','Alumni'),fresh=await make('Maryam Amin','Student');
  const {id}=await edge(owner,'openConversation',{peerId:peer.id,intro:'Would you review my campus research poster?'});
  await edge(peer,'respondMessageRequest',{id,decision:'accept'});
  await edge(peer,'sendMessage',{id,operationId:randomUUID(),content:'Shall we review the methods section first?'});
  const bytes=await samplePdf(),f=await edge(owner,'stageDirectFile',{id,filename:'Research poster.pdf',size:bytes.length,digest:digest(bytes)});
  const response=await fetch(new URL('/storage/v1/object/direct-files/'+f.path,cfg.API_URL),{method:'POST',headers:{apikey:cfg.PUBLISHABLE_KEY,Authorization:'Bearer '+owner.token,'Content-Type':f.mime},body:bytes});
  assert.equal(response.status,200);await response.body?.cancel();
  await edge(owner,'sendMessage',{id,operationId:randomUUID(),content:'Here is the poster for our review.',files:[f.id]});
  await edge(applicant,'openConversation',{peerId:owner.id,intro:'Could we compare our semester reading lists?'});
  const mentor=await make('Sana Mir','Alumni'),decline=await make('Ali Zaman','Student');
  await edge(mentor,'setMentorshipAvailability',{available:true});
  const mentorship=await edge(owner,'requestMentorship',{categoryId:'08000000-0000-4000-8000-000000000053',mentorId:mentor.id,subject:'Campus poster presentation',purpose:'Discuss the methods review for the poster.',guidance:'Advice about presenting results.'});
  await edge(mentor,'respondMentorship',{id:mentorship.id,revision:1,action:'accept'});
  const mentoring=await edge(owner,'openConversation',{peerId:mentor.id});
  await edge(mentor,'sendMessage',{...mentoring,operationId:randomUUID(),content:'Let us review the research question at our next mentorship meeting.'});
  await edge(decline,'openConversation',{peerId:owner.id,intro:'Would you like to discuss the reading group?'});
  const colleague=await make('Mariam Zahid','Student');
  const archive=await edge(owner,'openConversation',{peerId:colleague.id,intro:'Discuss the reading list?'});
  await edge(colleague,'respondMessageRequest',{...archive,decision:'accept'});
  const older=await edge(owner,'sendMessage',{...archive,operationId:randomUUID(),content:'We finished the literature review last week.'});
  await sql`update campus_private.direct_messages set sent_at=clock_timestamp()-interval '25 hours' where pair=${archive.id} and id=${older.id}`;
  // A stale private target is accessible only as a notification owned by this actor.
  const staleAlert={actorId:peer.id,type:'conversation',targetId:id,title:'Earlier conversation update',body:'Open Messages to see the update.',read:false,createdAt:Date.now(),readAt:null};
  await sql`insert into public.campus_records(collection,id,data) values(${'accounts/'+fresh.id+'/notifications'},${randomUUID()},${JSON.stringify(staleAlert)}::text::jsonb)`;
  await writeFile('phase14-review.json',JSON.stringify({sender:owner.email,recipient:peer.email,requestActor:applicant.email,fresh:fresh.email,id}),{mode:0o600});
  pass('production review fixtures');
}

async function visibility(){
  const student=await make('Student librarian','Student'),alum=await make('Library mentor','Alumni');
  let pair;
  await done('concurrent introductions retain one canonical pair, introduction and request notification',async()=>{
    const candidates=['Compare our library notes?','Discuss the reading list?'];
    const requests=await Promise.all(candidates.map(intro=>edge(student,'openConversation',{peerId:alum.id,intro})));
    assert.equal(requests[0].id,requests[1].id);
    pair=requests[0].id;
    const states=await sql`select id,intro,state from campus_private.direct_requests where pair=${pair}`;
    assert.equal(states.length,1);assert.ok(candidates.includes(states[0].intro));assert.equal(states[0].state,'Pending');
    const notices=await records(alum,'accounts/'+alum.id+'/notifications');
    assert.equal(notices.filter(n=>n.data.targetId===pair&&n.data.title==='New message request').length,1);
    await edge(alum,'respondMessageRequest',{id:pair,requestId:states[0].id,decision:'accept'});
  });
  await done('concurrent devices converge on read, unread and participant-specific preview',async()=>{
    const second=await signIn(alum.email);
    const history=actor=>edge(actor,'directHistory',{id:pair});
    const inbox=actor=>edge(actor,'listDirectConversations',{filter:'All'});
    const first=await edge(student,'sendMessage',{id:pair,operationId:randomUUID(),content:'Original reading list.'});
    const latter=await edge(student,'sendMessage',{id:pair,operationId:randomUUID(),content:'Updated reading list.'});
    const [a,b]=await Promise.all([history(alum),history(second)]);
    const token=(page,id)=>page.rows.find(m=>m.id===id).ack;
    const mark=(who,state,tokens)=>edge(who,'markConversationRead',{id:pair,state,tokens});
    await Promise.all([mark(alum,'Read',[token(a,first.id)]),mark(second,'Delivered',[token(b,first.id),token(b,latter.id)])]);
    assert.equal((await edge(alum,'directUnread',{})).unread,1);
    assert.equal((await inbox(second)).rows.find(r=>r.id===pair).unread,1);
    await edge(alum,'deleteDirectMessage',{id:pair,messageId:latter.id,scope:'me'});
    assert.equal((await inbox(second)).rows.find(r=>r.id===pair).preview,'Original reading list.');
    assert.equal((await inbox(student)).rows.find(r=>r.id===pair).preview,'Updated reading list.');
    assert.equal((await edge(second,'directUnread',{})).unread,0);
    assert.equal((await history(second)).rows.some(x=>x.id===latter.id),false);
    const before=await history(student);
    assert.equal(before.rows.find(x=>x.id===first.id).read,true);
    assert.equal(before.rows.find(x=>x.id===latter.id).read,false);
    const independent=await signIn(alum.email);
    assert.equal((await history(independent)).rows.some(x=>x.id===latter.id),false);
    await edge(student,'deleteDirectMessage',{id:pair,messageId:first.id,scope:'everyone'});
    assert.equal((await inbox(independent)).rows.find(r=>r.id===pair).preview,'Message deleted');
    await sql`update campus_private.direct_messages set sent_at=clock_timestamp()-interval '25 hours' where pair=${pair} and id=${first.id}`;
    await edge(student,'deleteDirectMessage',{id:pair,messageId:first.id,scope:'everyone'},403);
  });
}
