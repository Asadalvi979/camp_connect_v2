-- The assignment and correction request share the chain validator. Scope access
-- to assignment-only review metadata to assignment updates.
create or replace function campus_private.validate_academic_chain() returns trigger
language plpgsql set search_path='' as $$
begin
 if tg_op='UPDATE' and tg_table_name='academic_assignments' then
  if new.department_id=old.department_id and new.program_id=old.program_id and
   new.semester_id is null and new.verified_by is null and exists(
    select from campus_private.accounts where uid=new.uid and role='Alumni'
   ) then return new;end if;
 end if;
 perform campus_private.academic_labels(new.department_id,new.program_id,new.semester_id,
   (select role='Student' from campus_private.accounts where uid=new.uid));
 return new;
end $$;

-- Qualify the review reason parameter where the table has a reason column.
create or replace function public.campus_academic_decide(request_id uuid, approve boolean, reason text) returns void
language plpgsql security definer set search_path='' as $$
declare r campus_private.academic_requests; a campus_private.accounts; labels jsonb;
begin
 if not campus_private.is_admin() then raise exception 'Administrator required' using errcode='42501';end if;
 select * into strict r from campus_private.academic_requests where id=request_id for update;
 perform 1 from campus_private.accounts where uid in (auth.uid(),r.uid) order by uid for update;
 if not campus_private.is_admin() or auth.uid()=r.uid then raise exception 'Administrator required' using errcode='42501';end if;
 select * into strict a from campus_private.accounts where uid=r.uid;
 if r.decision is not null or approve is null then raise exception 'Request was already reviewed' using errcode='40003';end if;
 if coalesce(length(btrim(campus_academic_decide.reason)),0) not between 1 and 500 then raise exception 'A review reason is required' using errcode='22023';end if;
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
   values(a.uid,auth.uid()::text,'academic assignment',a.status,a.status,btrim(campus_academic_decide.reason),a.version+1);
  perform campus_private.project_identity(a.uid,labels);
 end if;
 update campus_private.academic_requests set decision=case when approve then 'approved' else 'declined' end,decided_by=auth.uid(),decided_at=now(),decision_reason=btrim(campus_academic_decide.reason) where id=r.id;
end $$;
