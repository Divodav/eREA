create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;
create extension if not exists supabase_vault with schema vault;
select cron.schedule('erea-dispatch-tick','10 seconds','select public.dispatch_tick();');
revoke all on schema cron from anon,authenticated;

create or replace function app_private.dispatch_notification_push()
returns trigger
language plpgsql
security definer
set search_path = public, app_private, vault, pg_catalog, pg_temp
as $$
declare
  push_url text;
  push_secret text;
  net_schema text;
  request_id bigint;
begin
  select decrypted_secret into push_url
  from vault.decrypted_secrets
  where name = 'erea_fcm_push_url'
  limit 1;

  select decrypted_secret into push_secret
  from vault.decrypted_secrets
  where name = 'erea_fcm_push_secret'
  limit 1;

  if push_url is null or push_secret is null then return new; end if;

  select n.nspname into net_schema
  from pg_extension e
  join pg_namespace n on n.oid = e.extnamespace
  where e.extname = 'pg_net';

  if net_schema is null then return new; end if;

  execute format(
    'select %I.http_post($1, $2, ''{}''::jsonb, $3)', net_schema
  ) into request_id using
    push_url,
    jsonb_build_object(
      'type', 'INSERT',
      'table', 'notifications',
      'schema', 'public',
      'record', jsonb_build_object(
        'id', new.id,
        'user_id', new.user_id,
        'title', new.title,
        'body', new.body,
        'target', new.target,
        'target_id', new.target_id,
        'created_at', new.created_at
      )
    ),
    jsonb_build_object(
      'Content-Type', 'application/json',
      'x-erea-push-secret', push_secret
    );

  return new;
end;
$$;

revoke all on function app_private.dispatch_notification_push() from public, anon, authenticated;
drop trigger if exists notifications_push_after_insert on public.notifications;
create trigger notifications_push_after_insert
  after insert on public.notifications
  for each row execute function app_private.dispatch_notification_push();
