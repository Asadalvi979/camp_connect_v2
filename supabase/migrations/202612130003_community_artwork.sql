-- F06 artwork is Admin-approved discovery metadata. Post attachments remain
-- in their own membership-gated bucket. Each stored image is immutable.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('community-artwork','community-artwork',false,5242880,array['image/png']);

create function campus_private.community_art_visible(object_name text) returns boolean
language sql stable security definer set search_path='' as $$
  select exists (select from public.campus_records r
    where r.collection='communities' and r.id=split_part(object_name,'/',1)
      and object_name in (r.data->>'imagePath',r.data->>'coverPath')
      and (campus_private.is_admin() or
        (campus_private.member_access() and campus_private.community_access(auth.uid(),r.id,false))))
$$;
revoke all on function campus_private.community_art_visible(text) from public,anon;
grant execute on function campus_private.community_art_visible(text) to authenticated;

create policy community_art_stage on storage.objects for insert to authenticated with check (
  bucket_id='community-artwork' and campus_private.is_admin()
  and name ~ '^[a-zA-Z0-9-]{1,100}/[a-f0-9-]{36}/[a-f0-9]{64}\.png$'
  and split_part(name,'/',2)=auth.uid()::text
);
create policy community_art_delivery on storage.objects for select to authenticated using (
  bucket_id='community-artwork' and campus_private.community_art_visible(name)
  and coalesce(nullif(current_setting('storage.operation',true),''),'database.select')
    in ('database.select','storage.object.get_authenticated','storage.object.info_authenticated')
);

-- Apply the same catalog and audience tests to a group with artwork. All
-- other record types retain their original full allowlist and parent checks.
drop policy campus_read on public.campus_records;
create policy campus_read on public.campus_records for select to authenticated using (
  case when collection='communities' then
    campus_private.community_row_allowed(collection,id,data-array['imagePath','coverPath'])
  when collection like 'communities/%' or collection ~ '^accounts/[^/]+/memberships$' then
    campus_private.community_row_allowed(collection,id,data)
  else campus_private.can_read(collection,id,data) end
);
