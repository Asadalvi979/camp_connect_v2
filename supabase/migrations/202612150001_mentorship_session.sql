-- A signed-out client can still have a time-valid JWT. The participant policy
-- establishes who may read the relationship; this policy checks the session.
create function campus_private.mentorship_session_live() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from auth.sessions s
    where s.user_id = auth.uid() and s.id::text = (auth.jwt()->>'session_id')
  )
$$;
revoke all on function campus_private.mentorship_session_live() from public, anon;
grant execute on function campus_private.mentorship_session_live() to authenticated;

create policy mentorship_live_session on public.campus_records
as restrictive for select to authenticated using (
  split_part(collection, '/', 1) <> 'mentorshipRequests'
  or (select campus_private.mentorship_session_live())
);
