-- Synchronize published academic display fields when an authorized operation
-- corrects an account or clears the current semester on graduation.
create function campus_private.project_academic_display() returns trigger
language plpgsql set search_path='' as $$
begin
 update public.campus_records set data=data||jsonb_build_object(
   'department',new.data->'department','degree',new.data->'degree','semester',new.data->'semester')
 where collection='profiles' and id=new.id;
 return new;
end $$;
create trigger sync_academic_display after update of data on public.campus_records
for each row when (new.collection='accounts' and (new.data->'department',new.data->'degree',new.data->'semester')
 is distinct from (old.data->'department',old.data->'degree',old.data->'semester'))
execute function campus_private.project_academic_display();
revoke all on function campus_private.project_academic_display() from public,anon,authenticated;

-- Domain writers can validate a typed reference when they adopt relational categories.
create function campus_private.category_available(item uuid, category_type text) returns boolean
language sql stable set search_path='' as $$
 select exists(select from campus_private.catalog_availability
 where id=item and kind='category' and domain=category_type and available)
$$;
revoke all on function campus_private.category_available(uuid,text) from public,anon,authenticated;
