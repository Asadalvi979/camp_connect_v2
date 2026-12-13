-- Apply the same staging and audit rules to approved CMS program codes and admission cohorts.
create or replace function public.campus_catalog_import(records jsonb, validate_only boolean, reason text) returns integer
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
   if jsonb_typeof(row)<>'object' or (row-array['id','kind','name','code','description','domain','ordinal','parentId','courseId','order','cmsCode','admissionYear'])<>'{}' then raise exception 'Invalid import columns' using errcode='22023';end if;
   foreach reference in array array[(row->>'parentId')::uuid,(row->>'courseId')::uuid] loop
    if reference is not null and not reference=any(staged) and not exists(select from campus_private.catalog_availability where id=reference and available)
      then raise exception 'Reference an available record or an earlier staged row' using errcode='22023';end if;
   end loop;
   insert into campus_private.catalog_items(id,kind,parent_id,course_id,domain,name,code,description,ordinal,sort_order,cms_code,admission_year)
   values((row->>'id')::uuid,row->>'kind',(row->>'parentId')::uuid,(row->>'courseId')::uuid,coalesce(row->>'domain',''),
    case when row->>'kind'='offering' then (select name from campus_private.catalog_items where id=(row->>'courseId')::uuid) else btrim(row->>'name') end,
    nullif(btrim(row->>'code'),''),coalesce(btrim(row->>'description'),''),(row->>'ordinal')::int,coalesce((row->>'order')::int,0),nullif(row->>'cmsCode',''),(row->>'admissionYear')::int) returning * into rec;
   insert into campus_private.catalog_events(actor,target,operation,reason,result) values(auth.uid(),rec.id,'stage import',btrim(reason),to_jsonb(rec));
   staged:=array_append(staged,rec.id);n:=n+1;
  end loop;
  if validate_only then raise exception 'Validation complete' using errcode='P8001';end if;
 exception when sqlstate 'P8001' then null;
 end;
 return n;
end $$;
