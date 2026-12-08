insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('community-post-photos', 'community-post-photos', false, 5242880,
        array['image/jpeg','image/png','image/webp']);

-- Object names bind an attachment to its group, post, author and content hash.
create function campus_private.post_photo_access(object_name text, operation text)
returns boolean language plpgsql stable security definer set search_path = ''
as $$
declare
  parts text[] := string_to_array(object_name, '/');
  uid text := auth.uid()::text;
  post jsonb;
begin
  if uid is null or cardinality(parts) <> 4 or parts[1] !~ '^[A-Za-z0-9-]{1,100}$'
     or parts[2] !~ '^[0-9a-f]{64}$' or parts[4] !~ '^[0-9a-f]{64}\.(jpg|png|webp)$'
     then return false; end if;
  post := campus_private.record_data('communities/' || parts[1] || '/posts', parts[2]);
  if operation = 'discard' then
    return parts[3] = uid and (post is null or post->>'status' = 'Removed'
      or not coalesce((post->'photoPaths') ? object_name, false));
  end if;
  if campus_private.record_data('accounts',uid)->>'status' is distinct from 'Active'
     or campus_private.record_data('communities',parts[1])->>'status' is distinct from 'Active'
     then return false; end if;
  if operation = 'draft' then
    return parts[3] = uid and (post is null or (post->>'status' = 'Published'
      and not coalesce((post->'photoPaths') ? object_name, false)));
  end if;
  if operation = 'upload' then
    return parts[3] = uid and post is null and
      campus_private.record_data('accounts/' || uid || '/memberships',parts[1]) is not null;
  end if;
  return operation = 'read' and post->>'status' = 'Published'
    and (post->'photoPaths') ? object_name;
end $$;

revoke all on function campus_private.post_photo_access(text,text) from public, anon;
grant execute on function campus_private.post_photo_access(text,text) to authenticated;

create policy campus_photo_insert on storage.objects for insert to authenticated
with check (bucket_id = 'community-post-photos' and campus_private.post_photo_access(name,'upload'));
create policy campus_photo_read on storage.objects for select to authenticated
using (bucket_id = 'community-post-photos' and
  (campus_private.post_photo_access(name,'read') or
   (owner_id = (select auth.uid()::text) and campus_private.post_photo_access(name,'draft'))));
create policy campus_photo_delete on storage.objects for delete to authenticated
using (bucket_id = 'community-post-photos' and owner_id = (select auth.uid()::text)
  and campus_private.post_photo_access(name,'discard'));
