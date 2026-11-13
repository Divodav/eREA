create extension if not exists pg_net with schema extensions;
create extension if not exists supabase_vault with schema vault;

create index if not exists device_tokens_user_idx
  on public.device_tokens(user_id);
grant select, delete on public.device_tokens to service_role;

drop function if exists public.save_device_token(text);
create or replace function public.save_device_token(p_token text, p_platform text)
returns void
language plpgsql
security definer
set search_path = public, app_private, pg_temp
as $$
begin
  if p_token is null or length(p_token) not between 20 and 4096 then
    raise exception 'Jeton invalide.';
  end if;
  if p_platform is null or p_platform not in ('android', 'ios') then
    raise exception 'Plateforme invalide.';
  end if;

  insert into public.device_tokens(token, user_id, platform)
  values (p_token, app_private.active_user(), p_platform)
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        updated_at = now();
end;
$$;

create or replace function public.delete_device_token(p_token text)
returns void
language sql
security definer
set search_path = public, app_private, pg_temp
as $$
  delete from public.device_tokens
  where token = p_token and user_id = app_private.active_user()
$$;

revoke all on function public.save_device_token(text, text) from public, anon, authenticated;
revoke all on function public.delete_device_token(text) from public, anon, authenticated;
grant execute on function public.save_device_token(text, text) to authenticated, service_role;
grant execute on function public.delete_device_token(text) to authenticated, service_role;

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
  payload jsonb;
begin
  select decrypted_secret into push_url
  from vault.decrypted_secrets
  where name = 'erea_fcm_push_url'
  limit 1;

  select decrypted_secret into push_secret
  from vault.decrypted_secrets
  where name = 'erea_fcm_push_secret'
  limit 1;

  if push_url is null or push_secret is null then
    return new;
  end if;

  select n.nspname into net_schema
  from pg_extension e
  join pg_namespace n on n.oid = e.extnamespace
  where e.extname = 'pg_net';

  if net_schema is null then
    return new;
  end if;

  payload := jsonb_build_object(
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
  );

  execute format(
    'select %I.http_post($1, $2, ''{}''::jsonb, $3)',
    net_schema
  ) into request_id using
    push_url,
    payload,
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
