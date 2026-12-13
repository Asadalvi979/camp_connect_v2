-- FR-039–048, FR-099 and A09–A11. Preserve legacy metadata in a restricted
-- reconciliation register; a metadata row alone never establishes possession.
create table campus_private.resource_reconciliation (
  id text primary key, original jsonb not null, classification text not null,
  captured_at timestamptz not null default now()
);
insert into campus_private.resource_reconciliation(id,original,classification)
select id,data,case
  when not exists(select from campus_private.accounts a where a.uid::text=data->>'authorId') then 'unresolved ownership'
  when nullif(btrim(data->>'title'),'') is null then 'invalid metadata'
  when coalesce(data->>'url','') ~* '(resourcekey=|token=|/object/sign/|drive.google.com)' then 'legacy bearer reference'
  when nullif(data->>'url','') is not null then 'external reference requiring review'
  else 'missing or unverified file' end
from public.campus_records where collection='resources';

create function campus_private.resource_summary(body jsonb) returns jsonb
language sql immutable set search_path='' as $$
  select coalesce(jsonb_object_agg(k,v),'{}'::jsonb)
  from jsonb_each(body) as e(k,v) where k=any(array['title','description','authorId',
    'authorName','authorCategory','status','createdAt','updatedAt','type','subject','course',
    'categoryId','departmentId','programId','semesterId','offeringId','courseId','department',
    'program','semester','academicSession','revision','version','format','bytes','sha256','fileAvailable'])
    and jsonb_typeof(v) in ('number','string','boolean') and v::text !~* '(https?://|/object/sign/)'
$$;
update public.campus_records set data=campus_private.resource_summary(data)||'{"fileAvailable":false}'::jsonb
where collection='resources';
-- Reject a legacy producer even when it writes through a trusted compatibility adapter.
alter table public.campus_records add constraint resource_safe_projection
check(collection<>'resources' or data=campus_private.resource_summary(data));

create table campus_private.academic_files (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references campus_private.accounts(uid),
  operation uuid not null unique, epoch bigint not null, object_key text not null unique,
  format text not null check(format in ('pdf','docx','pptx','xlsx')),
  size_bytes integer not null check(size_bytes between 1 and 10000000),
  digest text not null check(digest ~ '^[a-f0-9]{64}$'),
  state text not null default 'staged' check(state in ('staged','validated','attached','retired','rejected')),
  created_at timestamptz not null default now(), expires_at timestamptz not null default now()+interval '1 day',
  unique(id,owner_id)
);
create index academic_files_cleanup on campus_private.academic_files(state,expires_at);
create table campus_private.academic_resources (
  id text primary key, owner_id uuid not null references campus_private.accounts(uid),
  current_file uuid not null unique, foreign key(current_file,owner_id) references campus_private.academic_files(id,owner_id),
  category_id uuid not null references campus_private.catalog_items(id),
  department_id uuid not null references campus_private.catalog_items(id),
  program_id uuid not null references campus_private.catalog_items(id),
  semester_id uuid not null references campus_private.catalog_items(id),
  offering_id uuid not null references campus_private.catalog_items(id),
  sharing_confirmed boolean not null check(sharing_confirmed),
  title text not null, description text not null, academic_year text,
  status text not null check(status in ('Published','Under Review','Restricted','Removed')),
  revision integer not null default 1 check(revision>0), created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index academic_resource_page on campus_private.academic_resources(status,created_at desc,id desc);
create index academic_resource_catalog on campus_private.academic_resources(department_id,program_id,semester_id,offering_id);
create index academic_resource_category on campus_private.academic_resources(category_id);
alter table campus_private.academic_files enable row level security;
alter table campus_private.academic_resources enable row level security;
alter table campus_private.resource_reconciliation enable row level security;
revoke all on campus_private.academic_files,campus_private.academic_resources,campus_private.resource_reconciliation from public,anon,authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('academic-files','academic-files',false,10000000,array['application/pdf',
'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
'application/vnd.openxmlformats-officedocument.presentationml.presentation',
'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']);
create function campus_private.academic_stage_allowed(key text) returns boolean
language sql stable security definer set search_path='' as $$
  select campus_private.member_access() and exists(select from campus_private.academic_files f
    join campus_private.accounts a on a.uid=f.owner_id and a.epoch=f.epoch
    where f.owner_id=auth.uid() and f.object_key=key and f.state='staged' and f.expires_at>now())
$$;
revoke all on function campus_private.academic_stage_allowed(text) from public,anon;
grant execute on function campus_private.academic_stage_allowed(text) to authenticated;
create policy academic_stage_insert on storage.objects for insert to authenticated
with check(bucket_id='academic-files' and campus_private.academic_stage_allowed(name));
-- Broker-only reads, including listing, signing and overwriting.
create policy academic_private_reads on storage.objects as restrictive for select to public using(bucket_id<>'academic-files');
create policy academic_private_updates on storage.objects as restrictive for update to public using(bucket_id<>'academic-files');
create policy academic_private_deletes on storage.objects as restrictive for delete to public using(bucket_id<>'academic-files');

create policy academic_under_review on public.campus_records for select to authenticated
using(collection='resources' and data->>'status'='Under Review' and campus_private.member_access());
create index resource_library_chronology on public.campus_records((coalesce(data->>'createdAt','0')),id) where collection='resources';
