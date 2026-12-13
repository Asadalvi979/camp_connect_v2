-- F07 uses the existing managed community category domain. Older posts and
-- receipts stay valid with no category. The trusted writer snapshots the label.
alter table campus_private.community_posts add column category_id uuid
  references campus_private.catalog_items(id);
create function campus_private.index_post_category() returns trigger
language plpgsql set search_path='' as $$
begin
  select c.id into new.category_id
    from campus_private.catalog_items c
   where c.kind='category' and c.domain='community' and c.id::text =
     (campus_private.record_data('communities/'||new.community_id||'/posts',new.id)->>'categoryId');
  return new;
end $$;
create trigger index_post_category before insert or update of revision on campus_private.community_posts
for each row execute function campus_private.index_post_category();
revoke all on function campus_private.index_post_category() from public,anon,authenticated;
update campus_private.community_posts p set category_id=c.id
from public.campus_records r join campus_private.catalog_items c
  on c.kind='category' and c.domain='community' and c.id::text=r.data->>'categoryId'
where r.id=p.id and r.collection='communities/'||p.community_id||'/posts';
