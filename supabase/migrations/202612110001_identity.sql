-- Private identity authority. Application clients have no table or command grants here.
create table campus_private.accounts (
  uid uuid primary key references auth.users(id), role text not null check (role in ('Student','Alumni','Admin')),
  status text not null check (status in ('Pending Email Verification','Pending Admin Review','Needs Information','Active','Rejected','Suspended','Deactivated')),
  email text not null, verified_at timestamptz, revoked_at timestamptz, reviewer uuid references campus_private.accounts(uid),
  requested_fields text[] not null default '{}', reason text, legacy_cohort text check (legacy_cohort in ('Junior Student','Senior Student')),
  version bigint not null default 1 check (version>0), epoch bigint not null default 0 check(epoch>=0),
  created_at timestamptz not null default now(), changed_at timestamptz not null default now()
);
create table campus_private.cms_claims (
  id bigint generated always as identity primary key, uid uuid not null references campus_private.accounts(uid),
  cms text not null check (cms=btrim(cms) and cms<>''), reserved_at timestamptz not null default now(),
  released_at timestamptz, released_by uuid references campus_private.accounts(uid), reason text,
  check ((released_at is null and released_by is null and reason is null) or
    (released_at is not null and released_by is not null and length(btrim(reason))>0))
);
create unique index cms_one_owner on campus_private.cms_claims(cms) where released_at is null;
create unique index cms_case_collision on campus_private.cms_claims(lower(cms collate "C")) where released_at is null;
create unique index cms_one_claim on campus_private.cms_claims(uid) where released_at is null;
create table campus_private.consents (
  uid uuid references campus_private.accounts(uid), terms text not null, guidelines text not null,
  accepted_at timestamptz not null default now(), primary key(uid,terms,guidelines)
);
create table campus_private.identity_events (
  id bigint generated always as identity primary key, uid uuid not null references campus_private.accounts(uid),
  actor text not null, action text not null, from_status text, to_status text not null, reason text,
  version bigint not null, happened_at timestamptz not null default now()
);
create index identity_events_subject on campus_private.identity_events(uid,version);
create table campus_private.identity_lineage (
  collection text not null, id text not null, original jsonb not null, disposition text not null,
  primary key(collection,id)
);
create index accounts_review on campus_private.accounts(reviewer,status);
create function campus_private.student_address(address text) returns boolean
language sql immutable set search_path='' as $$
 select lower(address) ~ '^[a-z0-9!#$%&''*+/=?^_`{|}~-]+(\.[a-z0-9!#$%&''*+/=?^_`{|}~-]+)*@student\.riphahsahiwal\.edu\.pk$'
$$;
-- The writer mirrors only identity fields into existing own-account reads and invalidations.
create function campus_private.project_identity(subject uuid, details jsonb default '{}') returns void
language plpgsql set search_path='' as $$
declare a campus_private.accounts; claim text; body jsonb;
begin
 select * into strict a from campus_private.accounts where uid=subject;
 select cms into claim from campus_private.cms_claims where uid=subject and released_at is null;
 body:=details || jsonb_build_object('category',a.role,'status',a.status,'email',a.email,'cmsId',claim,
   'statusVersion',a.version,'reviewReason',a.reason,'statusReason',a.reason,'requestedFields',a.requested_fields,
   'reviewerId',a.reviewer,'identityEpoch',a.epoch);
 insert into public.campus_records as r values('accounts',subject::text,body)
   on conflict(collection,id) do update set data=r.data||excluded.data;
 update public.campus_records set data=jsonb_set(data,'{category}',to_jsonb(a.role))
   where collection='profiles' and id=subject::text;
 insert into public.campus_records as r values('identityQueue',subject::text,
   jsonb_build_object('name',(select data->>'name' from public.campus_records where collection='accounts' and id=subject::text),
   'status',a.status,'statusVersion',a.version,'assigned',a.reviewer is not null))
   on conflict(collection,id) do update set data=excluded.data;
end $$;

-- Case and punctuation remain significant for historic claims. Preserve originals and hold collisions.
create function campus_private.import_identities() returns void language plpgsql set search_path='' as $$
declare r record; u auth.users; role_name text; state text; claim text; outcome text;
begin
 insert into campus_private.identity_lineage select collection,id,data,'unreviewed' from public.campus_records
 where collection in ('accounts','cmsReservations') and not exists(select from campus_private.accounts a where collection='accounts' and a.uid::text=id) on conflict do nothing;
 for r in select * from campus_private.identity_lineage where collection='accounts' and disposition='unreviewed' loop
  select * into u from auth.users where id::text=r.id;
  role_name:=case when r.original->>'category' in ('Junior Student','Senior Student','Student') then 'Student'
                  when r.original->>'category'='Alumni' then 'Alumni' end;
  state:=r.original->>'status'; claim:=btrim(r.original->>'cmsId');
  outcome:=case
   when u.id is null or role_name is null or coalesce(u.raw_app_meta_data->>'admin','false')='true' then 'hold: identity or role'
   when state is null or state not in ('Pending Email Verification','Pending Admin Review','Needs Information','Active','Rejected','Suspended','Deactivated') or
     (role_name='Student' and state in ('Pending Admin Review','Needs Information','Rejected')) then 'hold: status'
   when u.email is null or lower(u.email) is distinct from lower(r.original->>'email')
    or (state <> 'Pending Email Verification' and u.email_confirmed_at is null)
    or ((role_name='Student') is distinct from campus_private.student_address(u.email))
    or (role_name='Alumni' and lower(split_part(u.email,'@',2))='student.riphahsahiwal.edu.pk') then 'hold: address'
   when role_name='Alumni' and state='Active' and not exists(
     select from public.campus_records approval join auth.users reviewer
       on reviewer.id::text=approval.data->>'actor' and reviewer.raw_app_meta_data->'admin'='true'::jsonb
     where approval.collection='auditLog' and approval.data->>'target'=r.id and approval.data->>'action'='approve'
       and jsonb_typeof(approval.data->'timestamp')='number'
       and not exists(select from public.campus_records adverse where adverse.collection='auditLog'
         and adverse.data->>'target'=r.id and adverse.data->>'action' in ('information','reject')
         and (jsonb_typeof(adverse.data->'timestamp') is distinct from 'number'
           or adverse.data->'timestamp'>=approval.data->'timestamp'))
    ) then 'hold: alumni approval history'
   when nullif(claim,'') is null or (select count(*) from campus_private.identity_lineage l where l.collection='accounts' and lower(btrim(l.original->>'cmsId'))=lower(claim))<>1
    or (select count(*) from campus_private.identity_lineage l where l.collection='cmsReservations' and (lower(btrim(l.id))=lower(claim) or l.original->>'uid'=r.id))<>1
    or not exists(select from campus_private.identity_lineage l where l.collection='cmsReservations' and l.id=claim and l.original->>'uid'=r.id) then 'hold: reservation'
   else 'mapped' end;
  update campus_private.identity_lineage set disposition=outcome where collection=r.collection and id=r.id;
  if outcome<>'mapped' then continue; end if;
  insert into campus_private.accounts(uid,role,status,email,verified_at,legacy_cohort,reason)
   values(u.id,role_name,state,u.email,u.email_confirmed_at,
   case when r.original->>'category' in ('Junior Student','Senior Student') then r.original->>'category' end,
   coalesce(r.original->>'reviewReason',r.original->>'statusReason'));
  insert into campus_private.cms_claims(uid,cms) values(u.id,claim);
  update campus_private.identity_lineage set disposition='mapped' where collection='cmsReservations' and id=claim;
  insert into campus_private.identity_events(uid,actor,action,to_status,version) values(u.id,session_user,'legacy import',state,1);
  perform campus_private.project_identity(u.id);
 end loop;
 update campus_private.identity_lineage set disposition='hold: unmatched reservation' where collection='cmsReservations' and disposition='unreviewed';
end $$;
select campus_private.import_identities();

create function campus_private.register_identity(subject uuid, form jsonb) returns jsonb language plpgsql set search_path='' as $$
declare u auth.users; a campus_private.accounts; cat text:=form->>'category'; claim text:=btrim(form->>'cmsId');
 state text; details jsonb;
begin
 select * into strict u from auth.users where id=subject for update;
 if cat is null or cat not in ('Student','Alumni') or (form - array['category','name','cmsId','semester','degree','graduationYear','acceptPolicies']) <> '{}' or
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
 if exists(select from campus_private.identity_lineage where (collection='accounts' and id=subject::text)
   or (disposition like 'hold:%' and lower(btrim(case when collection='accounts' then original->>'cmsId' else id end))=lower(claim)))
   or u.raw_app_meta_data->>'admin'='true' then raise exception 'Identity requires operator review' using errcode='42501'; end if;
 state:=case when u.email_confirmed_at is null then 'Pending Email Verification' when cat='Student' then 'Active' else 'Pending Admin Review' end;
 insert into campus_private.accounts(uid,role,status,email,verified_at) values(subject,cat,state,u.email,u.email_confirmed_at);
 insert into campus_private.cms_claims(uid,cms) values(subject,claim);
 insert into campus_private.consents(uid,terms,guidelines) values(subject,'dev-terms-1','dev-guidelines-1');
 insert into campus_private.identity_events(uid,actor,action,to_status,version) values(subject,subject::text,'register',state,1);
 details:=jsonb_build_object('name',btrim(form->>'name'),'semester',case when cat='Student' then (form->>'semester')::int end,
  'degree',case when cat='Alumni' then form->>'degree' end,'graduationYear',case when cat='Alumni' then form->>'graduationYear' end,
  'createdAt',floor(extract(epoch from now())*1000)::bigint);
 perform campus_private.project_identity(subject,details);
 return jsonb_build_object('status',state);
end $$;

create function campus_private.auth_identity_change() returns trigger language plpgsql security definer set search_path='' as $$
declare a campus_private.accounts; next_state text;
begin
 if tg_op='INSERT' then
   if new.raw_user_meta_data ? 'registration' then perform campus_private.register_identity(new.id,new.raw_user_meta_data->'registration'); end if;
   return new;
 end if;
 select * into a from campus_private.accounts where uid=new.id for update;
 if not found then return new; end if;
 if lower(new.email) is distinct from lower(a.email) or (new.email_confirmed_at is null and a.verified_at is not null) then
   next_state:='Suspended';
 elsif a.status='Pending Email Verification' and new.email_confirmed_at is not null
   and exists(select from campus_private.cms_claims where uid=a.uid and released_at is null)
   and exists(select from campus_private.consents where uid=a.uid)
   then next_state:=case a.role when 'Student' then 'Active' else 'Pending Admin Review' end;
 else return new; end if;
 update campus_private.accounts set status=next_state,verified_at=new.email_confirmed_at,epoch=epoch+1,version=version+1,changed_at=now()
  where uid=a.uid;
 insert into campus_private.identity_events(uid,actor,action,from_status,to_status,version)
 values(a.uid,'supabase-auth','mailbox change',a.status,next_state,a.version+1);
 perform campus_private.project_identity(a.uid);
 return new;
end $$;
create trigger campus_identity_signup after insert on auth.users for each row execute function campus_private.auth_identity_change();
create trigger campus_identity_email after update of email,email_confirmed_at on auth.users for each row
 when (old.email is distinct from new.email or old.email_confirmed_at is distinct from new.email_confirmed_at)
 execute function campus_private.auth_identity_change();

-- Operator-only provisioning also handles suspension/revocation of an Admin. No public RPC.
create function campus_private.operator_admin(subject uuid, next_state text, expected bigint, explanation text)
returns void language plpgsql set search_path='' as $$
declare a campus_private.accounts; u auth.users;
begin
 if coalesce(length(btrim(explanation)),0) not between 1 and 500 or next_state not in ('Active','Suspended','Deactivated')
   then raise exception 'Operator reason and valid state required' using errcode='22023'; end if;
 select * into strict u from auth.users where id=subject for update;
 select * into a from campus_private.accounts where uid=subject for update;
 if u.email_confirmed_at is null or (a.uid is null and (expected is distinct from 0 or next_state<>'Active' or
   exists(select from public.campus_records where collection='accounts' and id=subject::text))) or
  (a.uid is not null and (a.role<>'Admin' or a.version is distinct from expected or a.status=next_state or lower(a.email)<>lower(u.email)))
 then raise exception 'Admin identity precondition failed' using errcode='55000'; end if;
 insert into campus_private.accounts as account(uid,role,status,email,verified_at) values(subject,'Admin',next_state,u.email,u.email_confirmed_at)
 on conflict(uid) do update set status=next_state,epoch=account.epoch+1,version=account.version+1,changed_at=now();
 insert into campus_private.identity_events(uid,actor,action,from_status,to_status,reason,version)
 values(subject,session_user,'operator admin',a.status,next_state,explanation,expected+1);
 perform campus_private.project_identity(subject,jsonb_build_object('name','Campus Admin'));
end $$;

create function campus_private.change_identity(actor_id uuid, subject uuid, op text, expected bigint, args jsonb)
returns jsonb language plpgsql set search_path='' as $$
declare actor campus_private.accounts; a campus_private.accounts; wanted text; note text:=btrim(args->>'reason');
 fields text[]; details jsonb:='{}'; previous text; reviewer_id uuid; response jsonb;
begin
 -- Lock both identities in UUID order, including the live reviewer entitlement.
 perform 1 from campus_private.accounts where uid in (actor_id,subject) order by uid for update;
 select * into actor from campus_private.accounts where uid=actor_id;
 select * into a from campus_private.accounts where uid=subject;
 if actor.uid is null or a.uid is null or
  (op='resubmit' and (actor_id<>subject or actor.role<>'Alumni')) or
  (op<>'resubmit' and (actor.role<>'Admin' or actor.status<>'Active' or actor_id=subject or a.role='Admin'))
  then raise exception 'Access denied' using errcode='42501'; end if;
 if expected is distinct from a.version then raise exception 'Identity revision changed' using errcode='40003'; end if;
 wanted:=a.status; reviewer_id:=a.reviewer; fields:=a.requested_fields;
 case op
 when 'assign' then
  if a.role<>'Alumni' or a.status not in ('Pending Admin Review','Needs Information','Rejected') or
    (a.reviewer is not null and exists(select from campus_private.accounts where uid=a.reviewer and role='Admin' and status='Active'))
   then raise exception 'Review unavailable' using errcode='55000'; end if;
  reviewer_id:=actor_id; note:='Review assigned';
 when 'approve','reject','information' then
  if a.reviewer is distinct from actor_id then raise exception 'Assigned reviewer required' using errcode='42501'; end if;
  if a.role<>'Alumni' or (a.status<>'Pending Admin Review' and not (op='information' and a.status='Needs Information' and cardinality(a.requested_fields)=0)) or a.verified_at is null or
    not exists(select from campus_private.cms_claims where uid=subject and released_at is null)
   then raise exception 'Review unavailable' using errcode='55000'; end if;
  wanted:=case op when 'approve' then 'Active' when 'reject' then 'Rejected' else 'Needs Information' end;
  fields:='{}';
  if op='information' then
   select array_agg(distinct v) into fields from jsonb_array_elements_text(args->'fields') as f(v);
   if fields is null or not(fields <@ array['degree','graduationYear']) then raise exception 'Choose requested fields' using errcode='22023'; end if;
  end if;
 when 'resubmit' then
  if a.status<>'Needs Information' then raise exception 'Corrections unavailable' using errcode='55000'; end if;
  details:=args-'reason';
  if details='{}' or (details-a.requested_fields)<>'{}' or exists(select from unnest(a.requested_fields) f where not(details ? f))
    or (details ? 'degree' and coalesce(length(btrim(details->>'degree')),0) not between 1 and 100)
    or (details ? 'graduationYear' and coalesce(details->>'graduationYear','') !~ '^[0-9]{4}$') then
    raise exception 'Invalid correction' using errcode='22023'; end if;
  wanted:='Pending Admin Review'; fields:='{}'; note:='Applicant resubmitted requested fields';
 when 'release' then
  if a.status not in ('Pending Email Verification','Rejected','Suspended') then raise exception 'Claim release unavailable' using errcode='55000'; end if;
  if a.status='Suspended' then
    if coalesce(length(btrim(args->>'fraudReference')),0) not between 1 and 160 then
      raise exception 'A reviewed fraud case reference is required' using errcode='22023'; end if;
    note:=note||' [case '||btrim(args->>'fraudReference')||']';
  end if;
  update campus_private.cms_claims set released_by=actor_id,released_at=now(),reason=note where uid=subject and released_at is null;
  if not found then raise exception 'No held claim' using errcode='55000'; end if;
 when 'status' then
  wanted:=args->>'status';
  if wanted is null or wanted=a.status or wanted not in ('Active','Suspended','Deactivated','Pending Admin Review') then raise exception 'Invalid transition' using errcode='55000'; end if;
  if wanted='Pending Admin Review' then
   if a.status<>'Rejected' or a.reviewer is distinct from actor_id or not exists(select from campus_private.cms_claims where uid=subject and released_at is null)
   then raise exception 'Reopening unavailable' using errcode='55000'; end if;
  elsif wanted='Active' then
   select from_status into previous from campus_private.identity_events where uid=subject and to_status in ('Suspended','Deactivated') and from_status='Active'
    and action='status' order by id desc limit 1;
   if a.status not in ('Suspended','Deactivated') or previous is null or not exists(select from campus_private.cms_claims where uid=subject and released_at is null)
     or not exists(select from auth.users where id=subject and lower(email)=lower(a.email) and email_confirmed_at is not null)
     then raise exception 'Reactivation unavailable' using errcode='55000'; end if;
  elsif a.status<>'Active' then raise exception 'Only active accounts can enter this state' using errcode='55000'; end if;
 else raise exception 'Unknown transition' using errcode='22023';
 end case;
 if coalesce(length(note),0) not between 1 and 500 then raise exception 'Provide a review reason or verification reference' using errcode='22023'; end if;
 update campus_private.accounts set status=wanted,version=version+1,epoch=epoch+1,changed_at=now(),reviewer=reviewer_id,
  requested_fields=fields,reason=case when op='approve' then 'Graduation review approved' else note end where uid=subject;
 insert into campus_private.identity_events(uid,actor,action,from_status,to_status,reason,version)
 values(subject,actor_id::text,op,a.status,wanted,note,a.version+1);
 perform campus_private.project_identity(subject,details);
 if actor_id<>subject then
  insert into public.campus_records values('accounts/'||subject::text||'/notifications','identity-'||(a.version+1)::text,
    jsonb_build_object('type','account','title','Account update','body','Open account status for details.',
      'targetId',subject,'actorId',actor_id,'read',false,'createdAt',floor(extract(epoch from now())*1000)::bigint));
 end if;
 response:=jsonb_build_object('status',wanted,'version',a.version+1,'saved',true,'submitted',op='resubmit');
 return response;
end $$;

-- The Auth session is stable across JWT refresh. A suspended session cannot regain
-- access on a later reactivation. A new sign-in starts a new Auth session.
create function campus_private.fence_sessions() returns trigger language plpgsql set search_path='' as $$
begin
 if old.status='Active' and (new.status<>'Active' or new.role<>old.role) then new.revoked_at:=clock_timestamp(); end if;
 return new;
end $$;
create trigger identity_session_fence before update of status,role on campus_private.accounts for each row execute function campus_private.fence_sessions();
create function campus_private.session_current(subject uuid, session_id text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.accounts a where a.uid=subject and (a.revoked_at is null or
   exists(select from auth.sessions s where s.user_id=subject and s.id::text=session_id and s.created_at>a.revoked_at)))
$$;
create function public.campus_session_access() returns text language sql stable security definer set search_path='' as $$
 select case when auth.uid() is null then 'denied'
  when exists(select from campus_private.accounts a where a.uid=auth.uid() and a.status='Active') and
    not campus_private.session_current(auth.uid(),auth.jwt()->>'session_id') then 'reauthenticate'
  when exists(select from campus_private.accounts a where a.uid=auth.uid()) then 'available'
  when exists(select from campus_private.identity_lineage where collection='accounts' and id=auth.uid()::text) then 'held'
  else 'registration' end
$$;
revoke all on function public.campus_session_access() from public,anon;
grant execute on function public.campus_session_access() to authenticated;

-- Historical labels are restricted lineage used solely for previously scoped announcements.
create function campus_private.in_audience(subject uuid, audience jsonb) returns boolean language sql stable set search_path='' as $$
 select exists(select from campus_private.accounts where uid=subject and status='Active' and role in ('Student','Alumni')
  and (audience ? role or (role='Student' and audience ? legacy_cohort)))
$$;
alter function campus_private.can_read(text,text,jsonb) rename to legacy_can_read;
revoke all on function campus_private.legacy_can_read(text,text,jsonb) from authenticated;
create function campus_private.can_read(grp text,rid text,val jsonb) returns boolean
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
  (val-array['category','name','department','bio','skills','company','jobTitle','semester','degree','graduationYear'])='{}'; end if;
 if a.role='Admin' then return grp in ('reports','auditLog','communities','announcements'); end if;
 if grp='announcements' then return val->>'status'='Published' and campus_private.in_audience(a.uid,val->'audience'); end if;
 return campus_private.legacy_can_read(grp,rid,val);
end $$;
drop policy campus_read on public.campus_records;
create policy campus_read on public.campus_records for select to authenticated using(campus_private.can_read(collection,id,data));
create or replace function campus_private.is_admin() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.accounts where uid=auth.uid() and role='Admin' and status='Active' and campus_private.session_current(uid,auth.jwt()->>'session_id')) $$;
create or replace function campus_private.may_subscribe(topic text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.accounts where uid=auth.uid() and
  (topic='campus-user-'||uid::text or (status='Active' and campus_private.session_current(uid,auth.jwt()->>'session_id') and topic=case role when 'Admin' then 'campus-admin' else 'campus-members' end))) $$;

create function campus_private.member_access() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from campus_private.accounts where uid=auth.uid() and role in ('Student','Alumni') and status='Active' and campus_private.session_current(uid,auth.jwt()->>'session_id')) $$;
-- Apply to every community object operation, including deletion of an abandoned draft.
create policy campus_photo_identity on storage.objects as restrictive for all to authenticated
 using(bucket_id<>'community-post-photos' or campus_private.member_access())
 with check(bucket_id<>'community-post-photos' or campus_private.member_access());

create view campus_private.authorized_records as
 select r.* from public.campus_records r where r.collection not in ('accounts','profiles') or exists
 (select from campus_private.accounts a where a.uid::text=r.id and (r.collection='accounts' or a.status='Active'));

-- Deny old writers changing the compatibility copy independently of the authority.
create function campus_private.guard_identity_copy() returns trigger language plpgsql set search_path='' as $$
declare a campus_private.accounts; canonical jsonb; claim text;
begin
 if tg_op='UPDATE' and (old.collection,old.id) is distinct from (new.collection,new.id) then raise exception 'Immutable record key'; end if;
 if coalesce(new.collection,old.collection)='cmsReservations' then raise exception 'Use the claim ledger' using errcode='42501'; end if;
 if coalesce(new.collection,old.collection)<>'accounts' then return coalesce(new,old); end if;
 if tg_op='DELETE' then raise exception 'Identity history is retained' using errcode='42501'; end if;
 select * into a from campus_private.accounts where uid::text=new.id;
 select cms into claim from campus_private.cms_claims where uid=a.uid and released_at is null;
 canonical:=jsonb_build_object('status',a.status,'category',a.role,'cmsId',claim,'email',a.email,'statusVersion',a.version,
  'identityEpoch',a.epoch,'reviewerId',a.reviewer,'requestedFields',a.requested_fields,'statusReason',a.reason,'reviewReason',a.reason);
 if a.uid is null or not(new.data @> canonical) then raise exception 'Protected identity fields' using errcode='42501'; end if;
 return new;
end $$;
create trigger protect_identity_copy before insert or update or delete on public.campus_records for each row execute function campus_private.guard_identity_copy();

alter table campus_private.accounts enable row level security;
alter table campus_private.cms_claims enable row level security;
alter table campus_private.identity_lineage enable row level security;
alter table campus_private.consents enable row level security;
alter table campus_private.identity_events enable row level security;
revoke all on all tables in schema campus_private from public,anon,authenticated;
revoke all on all functions in schema campus_private from public,anon,authenticated;
grant execute on function campus_private.can_read(text,text,jsonb),campus_private.may_subscribe(text),
 campus_private.member_access(),campus_private.post_photo_access(text,text) to authenticated;
create or replace function campus_private.deliver_announcement() returns trigger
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
      and campus_private.in_audience((select uid from campus_private.accounts where uid::text=a.id),new.data->'audience') and a.id is distinct from new.data->>'updatedBy'
    on conflict do nothing;
  end if;
  return null;
end $$;
revoke all on function campus_private.deliver_announcement() from public, anon, authenticated;

create or replace function campus_private.broadcast_change() returns trigger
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
    perform realtime.send('{}'::jsonb,'changed',target,true);
  end loop;
  return null;
end $$;
revoke all on function campus_private.broadcast_change() from public, anon, authenticated;
