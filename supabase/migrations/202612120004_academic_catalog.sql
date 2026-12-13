-- FR-118 / BR-024: one lifecycle for six catalog record types. Typed foreign
-- keys constrain each parent and prevent a category or course acting as a program.
create table campus_private.catalog_items (
 id uuid primary key default gen_random_uuid(),
 kind text not null check(kind in ('department','program','semester','course','offering','category')),
 parent_id uuid, parent_kind text generated always as (case kind when 'program' then 'department' when 'semester' then 'program' when 'offering' then 'semester' end) stored,
 course_id uuid, course_kind text generated always as (case when kind='offering' then 'course' end) stored,
 domain text not null default '' check(domain in ('','resource','community','project','mentorship')),
 name text not null check(length(btrim(name)) between 1 and 100 and name=btrim(name) and name !~ '[[:cntrl:]]'),
 code text check(length(code) between 1 and 50 and code=btrim(code)), description text not null default '' check(length(description)<=500),
 ordinal integer, sort_order integer not null default 0,
 provenance text not null default 'proposed' check(provenance in ('proposed','approved','synthetic')),
 active boolean not null default false, revision bigint not null default 1,
 created_at timestamptz not null default now(), changed_at timestamptz not null default now(),
 unique(id,kind), foreign key(parent_id,parent_kind) references campus_private.catalog_items(id,kind),
 foreign key(course_id,course_kind) references campus_private.catalog_items(id,kind),
 check((parent_id is null)=(parent_kind is null)), check((course_id is not null)=(kind='offering')),
 check((domain<>'')=(kind='category')), check((ordinal is not null)=(kind='semester') and (ordinal is null or ordinal>0)),
 check(not active or provenance<>'proposed')
);
create unique index catalog_name_scope on campus_private.catalog_items(kind,domain,parent_id,lower(regexp_replace(name,'[[:space:]]+',' ','g'))) nulls not distinct where kind<>'offering';
create unique index catalog_code_scope on campus_private.catalog_items(kind,domain,parent_id,lower(code)) nulls not distinct where code is not null;
create unique index catalog_semester_number on campus_private.catalog_items(parent_id,ordinal) where kind='semester';
create unique index catalog_course_offered on campus_private.catalog_items(parent_id,course_id) where kind='offering';
create index catalog_picker on campus_private.catalog_items(kind,parent_id,domain,sort_order,id);
create table campus_private.catalog_fixture_mode (singleton boolean primary key default true check(singleton));
-- Empty on every installation. Only the guarded local fixture loader inserts here.
create table campus_private.catalog_events (
 id bigint generated always as identity primary key, actor uuid not null references campus_private.accounts(uid),
 target uuid not null references campus_private.catalog_items(id), operation text not null, reason text not null,
 previous jsonb, result jsonb not null, happened_at timestamptz not null default now()
);
create index catalog_event_target on campus_private.catalog_events(target,happened_at);
create view campus_private.catalog_availability as
 select i.*,coalesce(i.active and coalesce(p.active,true) and coalesce(g.active,true) and coalesce(h.active,true) and coalesce(c.active,true)
 and ('synthetic' <> all(array[i.provenance,coalesce(p.provenance,''),coalesce(g.provenance,''),coalesce(h.provenance,''),coalesce(c.provenance,'')])
 or exists(select from campus_private.catalog_fixture_mode)),false) as available
 from campus_private.catalog_items i left join campus_private.catalog_items p on p.id=i.parent_id
 left join campus_private.catalog_items g on g.id=p.parent_id left join campus_private.catalog_items h on h.id=g.parent_id
 left join campus_private.catalog_items c on c.id=i.course_id;

create function public.campus_catalog(kind_name text, parent uuid default null, category_type text default '', search_text text default '',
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
 'provenance',i.provenance,'revision',i.revision,'order',i.sort_order,'parentName',p.name) else '{}'::jsonb end body
 from campus_private.catalog_availability i left join campus_private.catalog_items p on p.id=i.parent_id left join campus_private.catalog_items c on c.id=i.course_id
 where i.kind=kind_name and (parent is null or i.parent_id=parent) and (category_type='' or i.domain=category_type)
 and (management or i.available) and (state_filter='all' or i.available=(state_filter='active'))
 and (search_text='' or position(lower(search_text) in lower(concat_ws(' ',i.name,i.code,c.name)))>0)
 order by i.sort_order,i.name,i.id limit 31 offset page_offset) rows;
 return jsonb_build_object('items',case when jsonb_array_length(items)>30 then items-30 else items end,'more',jsonb_array_length(items)>30);
end $$;

create function public.campus_catalog_write(command text, item jsonb, reason text) returns jsonb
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
   insert into campus_private.catalog_items(kind,parent_id,course_id,domain,name,code,description,ordinal,sort_order)
   values(k,parent,course,coalesce(item->>'domain',''),case when k='offering' then course_row.name else new_name end,
    nullif(btrim(item->>'code'),''),coalesce(btrim(item->>'description'),''),(item->>'ordinal')::int,coalesce((item->>'order')::int,0)) returning * into rec;
 else
   select * into strict prev from campus_private.catalog_items where id=(item->>'id')::uuid for update;
   if prev.revision is distinct from (item->>'revision')::bigint then raise exception 'Catalog record changed. Refresh.' using errcode='40003';end if;
   if item ?| array['parentId','courseId','domain','ordinal','provenance','active','kind'] then raise exception 'Record scope is immutable' using errcode='22023';end if;
   if command='edit' then
     update campus_private.catalog_items set name=coalesce(new_name,name),code=case when item?'code' then nullif(btrim(item->>'code'),'') else code end,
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

create table campus_private.academic_assignments (
 uid uuid primary key references campus_private.accounts(uid), department_id uuid not null references campus_private.catalog_items(id),
 program_id uuid not null references campus_private.catalog_items(id), semester_id uuid references campus_private.catalog_items(id),
 verified_by uuid references campus_private.accounts(uid), changed_at timestamptz not null default now()
);
create table campus_private.academic_requests (
 id uuid primary key default gen_random_uuid(), uid uuid not null references campus_private.accounts(uid), department_id uuid not null references campus_private.catalog_items(id),
 program_id uuid not null references campus_private.catalog_items(id), semester_id uuid references campus_private.catalog_items(id), base_version bigint not null,
 reason text not null, previous_assignment jsonb, decision text, decided_by uuid references campus_private.accounts(uid), decided_at timestamptz, decision_reason text,
 created_at timestamptz not null default now()
);
create unique index one_academic_request on campus_private.academic_requests(uid) where decision is null;
create table campus_private.academic_lineage (
 collection text not null,id text not null,original jsonb not null, primary key(collection,id)
);
-- Snapshot the academic subset only. Matching text never grants a membership.
insert into campus_private.academic_lineage
select collection,id,(select jsonb_object_agg(key,value) from jsonb_each(data)
 where key in ('department','course','degree','program','semester','subject','category','academicSession','graduationYear'))
from public.campus_records where (collection in ('accounts','profiles','resources','projects','communities') or collection like '%mentorship%')
and data ?| array['department','course','degree','program','semester','subject','category','academicSession','graduationYear'];
insert into campus_private.academic_lineage
select 'auth_registration',id::text,(select jsonb_object_agg(key,value) from jsonb_each(raw_user_meta_data->'registration')
 where key in ('department','degree','semester','graduationYear'))
from auth.users where jsonb_typeof(raw_user_meta_data->'registration')='object' and (raw_user_meta_data->'registration') ?| array['department','degree','semester','graduationYear'];

create function campus_private.academic_labels(d uuid,p uuid,s uuid,needs_semester boolean) returns jsonb
language plpgsql stable set search_path='' as $$
declare result jsonb;
begin
 perform pg_advisory_xact_lock_shared(30808001);
 select jsonb_build_object('department',dep.name,'degree',prog.name,'semester',sem.ordinal,
 'departmentId',dep.id,'programId',prog.id,'semesterId',sem.id) into result
 from campus_private.catalog_availability dep join campus_private.catalog_availability prog on prog.parent_id=dep.id and prog.kind='program' and prog.available
 left join campus_private.catalog_availability sem on sem.parent_id=prog.id and sem.kind='semester' and sem.id=s and sem.available
 where dep.kind='department' and dep.id=d and dep.available and prog.id=p and (not needs_semester or sem.id is not null)
 and (s is null or sem.id is not null);
 if result is null then raise exception 'Academic selection is unavailable or incompatible' using errcode='22023';end if;
 return result;
end $$;

-- Defense in depth for trusted writers and future import jobs.
create function campus_private.validate_academic_chain() returns trigger language plpgsql set search_path='' as $$
begin
 -- Graduation clears a semester and its verification, including for retired programs.
 if tg_op='UPDATE' and new.department_id=old.department_id and new.program_id=old.program_id and
 new.semester_id is null and new.verified_by is null and exists(select from campus_private.accounts where uid=new.uid and role='Alumni') then return new;end if;
 perform campus_private.academic_labels(new.department_id,new.program_id,new.semester_id,
   (select role='Student' from campus_private.accounts where uid=new.uid));
 return new;
end $$;
create trigger check_assignment before insert or update of department_id,program_id,semester_id on campus_private.academic_assignments
 for each row execute function campus_private.validate_academic_chain();
create trigger check_academic_request before insert on campus_private.academic_requests for each row execute function campus_private.validate_academic_chain();

create function public.campus_academic_request(selection jsonb, expected bigint, explanation text) returns uuid
language plpgsql security definer set search_path='' as $$
declare a campus_private.accounts; req uuid;
begin
 select * into a from campus_private.accounts where uid=auth.uid() for update;
 if a.uid is null or a.role not in ('Student','Alumni') or a.status<>'Active' or not campus_private.session_current(a.uid,auth.jwt()->>'session_id') then
 raise exception 'Active member required' using errcode='42501';end if;
 if expected is distinct from a.version then raise exception 'Refresh your account' using errcode='40003';end if;
 if coalesce(length(btrim(explanation)),0) not between 1 and 500 then raise exception 'Explain the correction' using errcode='22023';end if;
 insert into campus_private.academic_requests(uid,department_id,program_id,semester_id,base_version,reason)
 values(a.uid,(selection->>'departmentId')::uuid,(selection->>'programId')::uuid,(selection->>'semesterId')::uuid,a.version,btrim(explanation)) returning id into req;
 return req;
end $$;
create function public.campus_academic_reviews(page_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if not campus_private.is_admin() then raise exception 'Administrator required' using errcode='42501';end if;
 return (select coalesce(jsonb_agg(body),'[]') from (
 select jsonb_build_object('id',r.id,'uid',r.uid,'member',a.data->>'name','from',concat_ws(' · ',a.data->>'department',a.data->>'degree'),
 'to',concat_ws(' · ',d.name,p.name,s.name),'reason',r.reason,'version',r.base_version) body
 from campus_private.academic_requests r join public.campus_records a on a.collection='accounts' and a.id=r.uid::text
 join campus_private.catalog_items d on d.id=r.department_id join campus_private.catalog_items p on p.id=r.program_id
 left join campus_private.catalog_items s on s.id=r.semester_id where decision is null order by r.created_at,r.id limit 30 offset greatest(page_offset,0)) q);
end $$;
create function public.campus_academic_decide(request_id uuid, approve boolean, reason text) returns void
language plpgsql security definer set search_path='' as $$
declare r campus_private.academic_requests; a campus_private.accounts; labels jsonb;
begin
 if not campus_private.is_admin() then raise exception 'Administrator required' using errcode='42501';end if;
 select * into strict r from campus_private.academic_requests where id=request_id for update;
 perform 1 from campus_private.accounts where uid in (auth.uid(),r.uid) order by uid for update;
 if not campus_private.is_admin() or auth.uid()=r.uid then raise exception 'Administrator required' using errcode='42501';end if;
 select * into strict a from campus_private.accounts where uid=r.uid;
 if r.decision is not null or approve is null then raise exception 'Request was already reviewed' using errcode='40003';end if;
 if coalesce(length(btrim(reason)),0) not between 1 and 500 then raise exception 'A review reason is required' using errcode='22023';end if;
 if approve then
  if a.version<>r.base_version or a.status<>'Active' then raise exception 'Account changed. Decline and request a fresh review.' using errcode='40003';end if;
  labels:=campus_private.academic_labels(r.department_id,r.program_id,r.semester_id,a.role='Student');
  update campus_private.academic_requests set previous_assignment=jsonb_build_object(
    'assignment',(select to_jsonb(old) from campus_private.academic_assignments old where uid=a.uid),
    'display',(select jsonb_build_object('department',data->'department','degree',data->'degree','semester',data->'semester')
     from public.campus_records where collection='accounts' and id=a.uid::text)) where id=r.id;
  insert into campus_private.academic_assignments values(a.uid,r.department_id,r.program_id,r.semester_id,auth.uid(),now())
   on conflict(uid) do update set department_id=excluded.department_id,program_id=excluded.program_id,semester_id=excluded.semester_id,verified_by=excluded.verified_by,changed_at=now();
  update campus_private.accounts set version=version+1,epoch=epoch+1,revoked_at=clock_timestamp(),changed_at=now() where uid=a.uid;
  insert into campus_private.identity_events(uid,actor,action,from_status,to_status,reason,version)
   values(a.uid,auth.uid()::text,'academic assignment',a.status,a.status,btrim(reason),a.version+1);
  perform campus_private.project_identity(a.uid,labels);
 end if;
 update campus_private.academic_requests set decision=case when approve then 'approved' else 'declined' end,decided_by=auth.uid(),decided_at=now(),decision_reason=btrim(reason) where id=r.id;
end $$;

-- A catalog selection is a declaration. Department publications require a reviewed
-- assignment and an explicitly bound community. Historic text is insufficient.
create function campus_private.department_eligible(subject uuid,community_id text) returns boolean
language sql stable set search_path='' as $$
 select exists(select from campus_private.academic_assignments a join campus_private.catalog_availability d on d.id=a.department_id and d.available
 join public.campus_records g on g.collection='communities' and g.id=community_id and g.data->>'departmentId'=d.id::text
 where a.uid=subject and a.verified_by is not null)
$$;

create or replace function campus_private.register_identity(subject uuid, form jsonb) returns jsonb language plpgsql set search_path='' as $$
declare u auth.users; a campus_private.accounts; cat text:=form->>'category'; claim text:=btrim(form->>'cmsId');
 state text; details jsonb; labels jsonb; historic boolean:=form->'historicalAcademic'='true'::jsonb;
 d uuid:=(form->>'departmentId')::uuid; p uuid:=(form->>'programId')::uuid; sem uuid:=(form->>'semesterId')::uuid;
begin
 select * into strict u from auth.users where id=subject for update;
 -- Only an already-bound owner retry can omit the new academic contract.
 if not exists(select from campus_private.accounts where uid=subject) then
  if cat='Alumni' and coalesce(historic,false) and d is null and p is null and sem is null then
    null; -- applicant's original historical labels stay unresolved and confer no department entitlement.
  else
    if form ?| array['department','degree','semester'] or coalesce(historic,false) or (cat='Alumni' and sem is not null) then
      raise exception 'Submit catalog identifiers' using errcode='22023';end if;
    labels:=campus_private.academic_labels(d,p,sem,cat='Student');
    form:=form || (labels-array['departmentId','programId','semesterId']);
  end if;
 else
   select form || jsonb_build_object('degree',data->>'degree','graduationYear',data->>'graduationYear') into form from public.campus_records where collection='accounts' and id=subject::text;
 end if;
 form:=form-array['departmentId','programId','semesterId','historicalAcademic'];
 if cat is null or cat not in ('Student','Alumni') or (form - array['category','name','cmsId','semester','department','degree','graduationYear','acceptPolicies']) <> '{}' or
   form->'acceptPolicies' is distinct from 'true'::jsonb or coalesce(length(btrim(form->>'name')),0) not between 1 and 100 or
   coalesce(length(claim),0) not between 1 and 100 or claim ~ '[[:cntrl:]/]' then
   raise exception 'Invalid registration fields or missing consent' using errcode='22023'; end if;
 if u.email is null or u.email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'
   or (cat='Student' and (not campus_private.student_address(u.email)))
   or (cat='Alumni' and (lower(split_part(u.email,'@',2))='student.riphahsahiwal.edu.pk' or
     coalesce(length(btrim(form->>'degree')),0) not between 1 and 100 or coalesce(form->>'graduationYear','') !~ '^[0-9]{4}$')) then
   raise exception 'Check the registration email and academic details' using errcode='22023'; end if;
 select * into a from campus_private.accounts where uid=subject;
 if found then
   if a.role=cat and lower(a.email)=lower(u.email) and exists(select from campus_private.cms_claims where uid=subject and cms=claim and released_at is null)
    then return jsonb_build_object('status',a.status); end if;
   raise exception 'Identity already bound' using errcode='55000';
 end if;
 if exists(select from unnest(array['department','degree']) k where jsonb_typeof(form->k) is distinct from 'string'
   or length(btrim(form->>k)) not between 1 and 100 or form->>k ~ '[[:cntrl:]]') then
   raise exception 'Department and degree required' using errcode='22023'; end if;
 if exists(select from campus_private.identity_lineage where (collection='accounts' and id=subject::text)
   or (disposition like 'hold:%' and lower(btrim(case when collection='accounts' then original->>'cmsId' else id end))=lower(claim)))
   or u.raw_app_meta_data->>'admin'='true' then raise exception 'Identity requires operator review' using errcode='42501'; end if;
 state:=case when u.email_confirmed_at is null then 'Pending Email Verification' when cat='Student' then 'Active' else 'Pending Admin Review' end;
 insert into campus_private.accounts(uid,role,status,email,verified_at) values(subject,cat,state,u.email,u.email_confirmed_at);
 insert into campus_private.cms_claims(uid,cms) values(subject,claim);
 insert into campus_private.consents(uid,terms,guidelines) values(subject,'dev-terms-1','dev-guidelines-1');
 insert into campus_private.identity_events(uid,actor,action,to_status,version) values(subject,subject::text,'register',state,1);
 details:=jsonb_build_object('name',btrim(form->>'name'),'semester',case when cat='Student' then (form->>'semester')::int end,
  'department',btrim(form->>'department'),'degree',btrim(form->>'degree'),'graduationYear',case when cat='Alumni' then form->>'graduationYear' end,
  'createdAt',floor(extract(epoch from now())*1000)::bigint);
 if labels is not null then
  insert into campus_private.academic_assignments(uid,department_id,program_id,semester_id) values(subject,d,p,sem);
  details:=details||labels;
 else
  insert into campus_private.academic_lineage values('registration',subject::text,jsonb_build_object('department',form->>'department','degree',form->>'degree','graduationYear',form->>'graduationYear'));
 end if;
 perform campus_private.project_identity(subject,details);
 return jsonb_build_object('status',state);
end $$;


alter table campus_private.catalog_items enable row level security;
revoke all on campus_private.catalog_items from public,anon,authenticated;
alter table campus_private.catalog_fixture_mode enable row level security;
revoke all on campus_private.catalog_fixture_mode from public,anon,authenticated;
alter table campus_private.catalog_events enable row level security;
revoke all on campus_private.catalog_events from public,anon,authenticated;
alter table campus_private.academic_assignments enable row level security;
revoke all on campus_private.academic_assignments from public,anon,authenticated;
alter table campus_private.academic_requests enable row level security;
revoke all on campus_private.academic_requests from public,anon,authenticated;
alter table campus_private.academic_lineage enable row level security;
revoke all on campus_private.academic_lineage from public,anon,authenticated;
revoke all on campus_private.catalog_availability from public,anon,authenticated;
revoke all on function campus_private.academic_labels(uuid,uuid,uuid,boolean) from public,anon,authenticated;
revoke all on function campus_private.validate_academic_chain() from public,anon,authenticated;
revoke all on function campus_private.department_eligible(uuid,text) from public,anon,authenticated;
revoke all on function public.campus_catalog(text,uuid,text,text,boolean,text,integer) from public,anon,authenticated;
grant execute on function public.campus_catalog(text,uuid,text,text,boolean,text,integer) to anon,authenticated;
revoke all on function public.campus_catalog_write(text,jsonb,text) from public,anon,authenticated;
grant execute on function public.campus_catalog_write(text,jsonb,text) to authenticated;
revoke all on function public.campus_academic_request(jsonb,bigint,text) from public,anon,authenticated;
grant execute on function public.campus_academic_request(jsonb,bigint,text) to authenticated;
revoke all on function public.campus_academic_reviews(integer) from public,anon,authenticated;
grant execute on function public.campus_academic_reviews(integer) to authenticated;
revoke all on function public.campus_academic_decide(uuid,boolean,text) from public,anon,authenticated;
grant execute on function public.campus_academic_decide(uuid,boolean,text) to authenticated;

-- The import template supplies stable UUIDs and orders new parents first.
-- Validation uses the same constraints as staging and rolls back its own writes.
create function public.campus_catalog_import(records jsonb, validate_only boolean, reason text) returns integer
language plpgsql security definer set search_path='' as $$
declare row jsonb; rec campus_private.catalog_items; staged uuid[]:='{}'; reference uuid; n integer:=0;
begin
 perform pg_advisory_xact_lock(30808001);
 perform from campus_private.accounts a where a.uid=auth.uid() and a.role='Admin' and a.status='Active' and campus_private.session_current(a.uid,auth.jwt()->>'session_id') for share;
 if not found then raise exception 'Active administrator required' using errcode='42501';end if;
 if jsonb_typeof(records) is distinct from 'array' or jsonb_array_length(records) not between 1 and 500 or validate_only is null or coalesce(length(btrim(reason)),0) not between 1 and 500
 then raise exception 'Provide 1–500 rows and a review reference' using errcode='22023';end if;
 begin
  for row in select value from jsonb_array_elements(records) loop
   if jsonb_typeof(row)<>'object' or (row-array['id','kind','name','code','description','domain','ordinal','parentId','courseId','order'])<>'{}' then raise exception 'Invalid import columns' using errcode='22023';end if;
   foreach reference in array array[(row->>'parentId')::uuid,(row->>'courseId')::uuid] loop
    if reference is not null and not reference=any(staged) and not exists(select from campus_private.catalog_availability where id=reference and available)
      then raise exception 'Reference an available record or an earlier staged row' using errcode='22023';end if;
   end loop;
   insert into campus_private.catalog_items(id,kind,parent_id,course_id,domain,name,code,description,ordinal,sort_order)
   values((row->>'id')::uuid,row->>'kind',(row->>'parentId')::uuid,(row->>'courseId')::uuid,coalesce(row->>'domain',''),
    case when row->>'kind'='offering' then (select name from campus_private.catalog_items where id=(row->>'courseId')::uuid) else btrim(row->>'name') end,
    nullif(btrim(row->>'code'),''),coalesce(btrim(row->>'description'),''),(row->>'ordinal')::int,coalesce((row->>'order')::int,0)) returning * into rec;
   insert into campus_private.catalog_events(actor,target,operation,reason,result) values(auth.uid(),rec.id,'stage import',btrim(reason),to_jsonb(rec));
   staged:=array_append(staged,rec.id);n:=n+1;
  end loop;
  if validate_only then raise exception 'Validation complete' using errcode='P8001';end if;
 exception when sqlstate 'P8001' then null;
 end;
 return n;
end $$;
revoke all on function public.campus_catalog_import(jsonb,boolean,text) from public,anon,authenticated;
grant execute on function public.campus_catalog_import(jsonb,boolean,text) to authenticated;

create function campus_private.archive_graduating_academics() returns trigger language plpgsql set search_path='' as $$
declare a campus_private.academic_assignments;
begin
 select * into a from campus_private.academic_assignments where uid=new.uid;
 if found then
  insert into campus_private.academic_lineage values('graduation',new.uid::text,to_jsonb(a)) on conflict do nothing;
  update campus_private.academic_assignments set semester_id=null,verified_by=null,changed_at=now() where uid=new.uid;
  perform campus_private.project_identity(new.uid,jsonb_build_object('semesterId',null,'semester',null));
 end if;
 return new;
end $$;
create trigger graduate_academic_record after update of role on campus_private.accounts for each row
 when (old.role='Student' and new.role='Alumni') execute function campus_private.archive_graduating_academics();
revoke all on function campus_private.archive_graduating_academics() from public,anon,authenticated;
