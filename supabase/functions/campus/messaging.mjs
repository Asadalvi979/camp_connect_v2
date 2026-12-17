import {createHash,randomUUID} from 'node:crypto';
import {db} from './database.mjs';
import {query,access,signal,touch,fields,identifier,requiredText,uuid,fail,withinDeletionWindow} from './direct_access.mjs';
import {bindDirectFiles} from './direct_files.mjs';
import {notifyEvent} from './notifications.mjs';
const hash=s=>createHash('sha256').update(s).digest('hex');
const notify=(peer,actor,id,title)=>db.runTransaction(tx=>{
  notifyEvent(tx,peer,actor,'conversation',id,title,'Open Messages to see the update.');
});
const projection=a=>({id:a.id,peer:a.peer,name:a.available?a.name:'Unavailable member',role:a.available?a.role:'',
  granted:a.granted,canSend:a.granted&&a.available&&!a.blocked,available:a.available,blocked:a.blocked,ownBlock:a.own_block,
  state:a.request_state,requestId:a.request_id,intro:a.intro,incoming:a.requester===a.peer,requestedAt:a.requested_at});

export async function getConversationContact({auth,data}){
  const a=await access(auth,data.id);
  if(!a.available)fail('not-found','Member profile unavailable.');
  const card=(await db.doc('profiles/'+a.peer).get()).data()??{};
  return {name:a.name,category:a.role,department:card.department??'',bio:card.bio??'',skills:card.skills??''};
}
export async function listMessagingMembers({auth,data}){
  const term=data.term??'';
  if(typeof term!=='string'||term.length>150)fail('invalid-argument','Shorten the member search.');
  if(data.cursor!=null&&!uuid(data.cursor))fail('invalid-argument','Invalid page.');
  const members=await query(`select a.uid id,p.data->>'name' name,a.role category,p.data->>'department' department
    from campus_private.accounts a join public.campus_records p on p.collection='profiles' and p.id=a.uid::text
    where a.uid<>$1 and a.status='Active' and a.role in ('Student','Alumni') and ($2::uuid is null or a.uid>$2)
      and strpos(lower(concat_ws(' ',p.data->>'name',p.data->>'department')),lower($3))>0
      and not exists(select from campus_private.direct_access d where d.viewer=$1 and d.peer=a.uid and d.blocked)
    order by a.uid limit 30`,[auth.uid,data.cursor??null,term.trim()]);
  return {members,cursor:members.length===30?members.at(-1).id:null};
}
export async function openConversation({auth,data}){
  fields(data,['peerId','intro']);
  const peer=data.peerId,uid=auth.uid;
  if(!uuid(peer)||peer===uid)fail('invalid-argument','Choose another campus member.');
  const [low,high]=[uid,peer].sort();
  const active=await query("select uid from campus_private.accounts where uid in ($1,$2) and role in ('Student','Alumni') and status='Active' order by uid for share",[low,high]);
  if(active.length!==2)fail('permission-denied','Member unavailable.');
  if((await query('select 1 from campus_private.direct_pair_holds where lo=$1 and hi=$2',[low,high])).length)
    fail('failed-precondition','This historical relationship requires review.');
  const id=hash(low+':'+high);
  await query('insert into campus_private.direct_pairs(id,low_uid,high_uid) values($1,$2,$3) on conflict(low_uid,high_uid) do nothing',[id,low,high]);
  const [p]=await query('select id from campus_private.direct_pairs where low_uid=$1 and high_uid=$2 for update',[low,high]);
  const a=await access(auth,p.id);
  if(a.blocked)fail('permission-denied','This contact is unavailable.');
  if(a.granted||a.request_state==='Pending'||(!data.intro&&a.request_state)){
    await query('select campus_private.refresh_direct_projection($1)',[p.id]);
    return {id:p.id};
  }
  const intro=requiredText(data.intro,500);
  const [limits]=await query(`select (select count(*) from campus_private.direct_requests where sender=$1 and state='Pending')>=pending_limit capped,
    exists(select from campus_private.direct_requests where pair=$2 and sender=$1 and state='Rejected' and decided_at+rejection_cooldown>clock_timestamp()) cooling
    from campus_private.direct_request_policy`,[uid,p.id]);
  if(!limits)fail('failed-precondition','Request policy unavailable.');
  if(limits.capped)fail('resource-exhausted','Resolve an outgoing request before sending another.');
  if(limits.cooling)fail('failed-precondition','Please wait until the rejection cooldown ends.');
  await query("insert into campus_private.direct_requests(pair,sender,recipient,intro,state) values($1,$2,$3,$4,'Pending')",[p.id,uid,peer,intro]);
  await touch(p.id);await notify(peer,uid,p.id,'New message request');
  return {id:p.id};
}
export async function respondMessageRequest({auth,data}){
  fields(data,['id','decision','requestId']);
  const a=await access(auth,data.id,{write:true});
  const state={accept:'Accepted',reject:'Rejected',withdraw:'Withdrawn'}[data.decision];
  if(!state)fail('invalid-argument','Choose a valid request action.');
  if(!a.available||a.blocked||a.request_state!=='Pending'||(state==='Withdrawn'?a.requester!==auth.uid:a.requester===auth.uid))
    fail('permission-denied','This request action is unavailable.');
  const legacyFirst=data.requestId==null && (await query('select count(*)::int n from campus_private.direct_requests where pair=$1',[a.id]))[0].n===1;
  if(!legacyFirst && data.requestId!==a.request_id)fail('failed-precondition','This request has changed. Refresh it.');
  await query('update campus_private.direct_requests set state=$2,decided_at=clock_timestamp() where id=$1',[a.request_id,state]);
  await touch(a.id);
  if(state!=='Withdrawn')await notify(a.peer,auth.uid,a.id,'Message request '+state.toLowerCase());
  return {saved:true,id:a.id};
}
export async function sendMessage({auth,data}){
  fields(data,['id','content','replyTo','operationId','files']);
  const a=await access(auth,data.id,{write:true,send:true});
  const ids=data.files??[];
  if(!Array.isArray(ids)||ids.length>5||ids.some(x=>!uuid(x))||new Set(ids).size!==ids.length)fail('invalid-argument','Choose up to five different attachments.');
  const body=ids.length&&data.content===''?'':requiredText(data.content,3000);
  const op=identifier(data.operationId),id=hash(auth.uid+':'+op),parent=data.replyTo==null?null:identifier(data.replyTo);
  const digest=hash(JSON.stringify([a.id,body,parent,ids])),ref=db.doc('directSendReceipts/'+id);
  const receipt=(await ref.get()).data();
  if(receipt){if(receipt.digest!==digest)fail('already-exists','This submission has different content.');return {messageId:id,id};}
  if(parent&&!(await query(`select from campus_private.direct_messages m where pair=$1 and id=$2 and not removed and not exists
    (select from campus_private.direct_hides h where h.pair=m.pair and h.id=m.id and h.viewer=$3)`,[a.id,parent,auth.uid])).length)
    fail('failed-precondition','The original message is unavailable.');
  const [p]=await query('update campus_private.direct_pairs set next_seq=next_seq+1,changed_at=clock_timestamp() where id=$1 returning next_seq',[a.id]);
  await query('insert into campus_private.direct_messages(pair,id,sender,seq,body,reply_to) values($1,$2,$3,$4,$5,$6)',[a.id,id,auth.uid,p.next_seq,body,parent]);
  await bindDirectFiles(auth,a.id,id,ids);
  await ref.create({owner:auth.uid,digest,entity:id});
  await query('delete from campus_private.direct_typing where pair=$1 and actor=$2',[a.id,auth.uid]);
  await notify(a.peer,auth.uid,a.id,'New private message');await signal(a.id);
  return {messageId:id,id};
}
export async function setConversationBlock({auth,data}){
  fields(data,['id','blocked']);
  const a=await access(auth,data.id,{write:true});
  if(typeof data.blocked!=='boolean')fail('invalid-argument','Choose a block setting.');
  if(data.blocked){
    await query('insert into campus_private.direct_blocks values($1,$2) on conflict do nothing',[a.id,auth.uid]);
    await query('delete from campus_private.direct_typing where pair=$1',[a.id]);
  }else await query('delete from campus_private.direct_blocks where pair=$1 and actor=$2',[a.id,auth.uid]);
  await touch(a.id);return {saved:true};
}
export async function deleteDirectMessage({auth,data}){
  fields(data,['id','messageId','scope']);
  const a=await access(auth,data.id,{write:true,history:true});
  const [m]=await query(`select sender,${withinDeletionWindow('sent_at')} timely from campus_private.direct_messages where pair=$1 and id=$2 for update`,[a.id,identifier(data.messageId)]);
  if(!m)fail('not-found','Message unavailable.');
  if(data.scope==='me')await query('insert into campus_private.direct_hides values($1,$2,$3) on conflict do nothing',[a.id,data.messageId,auth.uid]);
  else if(data.scope==='everyone'){
    if(m.sender!==auth.uid||!m.timely)fail('permission-denied','Only the sender can remove this message before 24 hours.');
    await query('update campus_private.direct_messages set removed=true,body=null,reply_to=null where pair=$1 and id=$2',[a.id,data.messageId]);
  }else fail('invalid-argument','Choose a deletion scope.');
  await signal(a.id);return {saved:true};
}
export async function directTyping({auth,data}){
  fields(data,['id','typing']);
  if(typeof data.typing!=='boolean')fail('invalid-argument','Invalid typing update.');
  const a=await access(auth,data.id,{send:true,write:true});
  await query('delete from campus_private.direct_typing where expires_at<=clock_timestamp()');
  const changes=data.typing?await query(`insert into campus_private.direct_typing values($1,$2,$3,clock_timestamp()+interval '5 seconds')
    on conflict(pair,actor,session_id) do update set expires_at=excluded.expires_at where direct_typing.expires_at<=clock_timestamp()+interval '3 seconds' returning 1`,[a.id,auth.uid,auth.sessionId]):
    await query('delete from campus_private.direct_typing where pair=$1 and actor=$2 and session_id=$3 returning 1',[a.id,auth.uid,auth.sessionId]);
  if(changes.length)await signal(a.id);
  return {saved:true};
}
const visible=`not exists(select from campus_private.direct_hides h where h.pair=m.pair and h.id=m.id and h.viewer=$2)`;
export async function listDirectConversations({auth,data}){
  const {term='',filter='All',cursor=null}=data;
  if(typeof term!=='string'||term.length>150||!['All','Requests','Blocked','Unread'].includes(filter))fail('invalid-argument','Invalid inbox filters.');
  const rows=await query(`select a.*,a.changed_at::text stamp,m.preview,u.unread from campus_private.direct_access a
    left join lateral(select case when m.removed then 'Message deleted' when m.body='' then 'Attachment' else left(m.body,120) end preview
    from campus_private.direct_messages m where a.granted and m.pair=a.id and ${visible} order by sent_at desc,id desc limit 1)m on true
    cross join lateral(select count(*)::int unread from campus_private.direct_messages m where a.granted and m.pair=a.id and sender<>$2 and not removed and read_at is null and ${visible})u
    where viewer=$2 and position(lower($1) in lower(case when a.available then a.name else 'Unavailable member' end))>0
    and ($3='All' or $3='Blocked' and a.blocked or $3='Unread' and unread>0 or $3='Requests' and a.request_state is not null and not a.granted)
    and ($4::timestamptz is null or (a.changed_at,a.id)<($4,$5)) order by a.changed_at desc,a.id desc limit 31`,
    [term.trim(),auth.uid,filter,cursor?.stamp??null,cursor?.id??null]);
  const page=rows.slice(0,30),last=page.at(-1);
  return {rows:page.map(a=>({...projection(a),preview:a.preview??a.intro??'',unread:a.unread,stamp:a.stamp})),cursor:rows.length>30?{stamp:last.stamp,id:last.id}:null};
}
export async function directHistory({auth,data}){
  const a=await access(auth,data.id),c=data.cursor;
  if(!a.granted)return {conversation:projection(a),rows:[],cursor:null};
  const rows=await query(`select m.id,m.sender=$2 own,m.body,m.removed,m.sent_at::text stamp,m.seq::float8 seq,
    m.sender=$2 and not a.blocked and a.available and m.read_at is not null read,
    m.sender=$2 and not a.blocked and a.available and m.delivered_at is not null delivered,
    m.sender=$2 and not m.removed and ${withinDeletionWindow('m.sent_at')} deletable,
    (select left(parent.body,120) from campus_private.direct_messages parent where parent.id=m.reply_to and parent.pair=m.pair and not parent.removed
      and not exists(select from campus_private.direct_hides h where h.pair=parent.pair and h.id=parent.id and h.viewer=$2)) quote,
    case when m.removed then '[]'::jsonb else coalesce((select jsonb_agg(jsonb_build_object('id',f.id,'name',f.filename,'format',f.format,'size',f.size_bytes,'digest',f.digest) order by slot)
    from campus_private.direct_files f where f.pair=m.pair and f.message_id=m.id),'[]') end files
    from campus_private.direct_messages m join campus_private.direct_access a on a.id=m.pair and a.viewer=$2 where m.pair=$1 and ${visible}
    and ($3::timestamptz is null or (m.sent_at,m.id)<($3,$4)) order by m.sent_at desc,m.id desc limit 31`,[a.id,auth.uid,c?.stamp??null,c?.id??null]);
  const page=rows.slice(0,30),last=page.at(-1);
  let ttl=0;
  if(!a.blocked&&a.available){
    const incoming=page.filter(m=>!m.own&&!m.removed).map(m=>m.id);
    if(incoming.length){
      await query(`insert into campus_private.direct_fetch_tokens(pair,id,session_id)
        select $1,value,$2 from jsonb_array_elements_text($3::text::jsonb) on conflict do nothing`,[a.id,auth.sessionId,JSON.stringify(incoming)]);
      const tokens=await query(`select t.id,t.token from campus_private.direct_fetch_tokens t join campus_private.direct_messages m using(pair,id)
        where t.pair=$1 and t.session_id=$2 and t.id in(select jsonb_array_elements_text($3::text::jsonb)) and m.read_at is null`,[a.id,auth.sessionId,JSON.stringify(incoming)]);
      const index=new Map(tokens.map(x=>[x.id,x.token]));for(const m of page)m.ack=index.get(m.id);
    }
    const [typing]=await query(`select coalesce(max(extract(epoch from(t.expires_at-clock_timestamp()))*1000)::int,0) ttl
     from campus_private.direct_typing t where t.pair=$1 and t.actor=$2 and campus_private.session_current(t.actor,t.session_id::text)`,[a.id,a.peer]);
    ttl=Math.max(0,typing.ttl);
  }
  return {conversation:projection(a),rows:page,cursor:rows.length>30?{stamp:last.stamp,id:last.id}:null,typingMs:ttl};
}
export async function markConversationRead({auth,data}){
  const a=await access(auth,data.id,{write:true,send:true});
  fields(data,['id','tokens','state']);
  if(!Array.isArray(data.tokens)||!data.tokens.length||data.tokens.length>30||!data.tokens.every(uuid)||!['Delivered','Read'].includes(data.state))fail('invalid-argument','Use the receipt from the displayed messages.');
  const rows=await query(`update campus_private.direct_messages m set delivered_at=coalesce(delivered_at,clock_timestamp()),
    read_at=case when $5='Read' then coalesce(read_at,clock_timestamp()) else read_at end
    from campus_private.direct_fetch_tokens t where m.pair=$1 and m.sender<>$2 and not m.removed and ${visible}
    and t.pair=m.pair and t.id=m.id and t.session_id=$3 and t.token::text in(select jsonb_array_elements_text($4::text::jsonb))
    and (delivered_at is null or $5='Read' and read_at is null) returning m.id`,[a.id,auth.uid,auth.sessionId,JSON.stringify(data.tokens),data.state]);
  if(rows.length)await signal(a.id);
  return {saved:true};
}
export async function reportMessage({auth,data}){
  fields(data,['id','messageId','reason','evidence','description']);
  const a=await access(auth,data.id,{write:true,history:true});
  const reason=requiredText(data.reason,200),mid=identifier(data.messageId);
  const [m]=await query(`select m.body,m.sender from campus_private.direct_messages m where pair=$1 and id=$3 and not removed and sender<>$2 and ${visible}`,[a.id,auth.uid,mid]);
  if(!m)fail('not-found','Message unavailable.');
  if(data.evidence!=null&&data.evidence!==m.body)fail('failed-precondition','Review the selected evidence again.');
  if(!['Harassment or abuse','Spam or misleading content','Inappropriate content'].includes(reason))fail('invalid-argument','Choose a report category.');
  const description=data.description?requiredText(data.description,2000):'';
  const report=db.doc('reports/'+hash('message:'+auth.uid+':'+a.id+':'+mid));
  if(!(await report.get()).exists){
    const [admin]=await query("select uid from campus_private.accounts where role='Admin' and status='Active' order by uid limit 1");
    await report.create({type:'message',conversationId:a.id,messageId:mid,authorId:m.sender,reporterId:auth.uid,reason,description,
      snapshot:data.evidence??'',assignedTo:admin?.uid??null,status:'Open',createdAt:Date.now()});
  }
  return {submitted:true};
}
export async function moderateMessage({auth,data}){
  const ref=db.doc('reports/'+identifier(data.reportId)),r=(await ref.get()).data();
  if(!auth.token.admin||!r||r.type!=='message'||r.assignedTo!==auth.uid)fail('permission-denied','Case unavailable.');
  if(r.status!=='Open'||!['dismiss','remove'].includes(data.decision))fail('failed-precondition','Case unavailable.');
  if(data.decision==='remove'){
    await query('update campus_private.direct_messages set removed=true,body=null,reply_to=null where pair=$1 and id=$2',[r.conversationId,r.messageId]);
    await signal(r.conversationId);
  }
  await ref.update({status:data.decision==='remove'?'Actioned':'Dismissed',resolvedBy:auth.uid,resolvedAt:Date.now()});
  await db.doc('auditLog/'+randomUUID()).create({actor:auth.uid,action:'message-report:'+data.decision,target:data.reportId,timestamp:Date.now()});
  return {reviewed:true};
}
export async function directUnread({auth}){
  const [r]=await query(`select count(*)::int unread from campus_private.direct_access a
    join campus_private.direct_messages m on m.pair=a.id and m.sender=a.peer
    where a.viewer=$1 and a.granted and not m.removed and m.read_at is null
    and not exists(select from campus_private.direct_hides h where h.pair=m.pair and h.id=m.id and h.viewer=$1)`,[auth.uid]);
  return r;
}
