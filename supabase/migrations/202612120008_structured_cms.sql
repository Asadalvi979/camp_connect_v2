-- Owner amendment CMS-01 to FR-001/FR-092. Existing claims are immutable evidence.
alter table campus_private.catalog_items drop constraint catalog_items_kind_check;
alter table campus_private.catalog_items add constraint catalog_items_kind_check
 check(kind in ('department','program','semester','course','offering','category','session')),
 add column admission_year integer,
 add column cms_code text,
 add constraint admission_session_format check(
   (kind='session')=(admission_year is not null) and
   (kind<>'session' or (admission_year between 1000 and 9999 and code is not null and
     code collate "C" ~ '^[FS][0-9]{2}$' and right(code,2)=right(admission_year::text,2)))),
 add constraint program_cms_format check(cms_code is null or
   (kind='program' and cms_code collate "C" ~ '^[A-Z0-9]{1,50}$'));
create unique index catalog_current_cms_code on campus_private.catalog_items(cms_code) where cms_code is not null;

create table campus_private.cms_origins (
 claim_id bigint primary key references campus_private.cms_claims(id),
 session_id uuid not null references campus_private.catalog_items(id),
 department_id uuid not null references campus_private.catalog_items(id),
 program_id uuid not null references campus_private.catalog_items(id),
 session_code text not null, program_code text not null,
 registration_number text not null check(registration_number collate "C" ~ '^[0-9]{4}$')
);
alter table campus_private.cms_origins enable row level security;
revoke all on campus_private.cms_origins from public,anon,authenticated;

-- Operator-only intake. The ledger and held reservations keep their original spelling.
create view campus_private.cms_reconciliation as
with owners as (
 select uid::text as owner,cms as original,'ledger' as source from campus_private.cms_claims where released_at is null
 union all
 select original->>'uid',id,'held reservation' from campus_private.identity_lineage
 where collection='cmsReservations' and disposition like 'hold:%'
), collisions as (
 select lower(btrim(original) collate "C") as norm from owners group by 1 having count(distinct owner)>1
)
select o.*,case when c.norm is not null or owner is null or source='held reservation' then 'unresolved'
 when original collate "C" ~ '^[FS][0-9]{2}-[A-Z0-9]+-[0-9]{4}$' then 'canonical'
 else 'noncanonical' end as classification from owners o left join collisions c on c.norm=lower(btrim(o.original) collate "C");
revoke all on campus_private.cms_reconciliation from public,anon,authenticated;

create or replace function public.campus_catalog(kind_name text, parent uuid default null, category_type text default '', search_text text default '',
 management boolean default false, state_filter text default 'all', page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare uid uuid:=auth.uid(); member boolean; items jsonb;
begin
 if management and not campus_private.is_admin() then raise exception 'Active administrator required' using errcode='42501'; end if;
 select exists(select from campus_private.accounts a where a.uid=auth.uid() and a.status='Active' and campus_private.session_current(a.uid,auth.jwt()->>'session_id')) into member;
 if not management and not member and kind_name not in ('department','program','semester') then raise exception 'Member access required' using errcode='42501'; end if;
 if page_offset<0 or length(search_text)>100 or state_filter not in ('all','active','inactive') then raise exception 'Invalid filter' using errcode='22023';end if;
 select coalesce(jsonb_agg(body order by pos,label,rid),'[]') into items from (
 select i.sort_order as pos,i.name as label,i.id as rid,
 jsonb_build_object('id',i.id,'kind',i.kind,'name',case when i.kind='offering' then coalesce(c.name,i.name) else i.name end,
 'parentId',i.parent_id,'courseId',i.course_id,'domain',i.domain,'ordinal',i.ordinal,'code',i.code) ||
 case when management then jsonb_build_object('description',i.description,'active',i.active,'available',i.available,
 'cmsCode',m.cms_code,'admissionYear',m.admission_year,'provenance',i.provenance,'revision',i.revision,'order',i.sort_order,'parentName',p.name) else '{}'::jsonb end body
 from campus_private.catalog_availability i join campus_private.catalog_items m on m.id=i.id left join campus_private.catalog_items p on p.id=i.parent_id left join campus_private.catalog_items c on c.id=i.course_id
 where i.kind=kind_name and (parent is null or i.parent_id=parent) and (category_type='' or i.domain=category_type)
 and (management or i.available) and (state_filter='all' or i.available=(state_filter='active'))
 and (search_text='' or position(lower(search_text) in lower(concat_ws(' ',i.name,i.code,c.name)))>0)
 order by i.sort_order,i.name,i.id limit 31 offset page_offset) rows;
 return jsonb_build_object('items',case when jsonb_array_length(items)>30 then items-30 else items end,'more',jsonb_array_length(items)>30);
end $$;

create or replace function public.campus_catalog_write(command text, item jsonb, reason text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare prev campus_private.catalog_items; rec campus_private.catalog_items; parent_row campus_private.catalog_availability;
 course_row campus_private.catalog_availability; k text:=item->>'kind'; parent uuid:=(item->>'parentId')::uuid;
 course uuid:=(item->>'courseId')::uuid; new_name text:=btrim(item->>'name');
begin
 perform pg_advisory_xact_lock(30808001);
 perform 1 from campus_private.accounts a where a.uid=auth.uid() and a.status='Active' and a.role='Admin'
 and campus_private.session_current(a.uid,auth.jwt()->>'session_id') for share;
 if not found then raise exception 'Active administrator required' using errcode='42501';end if;
 if coalesce(length(btrim(reason)),0) not between 1 and 500 then raise exception 'A reason is required' using errcode='22023';end if;
 if command='create' then
   if item ?| array['id','active','provenance','revision'] then raise exception 'Creation must be proposed' using errcode='22023'; end if;
   if parent is not null then select * into parent_row from campus_private.catalog_availability where id=parent;
     if not coalesce(parent_row.available,false) then raise exception 'Choose an active parent' using errcode='22023';end if; end if;
   if course is not null then select * into course_row from campus_private.catalog_availability where id=course and kind='course';
     if not coalesce(course_row.available,false) then raise exception 'Choose an active course' using errcode='22023';end if; end if;
   insert into campus_private.catalog_items(kind,parent_id,course_id,domain,name,code,description,ordinal,sort_order,admission_year,cms_code)
   values(k,parent,course,coalesce(item->>'domain',''),case when k='offering' then course_row.name else new_name end,
    nullif(btrim(item->>'code'),''),coalesce(btrim(item->>'description'),''),(item->>'ordinal')::int,coalesce((item->>'order')::int,0),(item->>'admissionYear')::int,nullif(item->>'cmsCode','')) returning * into rec;
 else
   select * into strict prev from campus_private.catalog_items where id=(item->>'id')::uuid for update;
   if prev.revision is distinct from (item->>'revision')::bigint then raise exception 'Catalog record changed. Refresh.' using errcode='40003';end if;
   if item ?| array['parentId','courseId','domain','ordinal','provenance','active','kind'] then raise exception 'Record scope is immutable' using errcode='22023';end if;
   if item?'admissionYear' or (prev.kind='session' and item?'code' and item->>'code' is distinct from prev.code) then
     raise exception 'Admission cohort identity is immutable' using errcode='22023';end if;
   if command='edit' then
     update campus_private.catalog_items set name=coalesce(new_name,name),code=case when item?'code' then nullif(btrim(item->>'code'),'') else code end,
     cms_code=case when item?'cmsCode' then nullif(item->>'cmsCode','') else cms_code end,
     description=coalesce(btrim(item->>'description'),description),sort_order=coalesce((item->>'order')::int,sort_order),
     revision=revision+1,changed_at=now() where id=prev.id returning * into rec;
   elsif command in ('activate','deactivate') and prev.active<>(command='activate') then
     if command='activate' and exists(select from campus_private.catalog_availability where id in (prev.parent_id,prev.course_id) and not available)
       then raise exception 'Restore parent relationships first' using errcode='22023';end if;
     update campus_private.catalog_items set active=command='activate',
      provenance=case when command='activate' and provenance='proposed' then
       case when exists(select from campus_private.catalog_fixture_mode) then 'synthetic' else 'approved' end else provenance end,
      revision=revision+1,changed_at=now() where id=prev.id returning * into rec;
   else raise exception 'Invalid lifecycle transition' using errcode='22023';end if;
 end if;
 insert into campus_private.catalog_events(actor,target,operation,reason,previous,result)
 values(auth.uid(),rec.id,command,btrim(reason),case when prev.id is not null then to_jsonb(prev) end,to_jsonb(rec));
 return jsonb_build_object('id',rec.id,'revision',rec.revision,'active',rec.active);
end $$;


-- Public intake contains approved catalog labels and codes only. Archived values
-- can be chosen exclusively through the Alumni historical registration path.
create function public.campus_cms_options(kind_name text, parent uuid default null, historical boolean default false,
 search_text text default '', page_offset integer default 0) returns jsonb
language sql stable security definer set search_path='' as $$
 with permitted as (
  select a.* from campus_private.catalog_availability a where a.available or
   (historical and (a.provenance='approved' or (a.provenance='synthetic' and exists(select from campus_private.catalog_fixture_mode))))
 ), choices as (
  select i.id,i.kind,i.name,i.parent_id,i.code,m.cms_code,i.available,i.sort_order
  from permitted i join campus_private.catalog_items m on i.id=m.id
  where i.kind=kind_name and i.kind in ('department','program','session')
   and (i.kind<>'program' or (parent=i.parent_id and m.cms_code is not null and exists(select from permitted d where d.id=parent)))
   and length(search_text)<=100 and position(lower(search_text) in lower(concat_ws(' ',i.name,i.code,m.cms_code)))>0
  order by i.sort_order,i.name,i.id limit 31 offset greatest(0,page_offset)
 ), page as (select * from choices order by sort_order,name,id limit 30)
 select jsonb_build_object('more',(select count(*)>30 from choices),'items',
 coalesce((select jsonb_agg(jsonb_build_object('id',id,'name',name,'kind',kind,'parentId',parent_id,'code',code,
 'cmsCode',cms_code,'available',available) order by sort_order,name,id) from page),'[]'::jsonb))
$$;
revoke all on function public.campus_cms_options(text,uuid,boolean,text,integer) from public;
grant execute on function public.campus_cms_options(text,uuid,boolean,text,integer) to anon,authenticated;

-- Keep the established identity, consent, OTP and claim writer private behind
-- the new intake contract. Both Auth insertion and the verified Edge command call it.
alter function campus_private.register_identity(uuid,jsonb) rename to register_catalog_identity;
revoke all on function campus_private.register_catalog_identity(uuid,jsonb) from public,anon,authenticated;
create function campus_private.register_identity(subject uuid, form jsonb) returns jsonb
language plpgsql set search_path='' as $$
declare
 s uuid:=(form->>'admissionSessionId')::uuid; d uuid:=(form->>'departmentId')::uuid; p uuid:=(form->>'programId')::uuid;
 number text:=form->>'registrationNumber'; full_id text; session_code text; program_code text;
 dept_name text; program_name text; existing campus_private.cms_claims; origin campus_private.cms_origins;
 historic boolean:=coalesce(form->'historicalAcademic'='true'::jsonb,false); response jsonb;
begin
 perform 1 from auth.users where id=subject for update;
 select * into existing from campus_private.cms_claims where uid=subject and released_at is null;
 if existing.id is not null then
   select * into origin from campus_private.cms_origins where claim_id=existing.id;
   if origin.claim_id is null then
     if form ?| array['registrationNumber','admissionSessionId'] then
       raise exception 'Existing identity requires its original registration' using errcode='22023';
     end if;
     return campus_private.register_catalog_identity(subject,form);
   end if;
   if (s,d,p,number) is distinct from (origin.session_id,origin.department_id,origin.program_id,origin.registration_number) then
     raise exception 'Registration components conflict with the original claim' using errcode='22023';
   end if;
   full_id:=existing.cms;
 else
   perform pg_advisory_xact_lock_shared(30808001);
   if historic and form->>'category' is distinct from 'Alumni' then
     raise exception 'Historical selection requires Alumni review' using errcode='22023'; end if;
   select cohort.code,prog.cms_code,dep.name,prog.name into session_code,program_code,dept_name,program_name
   from campus_private.catalog_items cohort cross join campus_private.catalog_items prog
   join campus_private.catalog_items dep on dep.id=prog.parent_id
   where cohort.id=s and cohort.kind='session' and prog.id=p and prog.kind='program' and dep.id=d and dep.kind='department'
    and prog.cms_code is not null and not exists(
      select from campus_private.catalog_availability i where i.id in(s,d,p)
      and not (i.available or (historic and (i.provenance='approved' or
       (i.provenance='synthetic' and exists(select from campus_private.catalog_fixture_mode))))));
   if not found then raise exception 'Select a permitted admission session and degree program' using errcode='22023';end if;
   full_id:=session_code||'-'||program_code||'-'||number;
 end if;
 if jsonb_typeof(form->'registrationNumber') is distinct from 'string' or number collate "C" !~ '^[0-9]{4}$' or
    (form?'cmsId' and (jsonb_typeof(form->'cmsId') is distinct from 'string' or upper((form->>'cmsId') collate "C") is distinct from full_id)) then
   raise exception 'Check the four-digit registration number and generated CMS ID' using errcode='22023';end if;
 form:=(form-array['registrationNumber','admissionSessionId'])||jsonb_build_object('cmsId',full_id);
 if historic then
   if form->>'semesterId' is not null then raise exception 'Alumni do not have a current semester' using errcode='22023';end if;
   form:=(form-array['departmentId','programId','semesterId'])||jsonb_build_object(
     'department',coalesce(form->>'department',dept_name),'degree',coalesce(form->>'degree',program_name));
 end if;
 response:=campus_private.register_catalog_identity(subject,form);
 if existing.id is null then
   insert into campus_private.cms_origins select c.id,s,d,p,session_code,program_code,number from campus_private.cms_claims c
    where uid=subject and released_at is null;
 end if;
 return response;
end $$;
revoke all on function campus_private.register_identity(uuid,jsonb) from public,anon,authenticated;
