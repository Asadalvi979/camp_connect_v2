// Exercise live subscriptions with an isolated fixture identity. Test markers
// delimit committed events on the same personal channel as the production trigger.
import assert from 'node:assert/strict';
import {randomUUID,createHash} from 'node:crypto';
import postgres from 'postgres';
import {writeFile,readFile} from 'node:fs/promises';
import {localTarget,fixturePassword} from './local-target.mjs';
import {fixtureAccount} from './synthetic-account.mjs';
import {catalogIds,studentSelection} from './synthetic-catalog.mjs';

const cfg=await localTarget(), password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:1,prepare:false,connect_timeout:10,connection:{statement_timeout:10000},onnotice(){}});
const id=randomUUID(), email='p09-'+id+'@student.riphahsahiwal.edu.pk';
let socket,stage='setup';

async function http(path,token,body,operator=false){
  const key=operator?cfg.SERVICE_ROLE_KEY:cfg.PUBLISHABLE_KEY;
  return fetch(new URL(path,cfg.API_URL),{method:body?'POST':'GET',redirect:'error',signal:AbortSignal.timeout(30000),
    headers:{apikey:key,...(token?{authorization:'Bearer '+token}:{}),'content-type':'application/json'},
    body:body?JSON.stringify(body):undefined});
}
async function json(response,label='service request'){
  const r=await response;
  if(!r.ok){
    const error=await r.json().catch(()=>null);
    const correlation=typeof error?.requestId==='string' && /^[0-9a-f-]{36}$/i.test(error.requestId)?error.requestId:'unavailable';
    console.error('Request failed',label,'HTTP',r.status,'correlation',correlation);
    throw Error('HTTP '+r.status);
  }
  return r.json();
}
const login=address=>json(http('/auth/v1/token?grant_type=password',null,{email:address,password}));
const edge=(actor,action,data)=>json(http('/functions/v1/campus',actor.access_token,{action,data}),action);

function channel(token,topic){
  const url=new URL('/realtime/v1/websocket',cfg.API_URL);
  url.protocol='ws:';url.searchParams.set('apikey',cfg.PUBLISHABLE_KEY);url.searchParams.set('vsn','1.0.0');
  const ws=new WebSocket(url), queue=[];
  let waiter,closed=false;
  ws.onopen=()=>ws.send(JSON.stringify({topic:'realtime:'+topic,event:'phx_join',ref:'1',join_ref:'1',
    payload:{config:{private:true,broadcast:{self:false,ack:false},presence:{enabled:false},postgres_changes:[]},access_token:token}}));
  ws.onmessage=({data})=>{queue.push(JSON.parse(data));waiter?.();};
  ws.onclose=()=>{closed=true;waiter?.();};
  ws.onerror=()=>{closed=true;waiter?.();};
  async function until(matches){
    const deadline=Date.now()+15000;
    while(true){
      while(queue.length){const msg=queue.shift();if(matches(msg))return msg;}
      if(closed)throw Error('socket closed');
      if(Date.now()>=deadline)throw Error('event timeout');
      await new Promise(resolve=>{
        const timer=setTimeout(resolve,deadline-Date.now());
        waiter=()=>{clearTimeout(timer);resolve();};
      });
      waiter=null;
    }
  }
  return {close:()=>ws.close(),until,topic};
}
async function connect(token){
  const started=Date.now();
  const conn=channel(token,'campus-user-'+id);
  try {
    const reply=await conn.until(m=>m.event==='phx_reply'&&m.ref==='1');
    assert.equal(reply.payload.status,'ok');
    console.log('Observed authenticated personal-topic ACK after',Date.now()-started,'ms');
    // A Phoenix join ACK can precede readiness of the logical replication sender.
    const start=Date.now();
    while(Date.now()-start<20000){
      const [r]=await sql`select exists(select from pg_replication_slots s join pg_stat_replication p on p.pid=s.active_pid
        where s.slot_type='logical' and s.plugin='pgoutput' and s.database=current_database()
          and starts_with(s.slot_name,'supabase_realtime_messages_replication_slot') and p.state='streaming') ready`;
      if(r.ready){console.log('Observed Realtime WAL sender streaming after',Date.now()-start,'ms');return conn;}
      await new Promise(resolve=>setTimeout(resolve,200));
    }
    throw Error('replication readiness timeout');
  }
  catch(error){conn.close();throw error;}
}
async function barrier(){
  const marker=randomUUID(), observed=[];
  await sql`select realtime.send(${sql.json({marker})}::jsonb,'p09_checkpoint',${socket.topic},true)`;
  const received={broadcast:0,checkpoint:0,system:0};
  try {await socket.until(m=>{
    if(m.event==='system')received.system++;
    if(m.event!=='broadcast')return false;
    received.broadcast++;
    if(m.payload.event==='p09_checkpoint')received.checkpoint++;
    if(m.payload.event==='changed')observed.push(m.payload.payload);
    return m.payload.event==='p09_checkpoint'&&m.payload.payload.marker===marker;
  });}catch(error){
    const [row]=await sql`select count(*)::int n from realtime.messages where topic=${socket.topic} and event='p09_checkpoint' and payload->>'marker'=${marker}`;
    console.error('Checkpoint diagnostics',JSON.stringify({...received,committedMarkers:row.n}));
    throw error;
  }
  return observed;
}
try{
  const admin=await login('p03-admin@campconnect.invalid'),owner=await login('p03-student@student.riphahsahiwal.edu.pk');
  await json(http('/auth/v1/admin/users',cfg.SERVICE_ROLE_KEY,{id,email,password,email_confirm:true},true));
  const {departmentId,programId,semesterId}=studentSelection();
  await sql.begin(async tx=>{
    await fixtureAccount((q,v)=>tx.unsafe(q,v),{uid:id,details:{name:'Synthetic Realtime reader'}});
    await tx`insert into campus_private.academic_assignments(uid,department_id,program_id,semester_id,verified_by)
        values(${id},${departmentId},${programId},${semesterId},${admin.user.id})`;
  });
  let reader=await login(email);
  const group=(await edge(admin,'createCommunity',{operationId:id,name:'Socket review '+id.slice(0,8),description:'Local confidentiality rehearsal.',
    rules:'Synthetic review only.',categoryId:'08000000-0000-4000-8000-000000000052',departmentId,audience:'Department',privacy:'Private'})).id;
  async function decide(actor,decision){
    const [m]=await sql`select revision::int from campus_private.community_memberships where community_id=${group} and uid=${actor.user.id}`;
    await edge(admin,'decideMembership',{communityId:group,memberId:actor.user.id,revision:m.revision,decision,reason:'Synthetic review'});
  }
  async function admit(actor){
    await edge(actor,'setCommunityMembership',{communityId:group,join:true});
    await decide(actor,'approve');
  }
  async function verify(label,permitted){
    stage=label;
    await barrier();
    const operation=randomUUID();
    const post=createHash('sha256').update(owner.user.id+':'+operation).digest('hex');
    const [account]=await sql`select epoch::int from campus_private.accounts where uid=${owner.user.id}`;
    const publishedAt=Date.now();
    const receipt=await edge(owner,'submitDraft',{kind:'post',owner:owner.user.id,epoch:account.epoch,operation,
      payload:{communityId:group,title:'',content:'Synthetic ordering probe.'}});
    assert.equal(receipt.id,post);
    const events=await barrier();
    assert.equal(events.length>0,permitted);
    for(const event of events){
      // Pinned Realtime adds a fresh message ID to every empty JSON object.
      assert.deepEqual(Object.keys(event),['id']);
      const [message]=await sql`select id::text from realtime.messages where id=${event.id} and topic=${socket.topic} and event='changed'`;
      assert.equal(message?.id,event.id);
    }
    const rows=await json(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id',collection:'eq.communities/'+group+'/posts',id:'eq.'+post}),reader.access_token));
    assert.equal(rows.length,permitted?1:0);
    console.log('Observed confirmed write,',events.length,'opaque signals and',rows.length,'authorized rows within',Date.now()-publishedAt,'ms');
    console.log('PASSED',label);
  }
  await admit(owner);await admit(reader);
  stage='initial personal subscription';socket=await connect(reader.access_token);
  await verify('approved reader receives opaque event and can fetch new post',true);
  socket.close();
  reader=await json(http('/auth/v1/token?grant_type=refresh_token',null,{refresh_token:reader.refresh_token}));
  stage='refreshed subscription';socket=await connect(reader.access_token);
  await verify('refreshed token reconnects and receives ordered delivery',true);
  if(process.argv.includes('--community-recovery')){
    for(let attempt=1;attempt<=3;attempt++){
      stage='disconnected commit and protected reconciliation '+attempt;
      socket.close();
      const operation=randomUUID(), expected=createHash('sha256').update(owner.user.id+':'+operation).digest('hex');
      const [account]=await sql`select epoch::int from campus_private.accounts where uid=${owner.user.id}`;
      const frozen={kind:'post',owner:owner.user.id,epoch:account.epoch,operation,
        payload:{communityId:group,title:'',content:'Synthetic offline receipt.'}};
      // Persist before sending. This guarded workspace contains only synthetic
      // payloads. Never store the session token or create a replacement operation.
      const journal='phase09b-'+operation+'.json';
      await writeFile(journal,JSON.stringify(frozen),{flag:'wx',mode:0o600});
      const envelope=JSON.parse(await readFile(journal,'utf8'));
      const before=await edge(owner,'resolveDraft',envelope);
      assert.deepEqual(before,{confirmed:false});
      console.log('Observed pending operation',operation.slice(0,8),'without a prior receipt');
      stage='disconnected case '+attempt+' initial submitDraft';
      let committed;
      try {
        committed=await edge(owner,'submitDraft',envelope);
      } catch(error) {
        const [state]=await sql`select
          exists(select from public.campus_records where collection='draftReceipts' and id=${operation}) receipt,
          exists(select from public.campus_records where collection=${'communities/'+group+'/posts'} and id=${expected}) published`;
        console.error('Uncertain operation',operation.slice(0,8),'receipt',state.receipt,'post',state.published);
        throw error;
      }
      stage='disconnected case '+attempt+' committed receipt lookup';
      assert.equal(committed.id,expected);
      assert.deepEqual(await edge(owner,'resolveDraft',envelope),committed);
      const read=()=>json(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id',collection:'eq.communities/'+group+'/posts',id:'eq.'+expected}),reader.access_token));
      stage='disconnected case '+attempt+' protected REST read';
      assert.deepEqual(await read(),[{id:expected}]);
      stage='disconnected case '+attempt+' reconnect and checkpoint';
      socket=await connect(reader.access_token);
      await barrier();
      assert.deepEqual(await read(),[{id:expected}]);
      stage='disconnected case '+attempt+' original-operation replay';
      assert.deepEqual(await edge(owner,'submitDraft',envelope),committed);
      console.log('PASSED disconnected commit and protected reconciliation',attempt);
    }
    await edge(reader,'setCommunityMembership',{communityId:group,join:false});
    await verify('voluntary leave denies delivery and recovery reads',false);
    await admit(reader);await verify('review after leave restores both paths',true);
  }
  await decide(reader,'remove');await verify('existing socket after membership removal',false);
  await admit(reader);await verify('reviewed readmission restores delivery',true);
  await sql`update campus_private.academic_assignments set department_id=${catalogIds.otherDepartment},
    program_id=${catalogIds.otherProgram},semester_id='08000000-0000-4000-8000-000000000040' where uid=${id}`;
  await verify('existing socket after department transfer',false);
  await sql`update campus_private.academic_assignments set department_id=${departmentId},program_id=${programId},semester_id=${semesterId} where uid=${id}`;
  await verify('return to department keeps previous approval revoked',false);
  await admit(reader);
  await verify('fresh private approval after department return restores delivery',true);
  if(process.argv.includes('--community-recovery')){
    const pending=await login('p03-pending@campconnect.invalid');
    const memberSocket=socket;
    socket=channel(pending.access_token,'campus-user-'+pending.user.id);
    const ownAck=await socket.until(m=>m.event==='phx_reply'&&m.ref==='1');
    assert.equal(ownAck.payload.status,'ok');
    const active=reader;
    reader=pending;
    await verify('pending account on its own topic cannot receive community content or recover rows',false);
    socket.close();socket=memberSocket;reader=active;
    await verify('switch back to approved account restores protected reads and delivery',true);
    const archived=await edge(admin,'createCommunity',{operationId:randomUUID(),name:'Archive test '+id.slice(0,8),
      description:'Synthetic archive exercise.',rules:'Test only.',categoryId:'08000000-0000-4000-8000-000000000052',audience:'Campus',privacy:'General'});
    for(const actor of [owner,reader])await edge(actor,'setCommunityMembership',{communityId:archived.id,join:true});
    const post=await edge(owner,'publishPost',{communityId:archived.id,title:'',content:'Synthetic archive test.',operationId:randomUUID()});
    const read=()=>json(http('/rest/v1/campus_records?'+new URLSearchParams({select:'id',collection:'eq.communities/'+archived.id+'/posts',id:'eq.'+post.postId}),reader.access_token));
    assert.equal((await read()).length,1);
    await barrier();
    await edge(admin,'communityStatus',{communityId:archived.id,revision:1,status:'Archived',reason:'Synthetic archive test.'});
    const wakeups=await barrier();
    for(const wakeup of wakeups)assert.deepEqual(Object.keys(wakeup),['id']);
    assert.deepEqual(await read(),[]);
    const denied=await http('/functions/v1/campus',owner.access_token,{action:'publishPost',data:{communityId:archived.id,title:'',content:'After archive',operationId:randomUUID()}});
    assert.equal(denied.status,403);
    console.log('PASSED archive invalidates the open view, denies publication and denies recovery reads');
  }
  await sql`update campus_private.accounts set status='Suspended',epoch=epoch+1,version=version+1 where uid=${id}`;
  await verify('existing socket after account suspension',false);
}catch(error){
  console.error('FAILED',stage,/^(HTTP \d+|event timeout|replication readiness timeout|socket closed)$/.test(error.message)?error.message:error.code??error.name,
    error.stack?.match(/phase09-events\.mjs:\d+/)?.[0]??'');
  process.exitCode=1;
}finally{socket?.close();await sql.end();}
