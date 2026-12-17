-- Public listings have to resolve to the canonical project, including when
-- an older tool has written a document with the same collection name.
create function campus_private.project_listing_visible(project_id text) returns boolean
language sql stable security definer set search_path='' as $$
 select campus_private.member_access() and campus_private.mentorship_session_live()
  and exists(select from campus_private.projects p where p.id=project_id and p.visible)
$$;
revoke all on function campus_private.project_listing_visible(text) from public,anon;
grant execute on function campus_private.project_listing_visible(text) to authenticated;
create policy canonical_project_listing on public.campus_records as restrictive for select to authenticated
 using(collection<>'projects' or campus_private.project_listing_visible(id));
-- Preserve the untouched original links in private lineage. Do not republish
-- credentials, signed object links or old private locators as supporting URLs.
update campus_private.projects p set links=coalesce((
 select jsonb_object_agg(k,v) from jsonb_each_text(p.links) as e(k,v)
 where k in ('githubUrl','figmaUrl','demoUrl') and v ~ '^https://[^/@?#[:space:]]+([/?#]|$)'
 and v !~* '/storage/v1/object/(sign|authenticated)/|[?&](token|signature|x-amz-signature|x-goog-signature)='
),'{}'::jsonb) where p.historical;
update public.campus_records r set data=l.data from campus_private.project_listings l
 join campus_private.projects p on p.id=l.id and p.historical where r.collection='projects' and r.id=l.id;
