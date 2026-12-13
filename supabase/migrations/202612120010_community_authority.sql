-- A reviewed scope is independent of visibility. Historical records with an
-- incomplete scope remain in campus_records for reconciliation.
create table campus_private.community_scopes (
 id text primary key,
 audience text not null check(audience in ('Campus','Department')),
 privacy text not null check(privacy in ('General','Private')),
 department_id uuid references campus_private.catalog_items(id),
 category_id uuid references campus_private.catalog_items(id),
 active boolean not null,
 revision bigint not null default 1,
 system_default boolean not null default false,
 check((audience='Department')=(department_id is not null)),
 check(not system_default or (active and audience='Campus' and privacy='General'))
);
create unique index community_one_default on campus_private.community_scopes(system_default) where system_default;
create table campus_private.community_memberships (
 community_id text references campus_private.community_scopes(id),
 uid uuid references campus_private.accounts(uid),
 state text not null check(state in ('Joined','Requested','Invited','Left','Rejected','Removed')),
 decided_by uuid references campus_private.accounts(uid),
 revision bigint not null default 1,
 changed_at timestamptz not null default now(),
 primary key (community_id,uid)
);
create index community_member_lookup on campus_private.community_memberships(uid,state);
create table campus_private.community_suggestions (
 id uuid primary key, proposer uuid not null references campus_private.accounts(uid),
 name text not null check(length(trim(name)) between 1 and 100),
 category_id uuid not null references campus_private.catalog_items(id),
 purpose text not null check(length(trim(purpose)) between 1 and 1000),
 justification text not null check(length(trim(justification)) between 1 and 2000),
 state text not null default 'Pending' check(state in ('Pending','Approved','Rejected')),
 community_id text references campus_private.community_scopes(id),
 reviewer uuid references campus_private.accounts(uid), reason text, created_at timestamptz not null default now(),
 decided_at timestamptz, check((state='Approved')=(community_id is not null))
);
create index suggestions_by_owner on campus_private.community_suggestions(proposer,created_at desc);
alter table campus_private.community_scopes enable row level security;
alter table campus_private.community_memberships enable row level security;
alter table campus_private.community_suggestions enable row level security;
revoke all on campus_private.community_scopes,campus_private.community_memberships,campus_private.community_suggestions from public,anon,authenticated;

-- Preserve mapped UUIDs. Legacy unscoped names, inferred departments and
-- private memberships without approval evidence require steward reconciliation.
insert into campus_private.community_scopes(id,audience,privacy,department_id,category_id,active)
select r.id,r.data->>'audience',r.data->>'privacy',d.id,c.id,r.data->>'status'='Active'
from public.campus_records r
left join campus_private.catalog_items d on d.kind='department' and d.id::text=r.data->>'departmentId'
left join campus_private.catalog_items c on c.kind='category' and c.domain='community' and c.id::text=r.data->>'categoryId'
where r.collection='communities' and r.data->>'privacy' in ('General','Private')
 and r.data->>'status' in ('Active','Archived','Restricted','Removed')
 and ((r.data->>'audience'='Campus' and r.data->>'departmentId' is null)
 or (r.data->>'audience'='Department' and d.id is not null));
insert into campus_private.community_memberships(community_id,uid,state)
select s.id,a.uid,case when s.privacy='General' then 'Joined' else 'Requested' end
from public.campus_records r join campus_private.community_scopes s on s.id=r.id
join campus_private.accounts a on r.collection='accounts/'||a.uid::text||'/memberships'
where r.data->>'communityId'=s.id;

create function campus_private.community_access(actor uuid, cid text, joined boolean)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.accounts a join campus_private.community_scopes s on s.id=cid
 where a.uid=actor and a.status='Active' and a.role in ('Student','Alumni') and s.active
 and (s.audience='Campus' or exists(select from campus_private.academic_assignments x
 join campus_private.catalog_availability d on d.id=x.department_id and d.kind='department' and d.available
 where x.uid=a.uid and x.verified_by is not null and x.department_id=s.department_id))
 and (not joined or exists(select from campus_private.community_memberships m
 where m.community_id=s.id and m.uid=a.uid and m.state='Joined'
 and (s.privacy='General' or m.decided_by is not null))))
$$;
revoke all on function campus_private.community_access(uuid,text,boolean) from public,anon,authenticated;

-- Both the REST policy and the Storage policy take the subject from the JWT.
-- Edge calls the private predicate only inside the session-fenced dispatcher.
create function campus_private.community_row_allowed(grp text,rid text,val jsonb)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare path text[]:=string_to_array(grp,'/'); actor uuid:=auth.uid(); parent jsonb;
begin
 if not campus_private.member_access() then return grp='communities' and campus_private.is_admin();end if;
 if grp='communities' then
   return campus_private.community_access(actor,rid,false) and
    (val-array['name','description','status','category','categoryId','department','departmentId','audience','privacy','icon','rules','createdAt','updatedAt','createdBy','revision','systemDefault'])='{}';
 end if;
 if path[1]='accounts' then return path[2]=actor::text and exists(select from campus_private.community_memberships m where m.uid=actor and m.community_id=rid and m.state='Joined') and campus_private.community_access(actor,rid,true);end if;
 if path[3]<>'posts' or not campus_private.community_access(actor,path[2],true) then return false;end if;
 if cardinality(path)=3 then return val->>'status'='Published';end if;
 parent:=campus_private.record_data('communities/'||path[2]||'/posts',path[4]);
 if parent->>'status' is distinct from 'Published' then return false;end if;
 if cardinality(path)=5 then return path[5]='reactions' or (path[5]='comments' and val->>'status'='Published');end if;
 return cardinality(path)=7 and path[5]='comments' and path[7]='reactions'
 and campus_private.record_data(array_to_string(path[1:5],'/'),path[6])->>'status'='Published';
end $$;
revoke all on function campus_private.community_row_allowed(text,text,jsonb) from public,anon,authenticated;
grant execute on function campus_private.community_row_allowed(text,text,jsonb) to authenticated;
drop policy campus_read on public.campus_records;
create policy campus_read on public.campus_records for select to authenticated using (
 case when collection='communities' or collection like 'communities/%' or collection ~ '^accounts/[^/]+/memberships$'
 then campus_private.community_row_allowed(collection,id,data) else campus_private.can_read(collection,id,data) end);

create or replace function campus_private.post_photo_access(object_name text, operation text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare parts text[]:=string_to_array(object_name,'/'); actor uuid:=auth.uid(); post jsonb; attached boolean;
begin
 if not campus_private.member_access() or cardinality(parts)<>4 or parts[1]!~'^[A-Za-z0-9-]{1,100}$'
 or parts[2]!~'^[a-f0-9]{64}$' or parts[4]!~'^[a-f0-9]{64}\.(jpg|png|webp)$' then return false;end if;
 if not campus_private.community_access(actor,parts[1],true) then return false;end if;
 post:=campus_private.record_data('communities/'||parts[1]||'/posts',parts[2]);
 attached:=coalesce((post->'photoPaths') ? object_name,false);
 if operation='read' then return attached and post->>'status'='Published' and post->>'authorId'=parts[3];end if;
 if parts[3]<>actor::text then return false;end if;
 if operation='discard' then return not attached or post->>'status'='Removed';end if;
 return operation in ('upload','draft') and (post is null or
 (post->>'authorId'=actor::text and post->>'status'='Published' and not attached));
end $$;
-- Deny bearer URL creation. The pinned Storage service sets storage.operation
-- itself. Direct SQL without a Storage operation still runs membership RLS.
create policy community_photo_delivery on storage.objects as restrictive for select to authenticated
using(bucket_id<>'community-post-photos' or coalesce(nullif(current_setting('storage.operation',true),''),'database.select')
 in ('database.select','storage.object.get_authenticated','storage.object.info_authenticated','storage.object.upload','storage.object.delete','storage.object.delete_many'));

-- A private community change should never tick the campus-wide broadcast.
drop trigger campus_record_changed on public.campus_records;
create trigger campus_record_changed after insert on public.campus_records for each row
when (new.collection<>'communities' and new.collection not like 'communities/%')
execute function campus_private.broadcast_change();
create trigger campus_record_updated after update on public.campus_records for each row
when (new.collection<>'communities' and new.collection not like 'communities/%')
execute function campus_private.broadcast_change();
create trigger campus_record_deleted after delete on public.campus_records for each row
when (old.collection<>'communities' and old.collection not like 'communities/%')
execute function campus_private.broadcast_change();

-- Canonical membership changes produce the legacy account projection for
-- existing clients/receipts. This projection never grants membership.
create function campus_private.project_community_membership() returns trigger
language plpgsql set search_path='' as $$
begin
 if new.state='Joined' then
   insert into public.campus_records(collection,id,data)
   values('accounts/'||new.uid::text||'/memberships',new.community_id,jsonb_build_object(
    'communityId',new.community_id,'joinedAt',floor(extract(epoch from new.changed_at)*1000)))
   on conflict(collection,id) do update set data=excluded.data;
 else
   delete from public.campus_records where collection='accounts/'||new.uid::text||'/memberships' and id=new.community_id;
 end if;
 return null;
end $$;
create trigger community_membership_projection after insert or update on campus_private.community_memberships
for each row execute function campus_private.project_community_membership();
revoke all on function campus_private.project_community_membership() from public,anon,authenticated;

-- A collision with pre-existing operator data aborts cutover for review.
insert into campus_private.community_scopes(id,audience,privacy,active,system_default)
values('general-campus-system','Campus','General',true,true);
insert into public.campus_records(collection,id,data) values('communities','general-campus-system',
 '{"name":"General Campus","description":"University-wide discussions for active campus members.","rules":"Follow the Community Guidelines.","audience":"Campus","privacy":"General","systemDefault":true,"status":"Active","icon":"groups"}');
create function campus_private.enrol_general_campus() returns trigger language plpgsql set search_path='' as $$
begin
 insert into campus_private.community_memberships(community_id,uid,state)
 select id,new.uid,'Joined' from campus_private.community_scopes where system_default
 on conflict(community_id,uid) do update set state='Joined',changed_at=now(),revision=campus_private.community_memberships.revision+1
 where campus_private.community_memberships.state<>'Joined';return null;
end $$;
create trigger general_campus_activation after insert or update of role,status on campus_private.accounts
for each row when(new.status='Active' and new.role in ('Student','Alumni')) execute function campus_private.enrol_general_campus();
revoke all on function campus_private.enrol_general_campus() from public,anon,authenticated;
insert into campus_private.community_memberships(community_id,uid,state)
select 'general-campus-system',uid,'Joined' from campus_private.accounts where role in ('Student','Alumni') and status='Active';

create view campus_private.community_reconciliation as
 select r.collection,r.id,'Unmapped audience or privacy' as reason from public.campus_records r
 where r.collection='communities' and not exists(select from campus_private.community_scopes s where s.id=r.id)
 union all select r.collection,r.id,'Membership requires review' from public.campus_records r
 where r.collection ~ '^accounts/[^/]+/memberships$' and not exists(select from campus_private.community_memberships m
 where m.community_id=r.id and m.uid::text=split_part(r.collection,'/',2) and m.state='Joined');
revoke all on campus_private.community_reconciliation from public,anon,authenticated;
