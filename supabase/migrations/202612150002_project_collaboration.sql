-- Project IDs provisioned by older builds can be opaque strings.
create table campus_private.project_lineage (
 collection text not null, id text not null, original jsonb not null, disposition text not null,
 primary key(collection,id)
);
create table campus_private.projects (
 id text primary key, owner_id uuid not null references campus_private.accounts,
 category_id uuid references campus_private.catalog_items, title text not null, description text not null,
 outcome text, skills text[] not null, roles text[] not null, capacity integer not null check(capacity>0),
 difficulty text check(difficulty in ('Beginner','Intermediate','Advanced')), deadline_ms bigint, duration text,
 links jsonb not null default '{}', status text not null check(status in ('Open','Team Full','In Progress','Completed','Cancelled')),
 admissions boolean not null, visible boolean not null, historical boolean not null default false,
 revision integer not null default 1 check(revision>0), created_ms bigint not null, changed_ms bigint not null,
 check(not admissions or status='Open'), check(historical or
 (category_id is not null and coalesce(length(trim(outcome)),0)>0 and difficulty is not null and cardinality(skills)>0 and cardinality(roles)>0))
);
create table campus_private.project_applications (
 id text primary key, project_id text not null references campus_private.projects,
 applicant uuid not null references campus_private.accounts, skills text[], preferred_role text, experience text, reason text,
 portfolio text[] not null default '{}', state text not null check(state in ('Pending','Accepted','Rejected','Withdrawn')),
 created_ms bigint not null, changed_ms bigint not null, revision integer not null default 1,
 historical boolean not null default false, unique(id,project_id,applicant),
 check(historical or (cardinality(skills)>0 and skills is not null and preferred_role is not null and experience is not null and reason is not null))
);
create unique index project_pending_pair on campus_private.project_applications(project_id,applicant) where state='Pending';
create index project_my_applications on campus_private.project_applications(applicant,created_ms desc,id);
create table campus_private.project_members (
 id bigint generated always as identity primary key, project_id text not null references campus_private.projects,
 member uuid not null references campus_private.accounts, application_id text, assigned_role text,
 joined_ms bigint not null, ended_ms bigint, ending text check(ending in ('Left','Removed')),
 foreign key(application_id,project_id,member) references campus_private.project_applications(id,project_id,applicant),
 check((ended_ms is null)=(ending is null)), unique(application_id)
);
create unique index project_current_member on campus_private.project_members(project_id,member) where ended_ms is null;
create index project_member_workspace on campus_private.project_members(member,project_id) where ended_ms is null;
create index project_directory_filter on campus_private.projects(category_id,status,difficulty,id) where visible;
create table campus_private.project_history (
 project_id text references campus_private.projects, revision integer not null, actor uuid references campus_private.accounts,
 event text not null, at_ms bigint not null, subject_id text, primary key(project_id,revision)
);
create table campus_private.project_messages (
 project_id text references campus_private.projects, id text not null, sender uuid not null references campus_private.accounts,
 body text not null, created_ms bigint not null, primary key(project_id,id)
);
create table campus_private.project_attachments (
 project_id text not null, message_id text not null, object_key text not null unique, mime text not null
 check(mime in ('application/pdf','image/jpeg','image/png')), size_bytes integer not null check(size_bytes between 1 and 5000000),
 sha256 text not null check(sha256 ~ '^[0-9a-f]{64}$'), primary key(project_id,message_id),
 foreign key(project_id,message_id) references campus_private.project_messages
);
do $$ declare t text; begin
 foreach t in array array['project_lineage','projects','project_applications','project_members','project_history','project_messages','project_attachments'] loop
 execute format('alter table campus_private.%I enable row level security',t);
 execute format('revoke all on campus_private.%I from public, anon, authenticated',t);
 end loop;
end $$;

-- Reconcile a legacy roster only when each non-owner has matching accepted
-- application evidence. Retain uncertain records intact for owner review.
insert into campus_private.project_lineage
select collection,id,data,'held for review' from public.campus_records
where collection in ('projects','projectApplications') or collection like 'projects/%/messages';

with candidates as (
 select l.id,l.original d,a.uid owner_id,
 case when l.original->>'capacity' ~ '^[1-9][0-9]{0,8}$' then (l.original->>'capacity')::int end cap,
 case when jsonb_typeof(l.original->'members')='array' then l.original->'members' else '[]'::jsonb end team
 from campus_private.project_lineage l join campus_private.accounts a on a.uid::text=l.original->>'ownerId' and a.role in ('Student','Alumni')
 where l.collection='projects'
)
insert into campus_private.projects(id,owner_id,category_id,title,description,outcome,skills,roles,capacity,difficulty,deadline_ms,duration,links,status,admissions,visible,historical,created_ms,changed_ms)
select c.id,owner_id,category.id,d->>'title',d->>'description',nullif(trim(d->>'outcome'),''),
 regexp_split_to_array(d->>'skills',',\s*'),regexp_split_to_array(d->>'roles',',\s*'),cap,
 case when d->>'difficulty' in ('Beginner','Intermediate','Advanced') then d->>'difficulty' end,
 case when d->>'applicationDeadline' ~ '^[0-9]{1,15}$' then (d->>'applicationDeadline')::bigint end,
 d->>'duration',jsonb_strip_nulls(jsonb_build_object('githubUrl',d->>'githubUrl','figmaUrl',d->>'figmaUrl','demoUrl',d->>'demoUrl')),
 case when d->>'status'='Completed' then 'Completed' when jsonb_array_length(team)=cap then 'Team Full' else 'Open' end,
 d->>'status'='Open' and jsonb_array_length(team)<cap, d->>'visibility'='Published',true,
 (d->>'createdAt')::bigint,(d->>'updatedAt')::bigint
from candidates c left join lateral (select k.id from campus_private.catalog_items k where k.domain='project'
 and lower(k.name)=lower(c.d->>'category') limit 1) category on true
where cap>=jsonb_array_length(team) and team ? owner_id::text and d->>'visibility' in ('Published','Removed')
 and d->>'status' in ('Open','Closed','Completed') and length(trim(d->>'title'))>0 and length(trim(d->>'description'))>0
 and d->>'skills' is not null and d->>'roles' is not null and d->>'createdAt' ~ '^[0-9]{1,15}$' and d->>'updatedAt' ~ '^[0-9]{1,15}$'
 and (select count(distinct u) from jsonb_array_elements_text(team) u)=jsonb_array_length(team)
 and not exists(select from jsonb_array_elements_text(team) u where u<>owner_id::text and
   (select count(*) from campus_private.project_lineage l join campus_private.accounts a on a.uid::text=u and a.role in ('Student','Alumni')
    where l.collection='projectApplications' and l.original->>'projectId'=c.id and l.original->>'ownerId'=owner_id::text
    and l.original->>'applicantId'=u and l.original->>'status'='Accepted' and l.original->>'createdAt' ~ '^[0-9]{1,15}$'
    and l.original->>'updatedAt' ~ '^[0-9]{1,15}$')<>1)
 and not exists(select from campus_private.project_lineage l where l.collection='projectApplications' and l.original->>'projectId'=c.id
 and l.original->>'status'='Accepted' and not (team ? (l.original->>'applicantId')));
insert into campus_private.project_applications(id,project_id,applicant,reason,state,created_ms,changed_ms,historical)
select l.id,p.id,a.uid,l.original->>'message',case when l.original->>'status' in ('Left','Removed') then 'Accepted' else l.original->>'status' end,
 (l.original->>'createdAt')::bigint,(l.original->>'updatedAt')::bigint,true
from campus_private.project_lineage l join campus_private.projects p on p.id=l.original->>'projectId' and p.owner_id::text=l.original->>'ownerId'
join campus_private.accounts a on a.uid::text=l.original->>'applicantId' and a.role in ('Student','Alumni') and a.uid<>p.owner_id
where l.collection='projectApplications' and l.original->>'status' in ('Pending','Accepted','Rejected','Withdrawn','Left','Removed')
 and l.original->>'createdAt' ~ '^[0-9]{1,15}$' and l.original->>'updatedAt' ~ '^[0-9]{1,15}$'
 and (l.original->>'status'<>'Pending' or 1=(select count(*) from campus_private.project_lineage x where x.collection='projectApplications'
 and x.original->>'status'='Pending' and x.original->>'projectId'=p.id and x.original->>'applicantId'=a.uid::text));
insert into campus_private.project_members(project_id,member,joined_ms) select id,owner_id,created_ms from campus_private.projects;
insert into campus_private.project_members(project_id,member,application_id,joined_ms)
 select a.project_id,a.applicant,a.id,a.changed_ms from campus_private.project_applications a
 join campus_private.project_lineage l on l.collection='projectApplications' and l.id=a.id where l.original->>'status'='Accepted';
insert into campus_private.project_history(project_id,revision,event,at_ms) select id,1,'Historical import',changed_ms from campus_private.projects;
insert into campus_private.project_messages(project_id,id,sender,body,created_ms)
select p.id,l.id,a.uid,l.original->>'content',(l.original->>'createdAt')::bigint
from campus_private.project_lineage l join campus_private.projects p on l.collection='projects/'||p.id||'/messages'
join campus_private.accounts a on a.uid::text=l.original->>'authorId'
where length(trim(l.original->>'content'))>0 and l.original->>'createdAt' ~ '^[0-9]{1,15}$'
 and not exists(select from jsonb_object_keys(l.original) k where lower(k) like any(array['%file%','%attachment%','%url%','%path%']));
update campus_private.project_lineage l set disposition='reconciled' where
 (collection='projects' and exists(select from campus_private.projects p where p.id=l.id)) or
 (collection='projectApplications' and exists(select from campus_private.project_applications a where a.id=l.id)) or
 exists(select from campus_private.project_messages m where collection='projects/'||m.project_id||'/messages' and m.id=l.id);

-- Rebuild the public listing from an explicit column list. Held originals and
-- historical file locators remain available only in private lineage.
create view campus_private.project_listings as
select p.id,jsonb_build_object('ownerId',p.owner_id,'ownerName',coalesce(profile.data->>'name','Campus member'),
 'title',p.title,'description',p.description,'outcome',p.outcome,'categoryId',p.category_id,'category',category.name,
 'skills',array_to_string(p.skills,', '),'roles',array_to_string(p.roles,', '),'difficulty',p.difficulty,'capacity',p.capacity,
 'memberCount',(select count(*) from campus_private.project_members m where m.project_id=p.id and m.ended_ms is null),
 'applicationDeadline',p.deadline_ms,'duration',p.duration,'status',p.status,'admissions',p.admissions,
 'visibility',case when p.visible then 'Published' else 'Removed' end,'revision',p.revision,'createdAt',p.created_ms,'updatedAt',p.changed_ms)||p.links as data
from campus_private.projects p left join public.campus_records profile on profile.collection='profiles' and profile.id=p.owner_id::text
left join campus_private.catalog_items category on category.id=p.category_id;
update public.campus_records r set data=l.data from campus_private.project_listings l where r.collection='projects' and r.id=l.id;
update public.campus_records r set data='{"visibility":"Held"}' where r.collection='projects' and not exists(select from campus_private.projects p where p.id=r.id);
-- Private reads go through named participant-scoped commands. Existing URLs
-- cannot return stale legacy message bodies or application narratives.
create policy project_private_commands_only on public.campus_records as restrictive for select to authenticated
 using(collection<>'projectApplications' and collection not like 'projects/%/messages');
create table campus_private.project_uploads (
 id uuid primary key, project_id text not null references campus_private.projects, sender uuid not null references campus_private.accounts,
 object_key text not null unique, mime text not null check(mime in ('application/pdf','image/jpeg','image/png')),
 size_bytes integer not null check(size_bytes between 1 and 5000000), digest text not null check(digest ~ '^[0-9a-f]{64}$'),
 created_at timestamptz not null default now()
);
alter table campus_private.project_uploads enable row level security;
revoke all on campus_private.project_uploads from public,anon,authenticated;
alter table campus_private.project_attachments add column upload_id uuid not null unique references campus_private.project_uploads;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('project-workspace','project-workspace',false,5000000,array['application/pdf','image/jpeg','image/png']);
create function campus_private.can_stage_project_file(object_name text) returns boolean
language sql stable security definer set search_path='' as $$
 select campus_private.mentorship_session_live() and campus_private.member_access() and exists(select from campus_private.project_uploads u
 join campus_private.projects p on p.id=u.project_id and p.visible and p.status not in ('Completed','Cancelled')
 join campus_private.project_members m on m.project_id=p.id and m.member=auth.uid() and m.ended_ms is null
 where u.sender=auth.uid() and u.object_key=object_name and u.created_at>now()-interval '1 hour'
 and not exists(select from campus_private.project_attachments f where f.upload_id=u.id))
$$;
revoke all on function campus_private.can_stage_project_file(text) from public,anon;
grant execute on function campus_private.can_stage_project_file(text) to authenticated;
create policy project_stage_insert on storage.objects for insert to authenticated with check(bucket_id='project-workspace' and campus_private.can_stage_project_file(name));
create policy project_no_raw_read on storage.objects as restrictive for select to public using(bucket_id<>'project-workspace');
create policy project_no_raw_update on storage.objects as restrictive for update to public using(bucket_id<>'project-workspace');
create policy project_no_raw_delete on storage.objects as restrictive for delete to public using(bucket_id<>'project-workspace');
