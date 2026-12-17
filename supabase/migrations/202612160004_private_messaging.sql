-- All direct-chat reads use the current-session command boundary. Retained
-- input documents are private reconciliation evidence, never a grant source at runtime.
create table campus_private.direct_pairs (
 id text primary key, low_uid uuid not null references campus_private.accounts,
 high_uid uuid not null references campus_private.accounts, check(low_uid<high_uid),
 unique(low_uid,high_uid), next_seq bigint not null default 0,
 changed_at timestamptz not null default clock_timestamp()
);
create index direct_low_inbox on campus_private.direct_pairs(low_uid,changed_at desc,id);
create index direct_high_inbox on campus_private.direct_pairs(high_uid,changed_at desc,id);
create table campus_private.direct_requests (
 id uuid primary key default gen_random_uuid(), pair text not null references campus_private.direct_pairs,
 sender uuid not null references campus_private.accounts, recipient uuid not null references campus_private.accounts,
 check(sender<>recipient), intro text not null check(length(trim(intro)) between 1 and 500),
 state text not null check(state in ('Pending','Accepted','Rejected','Withdrawn')),
 created_at timestamptz not null default clock_timestamp(), decided_at timestamptz
);
create unique index direct_pending_pair on campus_private.direct_requests(pair) where state='Pending';
create index direct_sender_pending on campus_private.direct_requests(sender) where state='Pending';
create index direct_request_history on campus_private.direct_requests(pair,created_at desc,id);
create table campus_private.direct_blocks (
 pair text not null references campus_private.direct_pairs, actor uuid not null references campus_private.accounts,
 primary key(pair,actor)
);
create table campus_private.direct_messages (
 pair text not null references campus_private.direct_pairs,id text not null,
 sender uuid not null references campus_private.accounts,seq bigint not null check(seq>0),
 body text, sent_at timestamptz not null default clock_timestamp(), removed boolean not null default false,
 reply_to text, delivered_at timestamptz, read_at timestamptz,
 primary key(pair,id),unique(pair,seq), foreign key(pair,reply_to) references campus_private.direct_messages(pair,id),
 check((removed and body is null) or (not removed and body is not null))
);
create index direct_message_page on campus_private.direct_messages(pair,sent_at desc,id desc);
create table campus_private.direct_hides (
 pair text not null,id text not null, viewer uuid not null references campus_private.accounts,
 primary key(pair,id,viewer),foreign key(pair,id) references campus_private.direct_messages(pair,id)
);
create table campus_private.direct_fetch_tokens (
 pair text not null,id text not null,session_id uuid not null references auth.sessions on delete cascade,
 token uuid not null default gen_random_uuid() unique,primary key(pair,id,session_id),
 foreign key(pair,id) references campus_private.direct_messages(pair,id)
);
create unlogged table campus_private.direct_typing (
 pair text not null references campus_private.direct_pairs, actor uuid not null references campus_private.accounts,
 session_id uuid not null references auth.sessions on delete cascade, expires_at timestamptz not null,
 primary key(pair,actor,session_id)
);
create index direct_typing_expiry on campus_private.direct_typing(expires_at);
create table campus_private.direct_request_policy (
 singleton boolean primary key default true check(singleton),pending_limit integer not null check(pending_limit>0),
 rejection_cooldown interval not null check(rejection_cooldown>=interval '0')
);
create table campus_private.direct_lineage (
 collection text not null,id text not null,disposition text not null,primary key(collection,id)
);
create policy direct_history_commands_only on public.campus_records as restrictive for select to authenticated using (
 case when collection='conversations' then
  data->>'projection'='direct-v1' and campus_private.mentorship_session_live() and campus_private.member_access()
 when split_part(collection,'/',1)='conversations' then false
 when collection='reports' and data->>'type'='message' then
  data->>'assignedTo'=auth.uid()::text and campus_private.mentorship_session_live()
 when collection='accounts/'||auth.uid()::text||'/notifications' and data->>'type'='conversation' then
  campus_private.mentorship_session_live() and campus_private.member_access()
 else true end
);
-- Preserve originals in a private namespace, including unknown keys, legacy file
-- references and duplicates. Only positive, unambiguous facts enter active tables.
create table campus_private.direct_originals as select collection,id,data from public.campus_records
 where collection='conversations' or split_part(collection,'/',1)='conversations';
insert into campus_private.direct_lineage select collection,id,'held: invalid or ambiguous pair, message, or file association'
 from campus_private.direct_originals;
create temporary table direct_candidates on commit preserve rows as
select r.id,r.data,least(a.uid,b.uid) lo,greatest(a.uid,b.uid) hi,
 count(*) over(partition by least(a.uid,b.uid),greatest(a.uid,b.uid)) copies
from campus_private.direct_originals r
join campus_private.accounts a on a.uid::text=r.data->'participants'->>0 and a.role in ('Student','Alumni')
join campus_private.accounts b on b.uid::text=r.data->'participants'->>1 and b.role in ('Student','Alumni') and a.uid<>b.uid
where r.collection='conversations' and jsonb_typeof(r.data->'participants')='array'
and jsonb_array_length(case when jsonb_typeof(r.data->'participants')='array' then r.data->'participants' else '[]' end)=2;
insert into campus_private.direct_pairs(id,low_uid,high_uid,changed_at)
select id,lo,hi,to_timestamp((data->>'updatedAt')::double precision/1000) from direct_candidates where copies=1
and data->>'updatedAt' ~ '^[0-9]{1,14}$';
insert into campus_private.direct_requests(pair,sender,recipient,intro,state,created_at,decided_at)
select p.id,(c.data->>'requesterId')::uuid,(c.data->>'recipientId')::uuid,c.data->>'intro',c.data->>'status',
 to_timestamp((c.data->>'createdAt')::double precision/1000),case when c.data->>'status'<>'Pending' then p.changed_at end
from direct_candidates c join campus_private.direct_pairs p using(id)
where c.data->>'authorization'='Message request' and c.data->>'status' in ('Pending','Accepted','Rejected','Withdrawn')
and c.data->>'createdAt' ~ '^[0-9]{1,14}$' and length(trim(c.data->>'intro')) between 1 and 500
and c.data->>'requesterId' in (p.low_uid::text,p.high_uid::text) and c.data->>'recipientId' in (p.low_uid::text,p.high_uid::text)
and c.data->>'requesterId'<>c.data->>'recipientId';
insert into campus_private.direct_blocks select p.id,v.uid from campus_private.direct_pairs p join direct_candidates c using(id)
cross join lateral(values(p.low_uid),(p.high_uid)) v(uid) where c.data->'blockedBy'->v.uid::text='true'::jsonb;
with candidates as (
 select p.id pair,r.id,r.data,a.uid,count(*) over(partition by p.id,r.data->>'sequence') copies
 from campus_private.direct_originals r join campus_private.direct_pairs p on r.collection='conversations/'||p.id||'/messages'
 join campus_private.accounts a on a.uid::text=r.data->>'senderId' and a.uid in (p.low_uid,p.high_uid)
 where r.data->>'sequence' ~ '^[1-9][0-9]{0,14}$' and r.data->>'createdAt' ~ '^[0-9]{1,14}$'
 and not exists(select from jsonb_object_keys(r.data) k where lower(k) like any(array['%attachment%','%file%','%url%','%path%','%hidden%','%delete%']))
 and (r.data->>'removed'='true' or (r.data->>'removed'='false' and length(trim(r.data->>'content'))>0))
)
insert into campus_private.direct_messages(pair,id,sender,seq,body,sent_at,removed)
select pair,id,uid,(data->>'sequence')::bigint,case when data->>'removed'='false' then data->>'content' end,
 to_timestamp((data->>'createdAt')::double precision/1000),data->>'removed'='true' from candidates where copies=1;
update campus_private.direct_messages m set reply_to=o.data->>'replyTo' from campus_private.direct_originals o
where o.collection='conversations/'||m.pair||'/messages' and o.id=m.id and exists
(select from campus_private.direct_messages parent where parent.pair=m.pair and parent.id=o.data->>'replyTo');
update campus_private.direct_pairs p set next_seq=coalesce((select max(seq) from campus_private.direct_messages m where m.pair=p.id),0);
update campus_private.direct_lineage l set disposition='pair reconciled; permission requires a proven grant'
where collection='conversations' and exists(select from campus_private.direct_pairs p where p.id=l.id);
update campus_private.direct_lineage l set disposition='message reconciled; historical device acknowledgement unknown'
where exists(select from campus_private.direct_messages m where l.collection='conversations/'||m.pair||'/messages' and l.id=m.id);
create table campus_private.direct_pair_holds as select distinct lo,hi from direct_candidates c
where not exists(select from campus_private.direct_pairs p where p.low_uid=c.lo and p.high_uid=c.hi);
drop table direct_candidates;
do $$ declare t text; begin
 foreach t in array array['direct_pairs','direct_requests','direct_blocks','direct_messages','direct_hides',
 'direct_fetch_tokens','direct_typing','direct_request_policy','direct_lineage','direct_originals','direct_pair_holds'] loop
 execute format('alter table campus_private.%I enable row level security',t);
 execute format('revoke all on campus_private.%I from public,anon,authenticated',t);
 end loop;
end $$;
insert into campus_private.direct_request_policy values(true,10,interval '72 hours');
create view campus_private.direct_access as
select p.*,v.viewer,v.peer,coalesce(profile.data->>'name','Campus member') name, account.role,
 account.status='Active' and account.role in ('Student','Alumni') available,
 exists(select from campus_private.direct_requests r where r.pair=p.id and r.state='Accepted')
 or exists(select from campus_private.mentorships m where
 (m.student,m.mentor) in ((p.low_uid,p.high_uid),(p.high_uid,p.low_uid)) and m.state in ('Accepted','Completed','Ended')) granted,
 exists(select from campus_private.direct_blocks b where b.pair=p.id) blocked,
 exists(select from campus_private.direct_blocks b where b.pair=p.id and b.actor=v.viewer) own_block,
 req.id request_id,req.sender requester,req.state request_state,req.intro,req.created_at requested_at
from campus_private.direct_pairs p cross join lateral(values(p.low_uid,p.high_uid),(p.high_uid,p.low_uid)) v(viewer,peer)
join campus_private.accounts self on self.uid=v.viewer and self.status='Active' and self.role in ('Student','Alumni')
join campus_private.accounts account on account.uid=v.peer
left join public.campus_records profile on profile.collection='profiles' and profile.id=v.peer::text
left join lateral(select * from campus_private.direct_requests r where r.pair=p.id order by r.created_at desc,r.id desc limit 1) req on true;
revoke all on campus_private.direct_access from public,anon,authenticated;
-- Compatibility metadata for blocked accounts, notifications, Home and profile
-- entry points. No body, introduction, preview, receipt or file locator.
create function campus_private.refresh_direct_projection(pid text) returns void language sql set search_path='' as $$
insert into public.campus_records(collection,id,data)
select 'conversations',p.id,jsonb_build_object('projection','direct-v1','participants',jsonb_build_array(p.low_uid,p.high_uid),
 'names',jsonb_build_object(p.low_uid::text,coalesce(lo.data->>'name','Campus member'),p.high_uid::text,coalesce(hi.data->>'name','Campus member')),
 'blockedBy',coalesce((select jsonb_object_agg(b.actor::text,true) from campus_private.direct_blocks b where b.pair=p.id),'{}'),
 'status',case when v.granted then 'Accepted' else v.request_state end,'requesterId',v.requester,
 'recipientId',case when v.requester=p.low_uid then p.high_uid else p.low_uid end,
 'updatedAt',floor(extract(epoch from p.changed_at)*1000))
from campus_private.direct_pairs p join campus_private.direct_access v on v.id=p.id
left join public.campus_records lo on lo.collection='profiles' and lo.id=p.low_uid::text
left join public.campus_records hi on hi.collection='profiles' and hi.id=p.high_uid::text
where p.id=pid order by v.viewer limit 1
on conflict(collection,id) do update set data=excluded.data
$$;
revoke all on function campus_private.refresh_direct_projection(text) from public,anon,authenticated;
select campus_private.refresh_direct_projection(id) from campus_private.direct_pairs;
-- Attachments are immutable create-only objects. An upload becomes a message
-- attachment when its checked pair/message FK is filled exactly once.
create table campus_private.direct_files (
 id uuid primary key, pair text not null references campus_private.direct_pairs, sender uuid not null references campus_private.accounts,
 object_key text not null unique, filename text not null,format text not null check(format in ('jpg','jpeg','png','pdf','docx','pptx','xlsx')),
 size_bytes integer not null check(size_bytes between 1 and 2000000),digest text not null check(digest ~ '^[0-9a-f]{64}$'),
 created_at timestamptz not null default clock_timestamp(), message_id text, slot smallint check(slot between 0 and 4),
 check((message_id is null)=(slot is null)),unique(pair,message_id,slot),foreign key(pair,message_id) references campus_private.direct_messages(pair,id)
);
alter table campus_private.direct_files enable row level security;
revoke all on campus_private.direct_files from public,anon,authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('direct-files','direct-files',false,2000000,array['image/jpeg','image/png','application/pdf',
'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
'application/vnd.openxmlformats-officedocument.presentationml.presentation',
'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']);
create function campus_private.may_stage_direct(k text) returns boolean language sql stable security definer set search_path='' as $$
 select campus_private.mentorship_session_live() and exists(select from campus_private.direct_files f
 join campus_private.direct_access a on a.id=f.pair and a.viewer=f.sender where f.object_key=k and f.sender=auth.uid()
 and f.message_id is null and f.created_at>now()-interval '24 hours' and a.available and a.granted and not a.blocked)
$$;
revoke all on function campus_private.may_stage_direct(text) from public,anon;
grant execute on function campus_private.may_stage_direct(text) to authenticated;
create policy direct_stage on storage.objects for insert to authenticated with check(bucket_id='direct-files' and campus_private.may_stage_direct(name));
create policy direct_insert_guard on storage.objects as restrictive for insert to authenticated with check(bucket_id<>'direct-files' or campus_private.may_stage_direct(name));
create policy direct_no_raw_read on storage.objects as restrictive for select to public using(bucket_id<>'direct-files');
create policy direct_no_update on storage.objects as restrictive for update to public using(bucket_id<>'direct-files');
create policy direct_no_delete on storage.objects as restrictive for delete to public using(bucket_id<>'direct-files');
-- Every new private channel join must present a current Auth session. Pending
-- accounts can still subscribe to their own identity status changes.
create policy current_realtime_session on realtime.messages as restrictive for select to authenticated
using(campus_private.mentorship_session_live());
