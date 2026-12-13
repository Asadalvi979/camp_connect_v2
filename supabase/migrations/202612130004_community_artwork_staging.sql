-- Storage's authenticated role can ask about this one upload without gaining
-- direct execution on the private administrator or session predicates.
create function campus_private.may_stage_community_art(object_name text) returns boolean
language sql stable security definer set search_path='' as $$
  select campus_private.is_admin()
     and object_name ~ '^[a-zA-Z0-9-]{1,100}/[a-f0-9-]{36}/[a-f0-9]{64}\.png$'
     and split_part(object_name,'/',2)=auth.uid()::text
$$;
revoke all on function campus_private.may_stage_community_art(text) from public,anon;
grant execute on function campus_private.may_stage_community_art(text) to authenticated;
alter policy community_art_stage on storage.objects with check (
  bucket_id='community-artwork' and campus_private.may_stage_community_art(name)
);
-- The Storage upload transaction reads the inserted row to acknowledge it.
create policy community_art_upload_ack on storage.objects for select to authenticated using (
  bucket_id='community-artwork' and current_setting('storage.operation',true)='storage.object.upload'
  and campus_private.may_stage_community_art(name)
);
