-- Each collection path is indexed independently. JSONB retains the feature
-- documents' existing field names; timestamps in data are Unix milliseconds.
create schema if not exists campus_private;
revoke all on schema campus_private from public, anon, authenticated;

create table public.campus_records (
  collection text not null,
  id text not null check (id <> '' and position('/' in id) = 0),
  data jsonb not null check (jsonb_typeof(data) = 'object'),
  primary key (collection, id)
);
create index campus_recent on public.campus_records(collection, (data->'createdAt') desc);
create index campus_updated on public.campus_records(collection, (data->'updatedAt') desc);
create index campus_status on public.campus_records(collection, (data->>'status'));
create index campus_membership_fields on public.campus_records using gin(data jsonb_path_ops);
create index campus_thread_order on public.campus_records(collection, (data->'sequence') desc)
  where collection like 'conversations/%/messages';

alter table public.campus_records enable row level security;
revoke all on public.campus_records from public, anon, authenticated;
grant select on public.campus_records to authenticated;

create function campus_private.record_data(grp text, rid text) returns jsonb
language sql stable security definer set search_path = ''
as $$ select data from public.campus_records where collection = grp and id = rid $$;

create function campus_private.is_admin() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists(select 1 from auth.users where id = (select auth.uid()) and raw_app_meta_data->'admin' = 'true'::jsonb) $$;

create function campus_private.can_read(grp text, rid text, val jsonb) returns boolean
language plpgsql stable security definer set search_path = ''
as $$
declare
  u text := auth.uid()::text;
  path text[] := string_to_array(grp,'/');
  account jsonb;
  parent jsonb;
  active boolean;
begin
  if u is null then return false; end if;
  account := campus_private.record_data('accounts',u);
  active := coalesce(account->>'status' = 'Active',false);
  if grp = 'accounts' then return rid = u or campus_private.is_admin(); end if;
  if grp in ('reports','auditLog') then return campus_private.is_admin(); end if;
  if grp in ('communities','announcements') and campus_private.is_admin() then return true; end if;
  if cardinality(path) = 3 and path[1]='accounts' and path[2]=u then
    if path[3]='notifications' then return active or val->>'type'='account'; end if;
    return active and path[3] in ('memberships','preferences','savedResources');
  end if;
  if not active then return false; end if;
  case grp
    when 'profiles' then return campus_private.record_data('accounts',rid)->>'status'='Active';
    when 'communities' then return val->>'status'='Active';
    when 'resources' then return val->>'status'='Published';
    when 'projects' then return val->>'visibility'='Published';
    when 'conversations' then return (val->'participants') ? u;
    when 'projectApplications' then return u in (val->>'applicantId',val->>'ownerId');
    when 'mentorshipRequests' then return u in (val->>'requesterId',val->>'mentorId');
    when 'announcements' then return val->>'status'='Published' and (val->'audience') ? (account->>'category');
    else null;
  end case;
  parent := campus_private.record_data(path[1],path[2]);
  if cardinality(path)=3 then
    if path[1]='conversations' and path[3]='messages' then return parent->>'status'='Accepted' and (parent->'participants') ? u; end if;
    if path[1]='projects' and path[3]='messages' then return parent->>'visibility'='Published' and (parent->'members') ? u; end if;
    if path[1]='mentorshipRequests' and path[3]='sessions' then return u in (parent->>'requesterId',parent->>'mentorId'); end if;
    if path[1]='communities' and path[3]='posts' then return parent->>'status'='Active' and val->>'status'='Published'; end if;
  elsif cardinality(path)=5 and path[1]='communities' and path[3]='posts' then
    return parent->>'status'='Active' and campus_private.record_data(array_to_string(path[1:3],'/'),path[4])->>'status'='Published'
      and (path[5]='reactions' or (path[5]='comments' and val->>'status'='Published'));
  end if;
  return false;
end $$;
revoke all on all functions in schema campus_private from public, anon, authenticated;
grant usage on schema campus_private to authenticated;
grant execute on function campus_private.can_read(text,text,jsonb) to authenticated;
create policy campus_read on public.campus_records for select to authenticated
using (campus_private.can_read(collection,id,data));

-- Broadcast invalidations only. Clients re-read rows through RLS, including
-- after removal or suspension. No record contents enter a broadcast payload.
create function campus_private.may_subscribe(topic text) returns boolean
language sql stable security definer set search_path = ''
as $$ select auth.uid() is not null and (
  topic='campus-user-' || auth.uid()::text or
  (topic='campus-admin' and campus_private.is_admin()) or
  (topic='campus-members' and campus_private.record_data('accounts',auth.uid()::text)->>'status'='Active')
) $$;
revoke all on function campus_private.may_subscribe(text) from public, anon;
grant execute on function campus_private.may_subscribe(text) to authenticated;
create policy campus_receive on realtime.messages for select to authenticated
using (extension='broadcast' and campus_private.may_subscribe((select realtime.topic())));

create function campus_private.broadcast_change() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  grp text := coalesce(new.collection,old.collection);
  rid text := coalesce(new.id,old.id);
  val jsonb := coalesce(new.data,old.data);
  path text[] := string_to_array(grp,'/');
  topics text[] := '{}';
  members jsonb;
  target text;
begin
  if grp='accounts' then
    topics := array['campus-user-' || rid,'campus-admin'];
  elsif path[1]='accounts' and cardinality(path)=3 then
    topics := array['campus-user-' || path[2]];
  elsif grp in ('communities','projects','resources','announcements','profiles') or path[1]='communities' then
    topics := array['campus-members','campus-admin'];
  elsif grp in ('reports','auditLog') then topics := array['campus-admin'];
  elsif path[1]='conversations' then
    members := case when grp='conversations' then val else campus_private.record_data('conversations',path[2]) end -> 'participants';
  elsif path[1]='projects' and path[3]='messages' then
    members := campus_private.record_data('projects',path[2])->'members';
  elsif path[1]='mentorshipRequests' then
    if grp<>'mentorshipRequests' then val:=campus_private.record_data('mentorshipRequests',path[2]); end if;
    members := jsonb_build_array(val->>'requesterId',val->>'mentorId');
  elsif grp='projectApplications' then members := jsonb_build_array(val->>'ownerId',val->>'applicantId');
  end if;
  for target in select jsonb_array_elements_text(members) loop
    topics:=array_append(topics,'campus-user-' || target);
  end loop;
  foreach target in array topics loop
    perform realtime.send(jsonb_build_object('collection',grp),'changed',target,true);
  end loop;
  return null;
end $$;
revoke all on function campus_private.broadcast_change() from public, anon, authenticated;
create trigger campus_record_changed after insert or update or delete on public.campus_records
for each row execute function campus_private.broadcast_change();

-- Delivery is atomic with publication. Deterministic inbox IDs also preserve
-- each recipient's read flag when an already-published announcement is edited.
create function campus_private.deliver_announcement() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.collection='announcements' and new.data->>'status'='Published'
     and (tg_op='INSERT' or old.data->>'status' is distinct from 'Published') then
    insert into public.campus_records(collection,id,data)
    select 'accounts/' || a.id || '/notifications','announcement-' || new.id,
      jsonb_build_object('actorId',new.data->>'updatedBy','type','announcement','targetId',new.id,
        'title','New campus announcement','body','An official announcement is available for your student group.',
        'read',false,'readAt',null,'createdAt',new.data->'publishedAt')
    from public.campus_records a where a.collection='accounts' and a.data->>'status'='Active'
      and (new.data->'audience') ? (a.data->>'category') and a.id is distinct from new.data->>'updatedBy'
    on conflict do nothing;
  end if;
  return null;
end $$;
revoke all on function campus_private.deliver_announcement() from public, anon, authenticated;
create trigger campus_announcement_published after insert or update on public.campus_records
for each row when (new.collection='announcements') execute function campus_private.deliver_announcement();

create function campus_private.tick_announcements() returns void
language plpgsql security definer set search_path = ''
as $$
declare ms bigint := floor(extract(epoch from now())*1000);
begin
  with due as (
    select id, case when (data->>'expiresAt')::bigint<=ms then 'Expired' else 'Published' end as next
    from public.campus_records where collection='announcements' and (
      (data->>'status'='Scheduled' and (data->>'scheduledAt')::bigint<=ms)
      or (data->>'status'='Published' and (data->>'expiresAt')::bigint<=ms))
    order by id limit 100 for update skip locked
  ), changed as (
    update public.campus_records r set data=r.data || jsonb_build_object('status',due.next,'version',coalesce((r.data->>'version')::int,0)+1,'updatedAt',ms)
      || case when due.next='Published' then jsonb_build_object('publishedAt',ms,'scheduledAt',null) else '{}'::jsonb end
    from due where r.collection='announcements' and r.id=due.id returning r.id,due.next
  ) insert into public.campus_records select 'auditLog',gen_random_uuid()::text,
    jsonb_build_object('actor','system','action','announcement:' || next,'target',id,'timestamp',ms) from changed;
end $$;
revoke all on function campus_private.tick_announcements() from public, anon, authenticated;
