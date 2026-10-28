create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('erea-dispatch-tick','10 seconds','select public.dispatch_tick();');
revoke all on schema cron from anon,authenticated;
