import test from 'node:test';
import {randomUUID} from 'node:crypto';
import {withinDeletionWindow} from '../functions/campus/direct_access.mjs';
import {assert,ok,user,denied,sql} from './database.mjs';
test('FR-104 sender cap, recipient cooldown, independent withdrawal and stale decision',async()=>{
  const a=await user('Applicant');
  const peers=[],requests=[];
  for(let i=0;i<11;i++){const b=await user('Reader'+i);peers.push(b);
    if(i<10)requests.push((await ok('openConversation',a,{peerId:b.uid,intro:'Exchange notes?'})).id);}
  await denied('openConversation',a,{peerId:peers[10].uid,intro:'Discuss readings?'},'RESOURCE_EXHAUSTED');
  const old=(await ok('directHistory',a,{id:requests[0]})).conversation.requestId;
  await ok('respondMessageRequest',a,{id:requests[0],requestId:old,decision:'withdraw'});
  const next=await ok('openConversation',a,{peerId:peers[0].uid,intro:'New seminar?'});
  const current=(await ok('directHistory',peers[0],next)).conversation.requestId;
  assert.notEqual(current,old);
  await denied('respondMessageRequest',peers[0],{...next,requestId:old,decision:'accept'},'FAILED_PRECONDITION');
  await ok('respondMessageRequest',peers[0],{...next,requestId:current,decision:'reject'});
  await denied('openConversation',a,{peerId:peers[0].uid,intro:'Again?'},'FAILED_PRECONDITION');
  await sql.query("update campus_private.direct_requests set decided_at=clock_timestamp()-interval '72 hours' where id=$1",[current]);
  assert.equal((await ok('openConversation',a,{peerId:peers[0].uid,intro:'New session?'})).id,requests[0]);
});
test('FR-060,116 account hides, guessed receipts, double block and deletion',async()=>{
  const a=await user('A','Active',false,'Alumni'),b=await user('B','Active',false,'Alumni');
  const {id}=await ok('openConversation',a,{peerId:b.uid,intro:'Mentor exchange?'});
  await ok('respondMessageRequest',b,{id,decision:'accept'});
  const payload={id,content:'Can we review the proposal?',operationId:randomUUID()};
  const m=await ok('sendMessage',a,payload);
  await denied('sendMessage',a,{...payload,content:'different'},'ALREADY_EXISTS');
  await ok('markConversationRead',b,{id,state:'Read',tokens:[randomUUID()]});
  assert.equal((await ok('directHistory',a,{id})).rows[0].read,false);
  for(const actor of [a,b]) await ok('setConversationBlock',actor,{id,blocked:true});
  await ok('setConversationBlock',b,{id,blocked:false});
  assert.equal((await ok('directHistory',b,{id})).conversation.canSend,false);
  await ok('setConversationBlock',a,{id,blocked:false});
  await ok('deleteDirectMessage',b,{id,messageId:m.id,scope:'me'});
  assert.equal((await ok('directUnread',b,{})).unread,0);
  assert.equal((await ok('directHistory',b,{id})).rows.length,0);
  assert.equal((await ok('directHistory',a,{id})).rows.length,1);
  await ok('deleteDirectMessage',a,{id,messageId:m.id,scope:'everyone'});
  assert.equal((await ok('directHistory',a,{id})).rows[0].body,null);
});

test('FR-117 global removal excludes exactly 24 hours by the server clock',async()=>{
  const predicate=withinDeletionWindow('sent_at','checked_at');
  const {rows}=await sql.query(`select ${predicate} allowed from (
    select sent_at, sent_at+interval '24 hours'+offset_us*interval '1 microsecond' checked_at
    from (values ('2026-12-01 12:00:00Z'::timestamptz)) sent(sent_at)
    cross join (values(-1),(0),(1)) ticks(offset_us)
  ) boundary order by checked_at`);
  assert.deepEqual(rows.map(r=>r.allowed),[true,false,false]);
});
