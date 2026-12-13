-- Read projections over existing authorities. No feed rows or new write paths.
create index community_home_chronology on campus_private.community_posts
  (created_ms desc, community_id desc, id desc) where state='Published';

-- The chronology and current membership tables are private. Only the caller's
-- live session can select eligible keys. No caller supplies an actor ID.
create function public.campus_home_feed(feed_filter text default 'all', page_size integer default 20,
  after_ms bigint default null, after_kind text default null, after_group text default null,
  after_id text default null) returns setof jsonb
language plpgsql stable security definer set search_path='' as $$
begin
  if not campus_private.member_access() then raise insufficient_privilege; end if;
  if feed_filter is null or feed_filter not in ('all','joined','notices') or page_size is null
    or page_size not between 1 and 50 or num_nonnulls(after_ms,after_kind,after_group,after_id) not in (0,4)
    then raise exception 'Invalid feed page' using errcode='22023'; end if;
  return query
  with eligible as (
    select p.created_ms as stamp,'post'::text as kind,p.community_id as grp,p.id
    from campus_private.community_posts p
    join campus_private.community_scopes s on s.id=p.community_id
    where feed_filter<>'notices' and p.state='Published' and p.created_ms is not null
      and (feed_filter<>'joined' or not s.system_default)
      and campus_private.community_access(auth.uid(),s.id,true)
      and (after_ms is null or (p.created_ms,'post'::text,p.community_id,p.id)<(after_ms,after_kind,after_group,after_id))
    union all
    select coalesce(r.data->>'publishedAt',r.data->>'createdAt')::bigint,'notice','',r.id from public.campus_records r
    where feed_filter<>'joined' and r.collection='announcements' and r.data->>'status'='Published'
      and coalesce(r.data->>'publishedAt',r.data->>'createdAt') ~ '^[0-9]{1,16}$' and campus_private.can_read(r.collection,r.id,r.data)
      and not (r.data ?| array['departmentId','departmentIds','department','departments'])
      and (r.data->>'expiresAt' is null or (r.data->>'expiresAt')::bigint>extract(epoch from now())*1000)
      and (r.data->>'scheduledAt' is null or (r.data->>'scheduledAt')::bigint<=extract(epoch from now())*1000)
      and (after_ms is null or (coalesce(r.data->>'publishedAt',r.data->>'createdAt')::bigint,'notice'::text,''::text,r.id)<(after_ms,after_kind,after_group,after_id))
  ), page as materialized (
    select * from eligible order by stamp desc,kind desc,grp desc,id desc limit page_size
  )
  select jsonb_strip_nulls(jsonb_build_object('id',p.id,'kind',p.kind,'group',p.grp,'stamp',p.stamp,
    'communityName',c.data->>'name','title',r.data->>'title','content',case when p.kind='notice' then r.data->>'body' else r.data->>'content' end,
    'authorName',case when p.kind='notice' then r.data->>'issuedBy' else r.data->>'authorName' end,
    'authorId',r.data->>'authorId','categoryName',coalesce(r.data->>'categoryName',r.data->>'type'),
    'categoryId',r.data->>'categoryId','updatedAt',r.data->'updatedAt','createdAt',p.stamp,
    'photoPaths',case when p.kind='post' then (select jsonb_agg(m.object_name order by m.position) from campus_private.community_media m where (m.community_id,m.post_id)=(p.grp,p.id)) end,
    'helpful',case when p.kind='post' then exists(select from campus_private.community_reactions a where
      a.community_id=p.grp and a.post_id=p.id and a.comment_id is null and a.actor=auth.uid()) end))
    || coalesce(case when p.kind='post' then public.campus_discussion_counts(r) end,'{}'::jsonb)
    from page p join public.campus_records r on r.collection=case when p.kind='notice' then 'announcements' else 'communities/'||p.grp||'/posts' end
      and r.id=p.id and r.data->>'status'='Published'
    left join public.campus_records c on c.collection='communities' and c.id=p.grp
    order by p.stamp desc,p.kind desc,p.grp desc,p.id desc;
end $$;
revoke all on function public.campus_home_feed(text,integer,bigint,text,text,text) from public,anon;
grant execute on function public.campus_home_feed(text,integer,bigint,text,text,text) to authenticated;

-- Only academic IDs of already public, active profiles may match. The search
-- itself runs as the member and is restricted by campus_records RLS.
create function campus_private.directory_academics(target text, department uuid, program uuid, semester uuid)
returns boolean language sql stable security definer set search_path='' as $$
  select campus_private.member_access() and exists(select from campus_private.academic_assignments x
    join public.campus_records p on p.collection='profiles' and p.id=x.uid::text
    where p.id=target and campus_private.can_read(p.collection,p.id,p.data)
    and (department is null or x.department_id=department) and (program is null or x.program_id=program)
    and (semester is null or x.semester_id=semester))
$$;
revoke all on function campus_private.directory_academics(text,uuid,uuid,uuid) from public,anon;
grant execute on function campus_private.directory_academics(text,uuid,uuid,uuid) to authenticated;

create function public.campus_search(section text, term text default '', after_id text default null,
  page_size integer default 20, member_role text default '', department uuid default null,
  program uuid default null, semester uuid default null) returns setof jsonb
language plpgsql stable security invoker set search_path='' as $$
declare source text:=case section when 'People' then 'profiles' when 'Communities' then 'communities'
  when 'Joined' then 'communities' when 'Resources' then 'resources' when 'Projects' then 'projects' end;
begin
  if not campus_private.member_access() then raise insufficient_privilege; end if;
  if source is null or term is null or length(term)>100 or page_size is null or page_size not between 1 and 50
    or member_role not in ('','Student','Alumni') then raise exception 'Invalid search' using errcode='22023'; end if;
  return query select jsonb_strip_nulls(jsonb_build_object('id',r.id,
    'name',case when section in ('Resources','Projects') then r.data->>'title' else r.data->>'name' end,
    'category',r.data->>'category','department',r.data->>'department','degree',r.data->>'degree',
    'semester',r.data->'semester','company',r.data->>'company','industry',r.data->>'industry',
    'graduationYear',r.data->'graduationYear','privacy',r.data->>'privacy','skills',r.data->'skills'))
    from public.campus_records r where r.collection=source and (after_id is null or r.id>after_id)
    and (section<>'People' or (r.id<>auth.uid()::text and (member_role='' or r.data->>'category'=member_role)
      and (num_nonnulls(department,program,semester)=0 or campus_private.directory_academics(r.id,department,program,semester))))
    and (section<>'Joined' or exists(select from public.campus_records m where
       m.collection='accounts/'||auth.uid()::text||'/memberships' and m.id=r.id))
    and (section<>'Projects' or r.data->>'status' in ('Open','Closed'))
    and (btrim(term)='' or strpos(lower(case when section='People' then concat_ws(' ',r.data->>'name',r.data->>'degree',
      r.data->>'department',r.data->>'semester',r.data->>'skills',r.data->>'industry',r.data->>'company',r.data->>'graduationYear')
      when section in ('Communities','Joined') then concat_ws(' ',r.data->>'name',r.data->>'category')
      else concat_ws(' ',r.data->>'title',r.data->>'category',r.data->>'subject',r.data->>'department',r.data->>'course') end),lower(btrim(term)))>0)
    order by r.id limit page_size;
end $$;
revoke all on function public.campus_search(text,text,text,integer,text,uuid,uuid,uuid) from public,anon;
grant execute on function public.campus_search(text,text,text,integer,text,uuid,uuid,uuid) to authenticated;
