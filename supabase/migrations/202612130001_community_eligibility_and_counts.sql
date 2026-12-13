-- A private approval cannot survive loss of department eligibility. Preserve
-- the relationship and its decision history while retiring the current grant.
create function campus_private.end_department_membership() returns trigger
language plpgsql security definer set search_path='' as $$
declare subject uuid; previous_department uuid; next_department uuid;
begin
  if tg_op <> 'INSERT' then
    subject := old.uid;
    previous_department := old.department_id;
  end if;
  if tg_op <> 'DELETE' then
    subject := new.uid;
    next_department := new.department_id;
  end if;
  if tg_op = 'UPDATE' and previous_department is not distinct from next_department
     and (old.verified_by is null) = (new.verified_by is null) then return null; end if;
  update campus_private.community_memberships m
     set state='Removed',revision=m.revision+1,changed_at=now()
    from campus_private.community_scopes s
   where s.id=m.community_id and m.uid=subject
     and s.audience='Department' and s.department_id in (previous_department,next_department)
     and m.state in ('Joined','Invited','Requested');
  return null;
end $$;
create trigger end_previous_department_memberships
after insert or delete or update of department_id,verified_by on campus_private.academic_assignments
for each row execute function campus_private.end_department_membership();

create function campus_private.end_unavailable_department_memberships() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  update campus_private.community_memberships m
     set state='Removed',revision=m.revision+1,changed_at=now()
    from campus_private.community_scopes s
   where s.id=m.community_id and s.department_id=new.id
     and m.state in ('Joined','Invited','Requested');
  return null;
end $$;
create trigger end_retired_department_memberships after update of active,provenance on campus_private.catalog_items
for each row when (new.kind='department' and old.active and
  (not new.active or (new.provenance<>old.provenance and new.provenance in ('synthetic','proposed'))))
execute function campus_private.end_unavailable_department_memberships();
revoke all on function campus_private.end_department_membership(),
 campus_private.end_unavailable_department_memberships() from public,anon,authenticated;

-- PostgREST computed field. Recheck the real parent, caller and comment even
-- when the function is invoked directly with a caller-supplied composite.
create function public.campus_discussion_counts(source public.campus_records)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare parts text[]:=string_to_array(source.collection,'/'); cid text; pid text; tid text;
begin
  if parts[1] is distinct from 'communities' or parts[3] is distinct from 'posts'
     or cardinality(parts) not in (3,5) then return null; end if;
  cid:=parts[2];
  if not campus_private.member_access() or not campus_private.community_access(auth.uid(),cid,true) then return null;end if;
  if cardinality(parts)=5 then
    if parts[5] is distinct from 'comments' then return null;end if;
    pid:=parts[4];tid:=source.id;
    if not exists(select from campus_private.community_comments
      where community_id=cid and post_id=pid and id=tid and state='Published') then return null;end if;
  else pid:=source.id;
  end if;
  if not exists(select from campus_private.community_posts
    where community_id=cid and id=pid and state='Published') then return null;end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'reactionCount',(select count(*) from campus_private.community_reactions
      where community_id=cid and post_id=pid and comment_id is not distinct from tid),
    'commentCount',case when tid is null then (select count(*) from campus_private.community_comments
      where community_id=cid and post_id=pid and state='Published') end));
end $$;
revoke all on function public.campus_discussion_counts(public.campus_records) from public,anon;
grant execute on function public.campus_discussion_counts(public.campus_records) to authenticated;
