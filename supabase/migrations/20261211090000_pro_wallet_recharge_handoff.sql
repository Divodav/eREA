begin;

lock table public.app_settings, public.pro_profiles, public.wallet_accounts,
  public.recharge_requests in share row exclusive mode;

-- Chaque tentative reste indépendante; la clé d'idempotence empêche toujours
-- de recréer la même tentative lors d'une reprise réseau.
drop index if exists public.one_pending_recharge;

-- Le seuil demandé est désormais fixe et la période promotionnelle ne peut
-- plus ouvrir le Live avec un solde inférieur.
update public.app_settings
set minimum_cdf = 5000,
    promo_live_enabled = false,
    updated_at = now();

alter table public.app_settings
  alter column minimum_cdf set default 5000;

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
  if new.promo_live_enabled then
    raise exception 'Le mode Live promotionnel sans seuil est désactivé.';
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

-- Toute baisse de solde sous le minimum coupe immédiatement la réception.
-- Le dispatch vérifie aussi le solde au moment d'affecter chaque commande.
create or replace function app_private.enforce_pro_wallet_live_minimum()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare threshold numeric;
begin
  if new.currency <> 'CDF' then return new; end if;
  select minimum_cdf into threshold from public.app_settings limit 1;
  if coalesce(new.balance, 0) < coalesce(threshold, 5000) then
    update public.pro_profiles
       set is_live = false, updated_at = now()
     where id = new.pro_id and is_live and active_currency = 'CDF';
  end if;
  return new;
end;
$$;

drop trigger if exists pro_wallet_live_minimum on public.wallet_accounts;
create trigger pro_wallet_live_minimum
after insert or update of balance on public.wallet_accounts
for each row execute function app_private.enforce_pro_wallet_live_minimum();
revoke all on function app_private.enforce_pro_wallet_live_minimum()
  from public, anon, authenticated;

-- Also reconcile professionals already shown as online before this rollout.
update public.pro_profiles p
   set is_live = false, updated_at = now()
 where p.is_live
   and p.active_currency = 'CDF'
   and coalesce((
     select w.balance
       from public.wallet_accounts w
      where w.pro_id = p.id and w.currency = 'CDF'
   ), 0) < 5000;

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
begin
  if u is null or not exists (select 1 from public.pro_profiles where id = u) then
    raise exception 'Compte professionnel requis.';
  end if;
  select minimum_cdf into threshold from public.app_settings limit 1;
  select balance into current_balance
    from public.wallet_accounts where pro_id = u and currency = 'CDF';
  return jsonb_build_object(
    'eligible', coalesce(current_balance, 0) >= coalesce(threshold, 5000),
    'minimum_cdf', coalesce(threshold, 5000)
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

  select minimum_cdf into threshold from public.app_settings limit 1;
  select balance into current_balance
    from public.wallet_accounts
   where pro_id = u and currency = 'CDF'
   for update;
  if coalesce(current_balance, 0) < coalesce(threshold, 5000) then
    return jsonb_build_object(
      'is_live', false,
      'reason', 'insufficient_balance',
      'minimum', coalesce(threshold, 5000)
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
    'minimum', coalesce(threshold, 5000)
  );
end;
$$;

create or replace function public.begin_recharge(
  p_pro uuid,
  p_amount numeric,
  p_currency public.currency_code,
  p_phone text,
  p_operator text,
  p_key uuid
) returns public.recharge_requests
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare r public.recharge_requests;
begin
  if p_amount < 15000 or p_amount <> trunc(p_amount) or p_currency <> 'CDF'
     or p_operator not in ('mpesa', 'orange', 'airtel', 'afrimoney')
     or p_phone !~ '^243[0-9]{9}$' or p_key is null then
    raise exception 'Vérifiez le montant, l’opérateur et le numéro.';
  end if;
  perform 1
    from public.pro_profiles p
    join public.profiles a on a.id = p.id
   where p.id = p_pro and not a.is_suspended and a.deleted_at is null
   for update of p;
  if not found then raise exception 'Compte professionnel indisponible.'; end if;

  select * into r from public.recharge_requests where idempotency_key = p_key;
  if found then
    if r.pro_id <> p_pro or r.amount <> p_amount or r.currency <> p_currency
       or r.phone <> p_phone or r.operator <> p_operator then
      raise exception 'Référence de recharge déjà utilisée.';
    end if;
    return r;
  end if;

  insert into public.recharge_requests(
    pro_id, idempotency_key, amount, currency, phone, operator, reference
  ) values (
    p_pro, p_key, p_amount, p_currency, p_phone, p_operator,
    'EREA_' || replace(p_key::text, '-', '')
  ) returning * into r;
  return r;
end;
$$;
revoke all on function public.begin_recharge(
  uuid, numeric, public.currency_code, text, text, uuid
) from public, anon, authenticated;
grant execute on function public.begin_recharge(
  uuid, numeric, public.currency_code, text, text, uuid
) to service_role;
revoke all on function public.claim_recharge(uuid)
  from public, anon, authenticated;
grant execute on function public.claim_recharge(uuid) to service_role;

create or replace function public.settle_recharge(
  p_id uuid,
  p_reference text,
  p_amount numeric,
  p_currency public.currency_code,
  p_order_number text,
  p_status text,
  p_event_key text,
  p_payload jsonb
) returns public.recharge_requests
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  r public.recharge_requests;
  event_inserted integer;
begin
  if p_status not in ('pending', 'success', 'failed') then
    raise exception 'Statut de paiement invalide.';
  end if;
  select * into r from public.recharge_requests where id = p_id for update;
  if not found then raise exception 'Recharge introuvable.'; end if;
  if r.reference <> p_reference or r.amount <> p_amount or r.currency <> p_currency
     or (r.flexpaie_reference is not null and r.flexpaie_reference <> p_order_number)
     or length(coalesce(p_order_number, '')) = 0 then
    raise exception 'Les données du paiement ne correspondent pas à la recharge.';
  end if;

  insert into public.payment_events(recharge_id, event_key, payload)
  values (r.id, p_event_key, p_payload)
  on conflict (event_key) do nothing;
  get diagnostics event_inserted = row_count;
  if event_inserted = 0 or r.status = 'success' then return r; end if;

  if r.currency <> 'CDF' then
    if p_status = 'success' then
      update public.recharge_requests
         set status = 'unknown', flexpaie_reference = p_order_number,
             updated_at = now(), message = 'Paiement reçu; rapprochement manuel requis.'
       where id = r.id;
      perform app_private.notify(
        r.pro_id,
        'Mise à jour de votre compte',
        'Un paiement antérieur doit être rapproché par le support avant crédit.',
        'recharge', r.id
      );
    elsif p_status = 'failed' then
      update public.recharge_requests
         set status = 'failed', flexpaie_reference = p_order_number,
             updated_at = now(), message = 'Paiement non abouti'
       where id = r.id;
    else
      update public.recharge_requests
         set status = 'unknown', flexpaie_reference = p_order_number,
             updated_at = now(), message = 'Rapprochement manuel requis.'
       where id = r.id;
    end if;
    select * into r from public.recharge_requests where id = p_id;
    return r;
  end if;

  if p_status = 'success' then
    perform app_private.post_wallet(
      r.pro_id, r.currency, r.amount, 'recharge', 'recharge:' || r.id,
      null, 'Recharge Flexpaie ' || p_order_number
    );
    update public.recharge_requests
       set status = 'success', flexpaie_reference = p_order_number,
           updated_at = now(), message = 'Recharge réussie'
     where id = r.id;
    perform app_private.notify(
      r.pro_id,
      'Recharge réussie',
      r.amount || ' CDF ajoutés à votre wallet.',
      'recharge', r.id
    );
  elsif p_status = 'failed' then
    update public.recharge_requests
       set status = 'failed', flexpaie_reference = p_order_number,
           updated_at = now(), message = 'Paiement non abouti'
     where id = r.id;
  else
    update public.recharge_requests
       set flexpaie_reference = p_order_number, updated_at = now()
     where id = r.id;
  end if;
  select * into r from public.recharge_requests where id = p_id;
  return r;
end;
$$;
revoke all on function public.settle_recharge(
  uuid, text, numeric, public.currency_code, text, text, text, jsonb
) from public, anon, authenticated;
grant execute on function public.settle_recharge(
  uuid, text, numeric, public.currency_code, text, text, text, jsonb
) to service_role;

-- Échange à usage unique entre la session mobile authentifiée et le navigateur.
create table if not exists app_private.pro_wallet_portal_handoffs (
  code_hash text primary key check (code_hash ~ '^[0-9a-f]{64}$'),
  pro_id uuid not null references public.pro_profiles(id) on delete cascade,
  otp_hash text not null,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);
alter table app_private.pro_wallet_portal_handoffs enable row level security;
revoke all on table app_private.pro_wallet_portal_handoffs from public, anon, authenticated;

create or replace function public.issue_pro_wallet_handoff(
  p_pro uuid,
  p_code_hash text,
  p_otp_hash text,
  p_expires_at timestamptz
) returns void
language plpgsql
security definer
set search_path = public, app_private, pg_temp
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'Accès réservé au service.';
  end if;
  if p_code_hash !~ '^[0-9a-f]{64}$' or length(coalesce(p_otp_hash, '')) < 20
     or p_expires_at <= now() or p_expires_at > now() + interval '2 minutes'
     or not exists (select 1 from public.pro_profiles where id = p_pro) then
    raise exception 'Demande de transfert de session invalide.';
  end if;
  delete from app_private.pro_wallet_portal_handoffs
   where expires_at < now() or consumed_at < now() - interval '1 day';
  insert into app_private.pro_wallet_portal_handoffs(
    code_hash, pro_id, otp_hash, expires_at
  ) values (p_code_hash, p_pro, p_otp_hash, p_expires_at);
end;
$$;

create or replace function public.consume_pro_wallet_handoff(p_code_hash text)
returns text
language plpgsql
security definer
set search_path = public, app_private, pg_temp
as $$
declare stored_otp text;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'Accès réservé au service.';
  end if;
  if p_code_hash !~ '^[0-9a-f]{64}$' then return null; end if;
  update app_private.pro_wallet_portal_handoffs
     set consumed_at = now()
   where code_hash = p_code_hash
     and consumed_at is null
     and expires_at > now()
  returning otp_hash into stored_otp;
  return stored_otp;
end;
$$;
revoke all on function public.issue_pro_wallet_handoff(uuid, text, text, timestamptz)
  from public, anon, authenticated;
revoke all on function public.consume_pro_wallet_handoff(text)
  from public, anon, authenticated;
grant execute on function public.issue_pro_wallet_handoff(uuid, text, text, timestamptz)
  to service_role;
grant execute on function public.consume_pro_wallet_handoff(text)
  to service_role;

commit;
