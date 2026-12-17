-- Historical IDs can be SHA-256 strings. New records use server-issued UUIDs.
create table campus_private.mentorship_lineage (
 id text primary key, original jsonb not null, disposition text not null
);
create table campus_private.mentorships (
 id text primary key default gen_random_uuid()::text,
 student uuid not null references campus_private.accounts, mentor uuid not null references campus_private.accounts,
 category_id uuid references campus_private.catalog_items, subject text, purpose text, guidance text,
 state text not null check (state in ('Pending','Accepted','Rejected','Cancelled','Completed','Ended')),
 created_ms bigint not null, changed_ms bigint not null, accepted_ms bigint,
 revision integer not null default 1 check(revision>0),
 legacy_id text unique references campus_private.mentorship_lineage,
 check(student<>mentor), check(changed_ms>=created_ms),
 check(legacy_id is not null or (category_id is not null and
   coalesce(length(trim(subject)),0) between 1 and 200 and coalesce(length(trim(purpose)),0) between 1 and 2000
   and coalesce(length(trim(guidance)),0) between 1 and 2000)),
 check(legacy_id is not null or (accepted_ms is not null)=(state in ('Accepted','Completed','Ended')))
);
create unique index mentorship_open_pair on campus_private.mentorships(student,mentor) where state in ('Pending','Accepted');
create index mentorship_student_workspace on campus_private.mentorships(student,state,changed_ms desc,id);
create index mentorship_mentor_workspace on campus_private.mentorships(mentor,state,changed_ms desc,id);
create table campus_private.mentorship_history (
 mentorship_id text references campus_private.mentorships, revision integer not null,
 actor uuid references campus_private.accounts, state text not null, at_ms bigint not null,
 reason text, primary key(mentorship_id,revision)
);
create table campus_private.mentor_topics (
 mentor uuid references campus_private.accounts, category_id uuid references campus_private.catalog_items,
 primary key(mentor,category_id)
);
alter table campus_private.mentorships enable row level security;
alter table campus_private.mentorship_lineage enable row level security;
alter table campus_private.mentorship_history enable row level security;
alter table campus_private.mentor_topics enable row level security;
revoke all on campus_private.mentorships,campus_private.mentorship_lineage,campus_private.mentorship_history,campus_private.mentor_topics from public,anon,authenticated;

-- Keep original evidence, including invalid rows. Never infer acceptance from
-- a participant pair alone, or invent a missing historical acceptance time.
with candidates as (
 select r.*,s.uid as student,m.uid as mentor,
 count(*) filter(where r.data->>'status' in ('Pending','Accepted')) over
 (partition by r.data->>'requesterId',r.data->>'mentorId') as open_count
 from public.campus_records r
 left join campus_private.accounts s on s.uid::text=r.data->>'requesterId' and s.role='Student'
 left join campus_private.accounts m on m.uid::text=r.data->>'mentorId' and m.role='Alumni'
 where r.collection='mentorshipRequests'
)
insert into campus_private.mentorship_lineage
select id,data,case
 when student is null or mentor is null or student=mentor then 'hold: participants'
 when coalesce(data->>'status','') not in ('Pending','Accepted','Rejected','Cancelled','Completed','Ended') then 'hold: state'
 when coalesce(data->>'createdAt','') !~ '^[0-9]{1,15}$' or coalesce(data->>'updatedAt','') !~ '^[0-9]{1,15}$' then 'hold: time'
 when (data->>'updatedAt')::bigint<(data->>'createdAt')::bigint then 'hold: chronology'
 when data->>'status' in ('Pending','Accepted') and open_count>1 then 'hold: duplicate open pair'
 when data->>'status' in ('Accepted','Completed','Ended') and data->'conversationAuthorized' is distinct from 'true'::jsonb then 'hold: missing acceptance evidence'
 else 'reconciled' end from candidates;
insert into campus_private.mentorships(id,student,mentor,purpose,state,created_ms,changed_ms,accepted_ms,legacy_id)
select id,(original->>'requesterId')::uuid,(original->>'mentorId')::uuid,coalesce(original->>'goal',original->>'message'),
 original->>'status',(original->>'createdAt')::bigint,(original->>'updatedAt')::bigint,
 case when original->>'status'='Accepted' then (original->>'updatedAt')::bigint end,id
from campus_private.mentorship_lineage where disposition='reconciled';
insert into campus_private.mentorship_history(mentorship_id,revision,actor,state,at_ms)
select id,revision,case when state='Pending' then student end,state,changed_ms from campus_private.mentorships;
-- Suppress unsafe legacy read projections; the original is retained in lineage.
delete from public.campus_records r using campus_private.mentorship_lineage l
where r.collection='mentorshipRequests' and r.id=l.id and l.disposition<>'reconciled';
update public.campus_records r set data=r.data||jsonb_build_object('revision',1,'historical',true,
 'history',jsonb_build_array(jsonb_build_object('state',m.state,'at',m.changed_ms)))
from campus_private.mentorships m where r.collection='mentorshipRequests' and r.id=m.id;
