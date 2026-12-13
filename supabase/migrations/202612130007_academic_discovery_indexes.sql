-- Match the compatibility read projection's keyset order, including historic rows
-- without a recorded creation timestamp. The private relational tables remain the file authority.
create index resource_library_time_key on public.campus_records
  ((case when data->>'createdAt' ~ '^[0-9]{1,16}$' then (data->>'createdAt')::bigint else 0 end) desc,id desc)
  where collection='resources' and data->>'status' in ('Published','Under Review');
create index resource_library_academic_scope on public.campus_records
  ((data->>'departmentId'),(data->>'programId'),(data->>'semesterId'),(data->>'offeringId'))
  where collection='resources';
create index resource_library_type on public.campus_records((data->>'categoryId')) where collection='resources';
-- Earlier resource reports sometimes contained an external locator in their snapshot.
-- Preserve the previous administrative record for reconciliation only.
create table campus_private.resource_report_reconciliation (
  id text primary key, original jsonb not null, captured_at timestamptz not null default now()
);
alter table campus_private.resource_report_reconciliation enable row level security;
revoke all on campus_private.resource_report_reconciliation from public,anon,authenticated;
insert into campus_private.resource_report_reconciliation(id,original)
select id,data from public.campus_records where collection='reports' and data->>'type'='resource'
and coalesce(data->>'snapshot','') ~* '(https?://|/object/sign/)';
update public.campus_records as r set data=jsonb_set(r.data,'{snapshot}',to_jsonb(
  coalesce((select p.data->>'title' from public.campus_records p where p.collection='resources' and p.id=r.data->>'resourceId'),'Historical resource')))
where r.collection='reports' and exists(select from campus_private.resource_report_reconciliation a where a.id=r.id);
