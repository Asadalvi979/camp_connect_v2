-- Transactional indexes of the single trusted record writer. Original payloads,
-- identities, timestamps, receipts and quarantined rows remain intact.
create table campus_private.community_posts (
 community_id text references campus_private.community_scopes(id), id text,
 author_id uuid not null references campus_private.accounts(uid), state text not null check(state in ('Published','Restricted','Removed')),
 created_ms bigint, revision bigint not null default 1, primary key(community_id,id)
);
create index community_feed_order on campus_private.community_posts(community_id,state,created_ms desc,id);
create table campus_private.community_media (
 community_id text, post_id text, position integer check(position>=0), object_name text not null unique,
 primary key(community_id,post_id,position),foreign key(community_id,post_id) references campus_private.community_posts on delete cascade
);
create table campus_private.community_comments (
 community_id text,post_id text,id text,parent_id text,
 author_id uuid not null references campus_private.accounts(uid), state text not null check(state in ('Published','Removed','Restricted')),
 created_ms bigint, revision bigint not null default 1,primary key(community_id,post_id,id),
 foreign key(community_id,post_id) references campus_private.community_posts on delete cascade,
 foreign key(community_id,post_id,parent_id) references campus_private.community_comments
);
create index community_discussion_order on campus_private.community_comments(community_id,post_id,parent_id,created_ms,id);
create table campus_private.community_reactions (
 community_id text,post_id text,comment_id text,actor uuid not null references campus_private.accounts(uid),
 unique nulls not distinct(community_id,post_id,comment_id,actor),
 foreign key(community_id,post_id) references campus_private.community_posts on delete cascade,
 foreign key(community_id,post_id,comment_id) references campus_private.community_comments on delete cascade
);
alter table campus_private.community_posts enable row level security;
alter table campus_private.community_media enable row level security;
alter table campus_private.community_comments enable row level security;
alter table campus_private.community_reactions enable row level security;
revoke all on campus_private.community_posts,campus_private.community_media,campus_private.community_comments,campus_private.community_reactions from public,anon,authenticated;
create function campus_private.index_discussion(grp text,rid text,v jsonb)
returns void language plpgsql set search_path='' as $$
declare p text[]:=string_to_array(grp,'/'); n integer:=cardinality(p); author uuid; stamp bigint;
begin
 if p[1]<>'communities' or p[3] is distinct from 'posts' or not exists(select from campus_private.community_scopes where id=p[2]) then return;end if;
 if v->>'createdAt' ~ '^[0-9]{1,16}$' then stamp:=(v->>'createdAt')::bigint;end if;
 select uid into author from campus_private.accounts where uid::text=case when p[n]='reactions' then rid else v->>'authorId' end;
 if n=3 then
   if v is null then delete from campus_private.community_posts where community_id=p[2] and id=rid;return;end if;
   if author is null or coalesce(v->>'status','') not in ('Published','Removed','Restricted') then return;end if;
   insert into campus_private.community_posts(community_id,id,author_id,state,created_ms)
    values(p[2],rid,author,v->>'status',stamp) on conflict(community_id,id) do update
    set state=excluded.state,revision=campus_private.community_posts.revision+1;
   delete from campus_private.community_media where community_id=p[2] and post_id=rid;
   if jsonb_typeof(v->'photoPaths')='array' then
    insert into campus_private.community_media(community_id,post_id,position,object_name)
    select p[2],rid,(ord-1)::int,obj from jsonb_array_elements_text(v->'photoPaths') with ordinality a(obj,ord)
    where split_part(obj,'/',1)=p[2] and split_part(obj,'/',2)=rid and split_part(obj,'/',3)=author::text and
     split_part(obj,'/',4)~'^[a-f0-9]{64}\.(jpg|png|webp)$' and cardinality(string_to_array(obj,'/'))=4
    on conflict(object_name) do nothing;
   end if;
 elsif not exists(select from campus_private.community_posts where community_id=p[2] and id=p[4]) then return;
 elsif n=5 and p[5]='comments' then
   if v is null then update campus_private.community_comments set state='Removed' where community_id=p[2] and post_id=p[4] and id=rid;return;end if;
   if author is null or coalesce(v->>'status','') not in ('Published','Removed','Restricted') then return;end if;
   if v->>'parentId' is not null and not exists(select from campus_private.community_comments c where c.community_id=p[2] and c.post_id=p[4] and c.id=v->>'parentId' and c.parent_id is null) then return;end if;
   insert into campus_private.community_comments(community_id,post_id,id,parent_id,author_id,state,created_ms)
    values(p[2],p[4],rid,v->>'parentId',author,v->>'status',stamp) on conflict(community_id,post_id,id) do update
    set state=excluded.state,revision=campus_private.community_comments.revision+1;
 elsif (n=5 or (n=7 and p[5]='comments')) and p[n]='reactions' and author is not null then
   delete from campus_private.community_reactions where community_id=p[2] and post_id=p[4] and actor=author and comment_id is not distinct from p[6];
   if v is not null and (p[6] is null or exists(select from campus_private.community_comments c where (c.community_id,c.post_id,c.id)=(p[2],p[4],p[6]))) then
    insert into campus_private.community_reactions values(p[2],p[4],p[6],author);
   end if;
 end if;
end $$;
create function campus_private.index_discussion_change() returns trigger language plpgsql set search_path='' as $$
begin
 perform campus_private.index_discussion(coalesce(new.collection,old.collection),coalesce(new.id,old.id),new.data);
 return null;
end $$;
create trigger index_discussion after insert or update or delete on public.campus_records for each row execute function campus_private.index_discussion_change();
do $$declare row record;begin
 for row in select * from public.campus_records where collection like 'communities/%/posts%'
 order by cardinality(string_to_array(collection,'/')),case when data->>'parentId' is null then 0 else 1 end loop
 perform campus_private.index_discussion(row.collection,row.id,row.data);end loop;
end $$;
revoke all on function campus_private.index_discussion(text,text,jsonb),campus_private.index_discussion_change() from public,anon,authenticated;

-- Only rows that have a valid relational parent and verified origin can surface.
create function campus_private.discussion_indexed(grp text,rid text) returns boolean language plpgsql
 stable security definer set search_path='' as $$
declare p text[]:=string_to_array(grp,'/'); n integer:=cardinality(p);
begin
 if p[1]<>'communities' or n=1 then return true;end if;
 if p[3] is distinct from 'posts' or not campus_private.member_access() or not campus_private.community_access(auth.uid(),p[2],true) then return false;end if;
 if not exists(select from campus_private.community_posts c where c.community_id=p[2] and c.id=case when n=3 then rid else p[4] end and c.state='Published') then return false;end if;
 if n=3 then return true;end if;
 if p[5]='comments' and not exists(select from campus_private.community_comments c where c.community_id=p[2] and c.post_id=p[4] and c.id=case when n=5 then rid else p[6] end and c.state='Published') then return false;end if;
 if p[n]='reactions' then return exists(select from campus_private.community_reactions r where r.community_id=p[2] and r.post_id=p[4] and r.actor::text=rid and r.comment_id is not distinct from p[6]);end if;
 return n=5 and p[5]='comments';
end $$;
revoke all on function campus_private.discussion_indexed(text,text) from public,anon,authenticated;
grant execute on function campus_private.discussion_indexed(text,text) to authenticated;
create policy community_valid_origin on public.campus_records as restrictive for select to authenticated
using (collection not like 'communities/%' or (campus_private.community_row_allowed(collection,id,data) and campus_private.discussion_indexed(collection,id)));
