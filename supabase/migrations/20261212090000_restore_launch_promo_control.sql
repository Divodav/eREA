begin;

-- Keep the wallet minimum fixed at 5,000 CDF while restoring the
-- super-admin-controlled launch promotion as an explicit exception.
create or replace function app_private.enforce_pro_wallet_threshold_policy()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.minimum_cdf is distinct from 5000 then
    raise exception 'Le seuil wallet Pro doit rester fixé à 5 000 CDF.';
  end if;
  return new;
end;
$$;

drop trigger if exists pro_wallet_threshold_policy on public.app_settings;
create trigger pro_wallet_threshold_policy
before insert or update of minimum_cdf, promo_live_enabled
on public.app_settings
for each row execute function app_private.enforce_pro_wallet_threshold_policy();
revoke all on function app_private.enforce_pro_wallet_threshold_policy()
  from public, anon, authenticated;

-- A professional's Live eligibility follows the same promotion flag as the
-- admin switch and dispatch. The promotion remains off unless an admin turns it on.
create or replace function app_private.enforce_pro_wallet_live_minimum()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  threshold numeric;
  promo_enabled boolean;
begin
  if new.currency <> 'CDF' then return new; end if;
  select minimum_cdf, promo_live_enabled
    into threshold, promo_enabled
    from public.app_settings
   where id = true;
  if not coalesce(promo_enabled, false)
     and coalesce(new.balance, 0) < coalesce(threshold, 5000) then
    update public.pro_profiles
       set is_live = false, updated_at = now()
     where id = new.pro_id and is_live and active_currency = 'CDF';
  end if;
  return new;
end;
$$;

create or replace function public.pro_order_eligibility()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  u uuid := app_private.active_user();
  threshold numeric;
  current_balance numeric;
  promo_enabled boolean;
begin
  if u is null or not exists (select 1 from public.pro_profiles where id = u) then
    raise exception 'Compte professionnel requis.';
  end if;
  select minimum_cdf, promo_live_enabled
    into threshold, promo_enabled
    from public.app_settings
   where id = true;
  select balance into current_balance
    from public.wallet_accounts where pro_id = u and currency = 'CDF';
  return jsonb_build_object(
    'eligible', coalesce(promo_enabled, false)
      or coalesce(current_balance, 0) >= coalesce(threshold, 5000),
    'minimum_cdf', coalesce(threshold, 5000),
    'promo_active', coalesce(promo_enabled, false)
  );
end;
$$;
revoke all on function public.pro_order_eligibility() from public, anon;
grant execute on function public.pro_order_eligibility() to authenticated;

create or replace function public.set_live(
  p_live boolean,
  p_currency public.currency_code default null,
  p_lat float8 default null,
  p_lng float8 default null
) returns jsonb
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  u uuid := app_private.active_user();
  p public.pro_profiles;
  threshold numeric;
  current_balance numeric;
  promo_enabled boolean;
begin
  select * into p from public.pro_profiles where id = u for update;
  if not found then raise exception 'Compte professionnel requis.'; end if;
  if not p_live then
    update public.pro_profiles
       set is_live = false, active_currency = 'CDF'
     where id = u;
    return jsonb_build_object('is_live', false);
  end if;
  if p.verification_status <> 'approved' then
    raise exception 'Votre identité doit être validée avant de passer en Live.';
  end if;
  if p.is_in_service then raise exception 'Une prestation est déjà en cours.'; end if;
  if p_lat is null or p_lng is null
     or p_lat not between -5 and -3 or p_lng not between 14 and 17 then
    raise exception 'Activez votre position dans la zone de Kinshasa.';
  end if;

  select minimum_cdf, promo_live_enabled
    into threshold, promo_enabled
    from public.app_settings
   where id = true;
  select balance into current_balance
    from public.wallet_accounts
   where pro_id = u and currency = 'CDF'
   for update;
  if not coalesce(promo_enabled, false)
     and coalesce(current_balance, 0) < coalesce(threshold, 5000) then
    return jsonb_build_object(
      'is_live', false,
      'reason', 'insufficient_balance',
      'balance', coalesce(current_balance, 0),
      'minimum', coalesce(threshold, 5000),
      'missing', coalesce(threshold, 5000) - coalesce(current_balance, 0),
      'promo_active', false
    );
  end if;

  update public.pro_profiles
     set is_live = true,
         active_currency = 'CDF',
         current_lat = p_lat,
         current_lng = p_lng,
         location = st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
         heartbeat_at = now(),
         updated_at = now()
   where id = u;
  return jsonb_build_object(
    'is_live', true,
    'balance', coalesce(current_balance, 0),
    'minimum', coalesce(threshold, 5000),
    'promo_active', coalesce(promo_enabled, false)
  );
end;
$$;
revoke all on function public.set_live(
  boolean, public.currency_code, float8, float8
) from public, anon;
grant execute on function public.set_live(
  boolean, public.currency_code, float8, float8
) to authenticated;

commit;
