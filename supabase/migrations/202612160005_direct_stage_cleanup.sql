-- Claim expired intents before deleting Storage objects. A sender that already
-- holds the row lock can finish its message without racing reclamation.
alter table campus_private.direct_files add column reclaiming boolean not null default false;
alter table campus_private.direct_files add check(not reclaiming or message_id is null);
create index direct_expired_stage on campus_private.direct_files(created_at) where message_id is null;
