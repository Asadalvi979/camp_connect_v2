-- Private case and avatar bytes go through the account service on every read.
-- An authenticated client cannot get a reusable Storage download capability.
create policy identity_files_trusted_delivery on storage.objects as restrictive
 for select to authenticated using (bucket_id <> 'identity-files');
create function campus_private.authorize_file_read(viewer_id uuid, session_id text, object_path text)
returns boolean language sql stable set search_path='' as $$
 select exists(select from campus_private.identity_files f
 join campus_private.accounts owner on owner.uid=f.uid
 join campus_private.accounts viewer on viewer.uid=viewer_id
 where f.path=object_path and f.replaced_at is null
 and campus_private.session_current(viewer.uid,session_id)
 and ((f.kind='avatar' and viewer.role in ('Alumni','Student') and viewer.status='Active' and owner.status='Active')
 or (f.kind='evidence' and owner.status in ('Needs Information','Pending Admin Review') and
 (viewer.uid=owner.uid or (viewer.role='Admin' and viewer.status='Active' and owner.reviewer=viewer.uid)))))
$$;
revoke all on function campus_private.authorize_file_read(uuid,text,text) from public,anon,authenticated;
