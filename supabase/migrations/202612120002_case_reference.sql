-- The canonical owner-facing reason must agree with the guarded account copy.
-- Keep the operator reference exclusively in the event and claim ledgers.
create or replace function campus_private.change_identity(actor_id uuid, subject uuid, op text, expected bigint, args jsonb)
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
  requested_fields=fields,reason=case when op='approve' then 'Graduation review approved' when op='release' then 'CMS reservation reviewed by administration.' else note end where uid=subject;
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
do $$
declare subject uuid;
begin
 for subject in select a.uid from campus_private.accounts a join campus_private.identity_events e on e.uid=a.uid and e.version=a.version
  where e.action='release' and a.reason is distinct from 'CMS reservation reviewed by administration.' loop
  update campus_private.accounts set reason='CMS reservation reviewed by administration.' where uid=subject;
  perform campus_private.project_identity(subject);
 end loop;
end $$;
