-- Private events carry no subject, content, counts or names. Only currently
-- eligible members receive content invalidation, on their existing personal
-- channel. Clients fetch the protected rows again. Revocation notifies the
-- affected account separately so it can discard its previous view.
create function campus_private.community_event() returns trigger language plpgsql security definer set search_path='' as $$
declare grp text:=coalesce(new.collection,old.collection); cid text; viewer uuid;
begin
 if grp not like 'communities/%' then return null;end if;
 cid:=split_part(grp,'/',2);
 for viewer in select m.uid from campus_private.community_memberships m
 where m.community_id=cid and m.state='Joined' and campus_private.community_access(m.uid,cid,true)
 loop perform realtime.send('{}'::jsonb,'changed','campus-user-'||viewer::text,true);end loop;
 return null;
end $$;
create trigger private_community_changes after insert or update or delete on public.campus_records
for each row execute function campus_private.community_event();
create function campus_private.community_scope_changed() returns trigger language plpgsql security definer set search_path='' as $$
declare viewer uuid;
begin
 for viewer in select uid from campus_private.community_memberships where community_id=new.id and state='Joined' loop
  perform realtime.send('{}'::jsonb,'changed','campus-user-'||viewer::text,true);end loop;
 return null;
end $$;
create trigger community_scope_changed after update on campus_private.community_scopes for each row execute function campus_private.community_scope_changed();
revoke all on function campus_private.community_event(),campus_private.community_scope_changed() from public,anon,authenticated;
