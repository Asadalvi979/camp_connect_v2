create extension if not exists pg_cron;
select cron.schedule('campconnect-announcements','* * * * *','select campus_private.tick_announcements()');
