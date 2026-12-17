-- Retain campus search behavior for every other domain and search only the
-- whitelisted public project projection. Project applications never join it.
alter function public.campus_search(text,text,text,integer,text,uuid,uuid,uuid) rename to campus_search_before_projects;
create function public.campus_search(section text, term text default '', after_id text default null,
  page_size integer default 20, member_role text default '', department uuid default null,
  program uuid default null, semester uuid default null) returns setof jsonb
language plpgsql stable security invoker set search_path='' as $$
begin
 if section is distinct from 'Projects' then
  return query select * from public.campus_search_before_projects(section,term,after_id,page_size,member_role,department,program,semester);
  return;
 end if;
 if not campus_private.member_access() or not campus_private.mentorship_session_live() then raise insufficient_privilege; end if;
 if term is null or length(term)>100 or page_size is null or page_size not between 1 and 50 then raise exception 'Invalid search' using errcode='22023'; end if;
 return query select jsonb_strip_nulls(jsonb_build_object('id',r.id,'name',r.data->>'title','category',r.data->>'category','skills',r.data->>'skills'))
 from public.campus_records r where r.collection='projects' and r.data->>'visibility'='Published' and (after_id is null or r.id>after_id)
 and strpos(lower(concat_ws(' ',r.data->>'title',r.data->>'description',r.data->>'category',r.data->>'skills',r.data->>'roles')),lower(trim(term)))>0
 order by r.id limit page_size;
end $$;
revoke all on function public.campus_search(text,text,text,integer,text,uuid,uuid,uuid) from public,anon;
grant execute on function public.campus_search(text,text,text,integer,text,uuid,uuid,uuid) to authenticated;
