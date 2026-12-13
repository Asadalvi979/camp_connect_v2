-- F01/F02 registration and F03 profile projection. Existing claims and consents are retained.
create or replace function campus_private.register_identity(subject uuid, form jsonb) returns jsonb language plpgsql set search_path='' as $$
declare u auth.users; a campus_private.accounts; cat text:=form->>'category'; claim text:=btrim(form->>'cmsId');
 state text; details jsonb;
begin
 select * into strict u from auth.users where id=subject for update;
 if cat is null or cat not in ('Student','Alumni') or (form - array['category','name','cmsId','semester','department','degree','graduationYear','acceptPolicies']) <> '{}' or
   form->'acceptPolicies' is distinct from 'true'::jsonb or coalesce(length(btrim(form->>'name')),0) not between 1 and 100 or
   coalesce(length(claim),0) not between 1 and 100 or claim ~ '[[:cntrl:]/]' then
   raise exception 'Invalid registration fields or missing consent' using errcode='22023'; end if;
 if u.email is null or u.email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'
   or (cat='Student' and (not campus_private.student_address(u.email) or coalesce(form->>'semester','') !~ '^[1-8]$'))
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
 perform campus_private.project_identity(subject,details);
 return jsonb_build_object('status',state);
end $$;

create or replace function campus_private.can_read(grp text,rid text,val jsonb) returns boolean
language plpgsql stable security definer set search_path='' as $$
declare a campus_private.accounts; target campus_private.accounts;
begin
 select * into a from campus_private.accounts where uid=auth.uid();
 if a.uid is null or (a.status='Active' and not campus_private.session_current(a.uid,auth.jwt()->>'session_id')) then return false; end if;
 if grp='accounts' then
  select * into target from campus_private.accounts where uid::text=rid;
  return target.uid is not null and (a.uid=target.uid or (a.role='Admin' and a.status='Active' and
   (target.reviewer=a.uid or target.status in ('Active','Suspended','Deactivated'))));
 end if;
 if grp='identityQueue' then return a.role='Admin' and a.status='Active'; end if;
 if grp='accounts/'||a.uid::text||'/notifications' and val->>'type'='account' then return true; end if;
 if a.status<>'Active' then return false; end if;
 if grp='profiles' then return a.role in ('Student','Alumni') and
  exists(select from campus_private.accounts where uid::text=rid and status='Active' and role in ('Student','Alumni')) and
  (val-array['category','name','department','bio','skills','company','jobTitle','semester','degree','graduationYear','industry','links','interests','avatarPath'])='{}'; end if;
 if a.role='Admin' then return grp in ('reports','auditLog','communities','announcements'); end if;
 if grp='announcements' then return val->>'status'='Published' and campus_private.in_audience(a.uid,val->'audience'); end if;
 return campus_private.legacy_can_read(grp,rid,val);
end $$;

-- Private optional values are never copied into the directory when hidden.
create table campus_private.profile_preferences (
  uid uuid primary key references campus_private.accounts(uid),
  bio text not null default '', links text not null default '',
  show_bio boolean not null default true, show_links boolean not null default false,
  revision bigint not null default 1
);
create table campus_private.account_requests (
  id bigint generated always as identity primary key,
  uid uuid not null references campus_private.accounts(uid),
  kind text not null check (kind in ('deletion','graduation')),
  requested_at timestamptz not null default now(), personal_email text,
  state text not null default 'Pending' check (state in ('Pending','Approved','Closed')),
  reviewer uuid references campus_private.accounts(uid), reviewed_at timestamptz,
  review_epoch bigint, reviewer_epoch bigint, graduation_year text check(graduation_year ~ '^[0-9]{4}$'), reference text,
  check ((kind='graduation')=(personal_email is not null))
);
create unique index account_request_open on campus_private.account_requests(uid,kind) where state in ('Pending','Approved');
create table campus_private.identity_files (
  path text primary key, uid uuid not null references campus_private.accounts(uid),
  kind text not null check(kind in ('avatar','evidence')),
  revision bigint not null, created_at timestamptz not null default now(),
  replaced_at timestamptz
);
create unique index identity_file_current on campus_private.identity_files(uid,kind) where replaced_at is null;
create table campus_private.review_requests (
  uid uuid not null references campus_private.accounts(uid), version bigint not null,
  instructions text not null, wants_fixture boolean not null default false, primary key(uid,version)
);
alter table campus_private.profile_preferences enable row level security;
alter table campus_private.account_requests enable row level security;
alter table campus_private.identity_files enable row level security;
alter table campus_private.review_requests enable row level security;
revoke all on campus_private.profile_preferences,campus_private.account_requests,campus_private.identity_files,campus_private.review_requests from public,anon,authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('identity-files','identity-files',false,131072,array['image/png','text/plain']);
create function campus_private.read_identity_file(object_name text) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.identity_files f
 join campus_private.accounts owner on owner.uid=f.uid
 join campus_private.accounts viewer on viewer.uid=auth.uid()
 where f.path=object_name and f.replaced_at is null
 and campus_private.session_current(viewer.uid,auth.jwt()->>'session_id')
 and ((f.kind='avatar' and viewer.role in ('Alumni','Student') and viewer.status='Active' and owner.status='Active')
 or (f.kind='evidence' and owner.status in ('Needs Information','Pending Admin Review') and
 (viewer.uid=owner.uid or (viewer.role='Admin' and viewer.status='Active' and owner.reviewer=viewer.uid)))))
$$;
revoke all on function campus_private.read_identity_file(text) from public,anon;
grant execute on function campus_private.read_identity_file(text) to authenticated;
create policy identity_file_read on storage.objects for select to authenticated
 using(bucket_id='identity-files' and campus_private.read_identity_file(name));

-- Scope a verified personal mailbox change to an approved, current graduation case.
-- All other mailbox changes continue through the original suspension trigger.
create function campus_private.finish_graduation() returns trigger language plpgsql security definer set search_path='' as $$
declare a campus_private.accounts; req campus_private.account_requests;
begin
 select * into a from campus_private.accounts where uid=new.id for update;
 if a.role is distinct from 'Student' or a.status<>'Active' or new.email_confirmed_at is null
   or lower(old.email) is distinct from lower(a.email) then return new; end if;
 select * into req from campus_private.account_requests where uid=a.uid and kind='graduation' and state='Approved'
   and personal_email=lower(new.email) and review_epoch=a.epoch for update;
 if not found then return new; end if;
 perform from campus_private.accounts where uid=req.reviewer and role='Admin' and status='Active' and epoch=req.reviewer_epoch for share;
 if not found then return new; end if;
 update campus_private.accounts set role='Alumni',email=new.email,verified_at=new.email_confirmed_at,epoch=epoch+1,
 version=version+1,changed_at=now() where uid=a.uid;
 update campus_private.account_requests set state='Closed' where id=req.id;
 insert into campus_private.identity_events(uid,actor,action,from_status,to_status,reason,version)
 values(a.uid,req.reviewer::text,'verified graduation','Active','Active',req.reference,a.version+1);
 perform campus_private.project_identity(a.uid,jsonb_build_object('semester',null,'graduationYear',req.graduation_year));
 return new;
end $$;
-- PostgreSQL executes equal-kind triggers in name order.
create trigger campus_graduation_verified after update of email on auth.users for each row
 when (old.email is distinct from new.email) execute function campus_private.finish_graduation();
revoke all on function campus_private.finish_graduation() from public,anon,authenticated;

-- Seed a safe minimum member profile on activation, including pre-existing members.
create function campus_private.seed_member_profile() returns trigger language plpgsql set search_path='' as $$
begin
 if new.collection='accounts' and new.data->>'status'='Active' and new.data->>'category' in ('Student','Alumni') then
   insert into public.campus_records as profile(collection,id,data) select 'profiles',new.id,
   coalesce(jsonb_object_agg(key,value),'{}'::jsonb) from jsonb_each(new.data)
   where key in ('category','name','department','degree','semester','graduationYear')
   on conflict(collection,id) do update set data=profile.data||excluded.data where profile.data is distinct from profile.data||excluded.data;
 end if;
 return new;
end $$;
create trigger phase07_seed_profile after insert or update on public.campus_records for each row
 when (new.collection='accounts') execute function campus_private.seed_member_profile();
revoke all on function campus_private.seed_member_profile() from public,anon,authenticated;
insert into public.campus_records(collection,id,data)
 select 'profiles',r.id,(select jsonb_object_agg(key,value) from jsonb_each(r.data)
 where key in ('category','name','department','degree','semester','graduationYear','bio','skills','jobTitle','company'))
 from public.campus_records r join campus_private.accounts a on a.uid::text=r.id
 where r.collection='accounts' and a.status='Active' and a.role in ('Student','Alumni') on conflict do nothing;

-- Mail delivery runs outside the identity transaction. One logical notification
-- per decision survives retries. Only a trusted server worker may consume it.
create table campus_private.review_mail (
  event_id bigint primary key references campus_private.identity_events(id),
  uid uuid not null references campus_private.accounts(uid), recipient text not null,
  created_at timestamptz not null default now(), delivered_at timestamptz
);
alter table campus_private.review_mail enable row level security;
revoke all on campus_private.review_mail from public, anon, authenticated;
create function campus_private.queue_review_mail() returns trigger language plpgsql set search_path='' as $$
begin
 insert into campus_private.review_mail(event_id,uid,recipient)
 select new.id,new.uid,a.email from campus_private.accounts a where a.uid=new.uid;
 return new;
end $$;
create trigger phase07_review_mail after insert on campus_private.identity_events for each row
 when(new.action in ('approve','reject','information')) execute function campus_private.queue_review_mail();
revoke all on function campus_private.queue_review_mail() from public,anon,authenticated;

create function campus_private.protect_case_reference() returns trigger language plpgsql set search_path='' as $$
begin
 if exists(select from campus_private.identity_events e where e.uid::text=new.id and e.version=(new.data->>'statusVersion')::bigint and e.action='release') then
   new.data:=new.data || jsonb_build_object('reviewReason','CMS reservation reviewed by administration.','statusReason','CMS reservation reviewed by administration.');
 end if;
 return new;
end $$;
create trigger phase07_case_privacy before insert or update on public.campus_records for each row
 when (new.collection='accounts') execute function campus_private.protect_case_reference();
revoke all on function campus_private.protect_case_reference() from public,anon,authenticated;
