-- CDF is the only currency accepted for new business.
-- Existing non-CDF history is retained; confirmed legacy payments stay in the
-- reconciliation queue until support can post a verified CDF adjustment.

begin;

lock table
  public.pro_profiles,
  public.wallet_accounts,
  public.pro_services,
  public.order_quotes,
  public.orders,
  public.dispatch_offers,
  public.wallet_transactions,
  public.recharge_requests,
  public.app_settings
in share row exclusive mode;

do $$
begin
  if exists (
    select 1 from public.wallet_accounts
    where currency <> 'CDF' and balance <> 0
  ) then
    raise exception 'Un solde antérieur non nul doit être rapproché avant le passage en CDF.';
  end if;

  if exists (
    select 1 from public.pro_profiles
    where active_currency <> 'CDF' and is_in_service
  ) then
    raise exception 'Une prestation utilise encore une configuration antérieure; terminez-la avant le passage en CDF.';
  end if;

  if exists (
    select 1 from public.pro_services
    where currency <> 'CDF' and is_active
  ) then
    raise exception 'Un ancien tarif est encore actif; rapprochez-le avant le passage en CDF.';
  end if;

  if exists (
    select 1 from public.orders
    where currency <> 'CDF' and status in ('pending', 'accepted', 'in_progress')
  ) then
    raise exception 'Une commande antérieure est encore active; terminez-la avant le passage en CDF.';
  end if;
end;
$$;

create or replace function app_private.enforce_cdf_money()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_currency text;
  prior_currency text;
begin
  if tg_table_name = 'pro_profiles' then
    new.active_currency := 'CDF';
    return new;
  end if;

  if tg_table_name = 'app_settings' then
    if new.minimum_usd is distinct from old.minimum_usd
       or new.km_usd is distinct from old.km_usd
       or new.penalty_usd is distinct from old.penalty_usd then
      raise exception 'Les paramètres monétaires actifs doivent rester en CDF.';
    end if;
    return new;
  end if;

  current_currency := to_jsonb(new)->>'currency';
  if tg_op = 'UPDATE' then
    prior_currency := to_jsonb(old)->>'currency';
  end if;

  if tg_table_name = 'recharge_requests' and tg_op = 'UPDATE'
     and prior_currency <> 'CDF' then
    if current_currency is distinct from prior_currency
       or old.status not in ('pending', 'unknown')
       or (to_jsonb(new) - array['status','message','updated_at','flexpaie_reference','initiated_at'])
          is distinct from
          (to_jsonb(old) - array['status','message','updated_at','flexpaie_reference','initiated_at']) then
      raise exception 'Cette opération antérieure est conservée pour rapprochement manuel.';
    end if;
    return new;
  end if;

  if tg_table_name = 'wallet_accounts' and tg_op = 'UPDATE'
     and prior_currency <> 'CDF' then
    raise exception 'Un solde antérieur est conservé pour rapprochement manuel.';
  end if;

  if current_currency <> 'CDF' then
    raise exception 'Les nouvelles opérations sont enregistrées en CDF.';
  end if;

  return new;
end;
$$;

create trigger cdf_pro_profile_currency
before insert or update of active_currency on public.pro_profiles
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_settings_currency
before update on public.app_settings
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_wallet_account_currency
before insert or update on public.wallet_accounts
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_service_currency_insert
before insert on public.pro_services
for each row execute function app_private.enforce_cdf_money();
create trigger cdf_service_currency_update
before update of currency on public.pro_services
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_quote_currency_insert
before insert on public.order_quotes
for each row execute function app_private.enforce_cdf_money();
create trigger cdf_quote_currency_update
before update of currency on public.order_quotes
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_order_currency_insert
before insert on public.orders
for each row execute function app_private.enforce_cdf_money();
create trigger cdf_order_currency_update
before update of currency on public.orders
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_offer_currency_insert
before insert on public.dispatch_offers
for each row execute function app_private.enforce_cdf_money();
create trigger cdf_offer_currency_update
before update of currency on public.dispatch_offers
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_ledger_currency_insert
before insert on public.wallet_transactions
for each row execute function app_private.enforce_cdf_money();

create trigger cdf_recharge_currency
before insert or update on public.recharge_requests
for each row execute function app_private.enforce_cdf_money();

update public.pro_profiles
set active_currency = 'CDF', is_live = false, updated_at = now()
where active_currency <> 'CDF';

alter table public.pro_profiles
  add constraint pro_profiles_active_currency_cdf check (active_currency = 'CDF');

create or replace function app_private.auth_created()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  r user_role := case
    when coalesce(new.raw_user_meta_data->>'app_role', new.raw_user_meta_data->>'requested_role', new.raw_user_meta_data->>'role') = 'pro'
    then 'pro'::user_role else 'client'::user_role end;
  p text := nullif(trim(coalesce(new.raw_user_meta_data->>'phone_number', new.phone, '')), '');
  n text := left(trim(coalesce(
    nullif(new.raw_user_meta_data->>'full_name',''),
    nullif(new.raw_user_meta_data->>'name',''),
    nullif(new.raw_user_meta_data->>'user_name',''),
    split_part(coalesce(new.email,'Utilisateur eREA'),'@',1),
    'Utilisateur eREA'
  )),120);
begin
  if length(n) < 2 then n := 'Utilisateur eREA'; end if;
  if p is not null and p !~ '^\+243[0-9]{9}$' then p := null; end if;
  if p is not null and exists(select 1 from public.profiles where phone_number=p and id<>new.id) then
    raise exception 'phone_already_exists: Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.' using errcode='23505';
  end if;
  insert into public.profiles(id,role,full_name,phone_number) values(new.id,r,n,p)
  on conflict(id) do update
    set full_name=coalesce(nullif(excluded.full_name,''),public.profiles.full_name),
        phone_number=coalesce(excluded.phone_number,public.profiles.phone_number);
  if r='pro' then
    insert into public.pro_profiles(id) values(new.id) on conflict(id) do nothing;
    insert into public.wallet_accounts(pro_id,currency) values(new.id,'CDF') on conflict(pro_id,currency) do nothing;
  end if;
  return new;
end;
$$;

create or replace function public.save_profile(
  p_name text,
  p_phone text,
  p_avatar text default null,
  p_role text default null
) returns public.profiles
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  u uuid := app_private.active_user();
  p profiles;
  changed boolean;
begin
  if length(trim(p_name)) not between 2 and 120 or p_phone !~ '^\+243[0-9]{9}$' then
    raise exception 'Vérifiez votre nom et votre numéro +243.';
  end if;
  if exists(select 1 from profiles where phone_number=p_phone and id<>u) then
    raise exception 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.';
  end if;
  select * into p from profiles where id=u for update;
  changed := p.full_name <> trim(p_name) or (p_avatar is not null and p_avatar is distinct from p.avatar_path);
  if p_role='pro' and p.role='client' then
    if exists(select 1 from orders where client_id=u) then
      raise exception 'Ce compte possède déjà une activité client.';
    end if;
    update profiles set role='pro' where id=u;
    insert into pro_profiles(id) values(u) on conflict do nothing;
    insert into wallet_accounts(pro_id,currency) values(u,'CDF') on conflict do nothing;
  end if;
  if p_avatar is not null and split_part(p_avatar,'/',1)<>u::text then raise exception 'Photo invalide.'; end if;
  update profiles set full_name=trim(p_name),phone_number=p_phone,avatar_path=coalesce(p_avatar,avatar_path)
  where id=u returning * into p;
  if changed then
    update pro_profiles
    set verification_status=case when verification_status='approved' then 'pending' else verification_status end,
        is_live=false
    where id=u;
  end if;
  return p;
end;
$$;

create or replace function app_private.post_wallet(
  p_pro uuid,
  p_currency currency_code,
  p_amount numeric,
  p_type text,
  p_key text,
  p_order uuid default null,
  p_reason text default null
) returns numeric
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  b numeric;
  previous wallet_transactions;
begin
  if p_currency is distinct from 'CDF' then
    raise exception 'Les nouvelles opérations sont enregistrées en CDF.';
  end if;

  select * into previous from wallet_transactions where idempotency_key=p_key;
  if found then
    if previous.pro_id<>p_pro or previous.currency<>p_currency or previous.amount<>p_amount then
      raise exception 'Clé de transaction déjà utilisée.';
    end if;
    return previous.balance_after;
  end if;

  select balance into b from wallet_accounts
  where pro_id=p_pro and currency=p_currency for update;
  if not found then raise exception 'Portefeuille introuvable.'; end if;
  b := b + p_amount;
  insert into wallet_transactions(
    pro_id,currency,amount,transaction_type,idempotency_key,order_id,balance_after,justification
  ) values (p_pro,p_currency,p_amount,p_type,p_key,p_order,b,p_reason);
  update wallet_accounts set balance=b,updated_at=now()
  where pro_id=p_pro and currency=p_currency;
  return b;
end;
$$;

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
  p pro_profiles;
  s app_settings;
  b numeric;
  minimum numeric;
begin
  select * into p from pro_profiles where id=u for update;
  if not found then raise exception 'Compte professionnel requis.'; end if;
  p_currency := 'CDF';

  if not p_live then
    update pro_profiles set is_live=false,active_currency='CDF' where id=u;
    return jsonb_build_object('is_live',false);
  end if;

  if p.verification_status <> 'approved' then
    raise exception 'Votre identité doit être validée avant de passer en Live.';
  end if;
  if p.is_in_service then raise exception 'Une prestation est déjà en cours.'; end if;
  if p_lat is null or p_lng is null
     or p_lat not between -5 and -3 or p_lng not between 14 and 17 then
    raise exception 'Activez votre position dans la zone de Kinshasa.';
  end if;

  select * into s from app_settings;
  minimum := s.minimum_cdf;
  select balance into b from wallet_accounts where pro_id=u and currency='CDF';
  b := coalesce(b,0);
  if not s.promo_live_enabled and b < minimum then
    return jsonb_build_object(
      'is_live',false,'reason','insufficient_balance',
      'balance',b,'minimum',minimum,'missing',minimum-b
    );
  end if;

  update pro_profiles
  set is_live=true,active_currency='CDF',current_lat=p_lat,current_lng=p_lng,
      location=st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography,
      heartbeat_at=now(),updated_at=now()
  where id=u;
  return jsonb_build_object('is_live',true,'balance',b,'minimum',minimum,'promo_active',s.promo_live_enabled);
end;
$$;

create or replace function public.settle_recharge(
  p_id uuid,p_reference text,p_amount numeric,p_currency currency_code,
  p_order_number text,p_status text,p_event_key text,p_payload jsonb
) returns public.recharge_requests
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare r recharge_requests;
begin
  select * into r from recharge_requests where id=p_id for update;
  if not found then raise exception 'Recharge introuvable.'; end if;
  if r.reference<>p_reference or r.amount<>p_amount or r.currency<>p_currency
     or (r.flexpaie_reference is not null and r.flexpaie_reference<>p_order_number)
     or length(coalesce(p_order_number,''))=0 then
    raise exception 'Les données du paiement ne correspondent pas à la recharge.';
  end if;
  insert into payment_events(recharge_id,event_key,payload)
  values(r.id,p_event_key,p_payload) on conflict(event_key) do nothing;
  if r.status='success' then return r; end if;
  if r.currency <> 'CDF' then
    if p_status='success' then
      update recharge_requests
      set status='unknown',flexpaie_reference=p_order_number,updated_at=now(),
          message='Paiement reçu; rapprochement manuel requis.'
      where id=r.id;
      perform app_private.notify(
        r.pro_id,
        'Mise à jour de votre compte',
        'Un paiement antérieur doit être rapproché par le support avant crédit.',
        'recharge',r.id
      );
    elsif p_status='failed' then
      update recharge_requests set status='failed',flexpaie_reference=p_order_number,
        updated_at=now(),message='Paiement non abouti' where id=r.id;
    else
      update recharge_requests set status='unknown',flexpaie_reference=p_order_number,
        updated_at=now(),message='Rapprochement manuel requis.' where id=r.id;
    end if;
    select * into r from recharge_requests where id=p_id;
    return r;
  end if;

  if p_status='success' then
    perform app_private.post_wallet(r.pro_id,r.currency,r.amount,'recharge','recharge:'||r.id,null,'Recharge Flexpaie '||p_order_number);
    update recharge_requests
    set status='success',flexpaie_reference=p_order_number,updated_at=now(),
        message='Recharge réussie'
    where id=r.id;
    perform app_private.notify(
      r.pro_id,
      'Recharge réussie',
      r.amount||' CDF ajoutés à votre wallet.',
      'recharge',r.id
    );
  elsif p_status='failed' then
    update recharge_requests set status='failed',flexpaie_reference=p_order_number,
      updated_at=now(),message='Paiement non abouti' where id=r.id;
  else
    update recharge_requests set flexpaie_reference=p_order_number,updated_at=now() where id=r.id;
  end if;
  select * into r from recharge_requests where id=p_id;
  return r;
end;
$$;

create or replace function public.admin_dashboard(p_days integer default 7)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  perform app_private.require_admin('read');
  return jsonb_build_object(
    'completed',(select count(*) from orders where status='completed' and completed_at>now()-make_interval(days=>least(greatest(p_days,1),365))),
    'live',(select count(*) from pro_profiles where is_live and heartbeat_at>now()-interval '2 minutes'),
    'pros',(select count(*) from pro_profiles),
    'pending_kyc',(select count(*) from pro_profiles where verification_status='pending'),
    'open_disputes',(select count(*) from disputes where status in ('open','in_progress')),
    'finance',case
      when public.admin_access() in ('super_admin','finance') then coalesce(
        (select jsonb_agg(to_jsonb(t)) from (
          select 'CDF'::text as currency,
            -coalesce(sum(amount) filter(where transaction_type='commission_deduction'),0) as commissions,
            coalesce(sum(amount) filter(where transaction_type='recharge'),0) as recharges,
            -coalesce(sum(amount) filter(where transaction_type='penalty'),0) as penalties
          from wallet_transactions
          where currency='CDF'
            and created_at>now()-make_interval(days=>least(greatest(p_days,1),365))
        ) t),'[]'::jsonb)
      else '[]'::jsonb end,
    'daily',coalesce(
      (select jsonb_agg(to_jsonb(t)) from (
        select (created_at at time zone 'Africa/Kinshasa')::date as day,
          count(*) as total,count(*) filter(where status='completed') as completed
        from orders
        where created_at>now()-make_interval(days=>least(greatest(p_days,1),365))
        group by 1 order by 1
      ) t),'[]'::jsonb),
    'services',coalesce(
      (select jsonb_agg(to_jsonb(t)) from (
        select service_type,count(*) as total from orders
        where created_at>now()-make_interval(days=>least(greatest(p_days,1),365))
        group by 1
      ) t),'[]'::jsonb)
  );
end;
$$;

create or replace function public.pro_transaction_history(
  p_type text default null,
  p_status text default null,
  p_offset integer default 0,
  p_limit integer default 50
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  u uuid := app_private.active_user();
  result jsonb;
begin
  if p_type is not null and p_type not in ('recharge','commission_deduction','penalty','admin_adjustment') then
    raise exception 'Type de transaction invalide.';
  end if;
  if p_status is not null and p_status not in ('pending','success','failed','unknown') then
    raise exception 'Statut de transaction invalide.';
  end if;
  if p_offset<0 or p_offset>1000000 or p_limit<1 or p_limit>100 then
    raise exception 'Pagination invalide.';
  end if;
  with entries as (
    select t.id::text as id,t.transaction_type,
      case when t.currency='CDF' then t.amount else null end as amount,
      case when t.currency='CDF' then 'CDF' else 'ARCHIVE' end as currency,
      t.status,t.order_id::text as order_id,t.idempotency_key as reference,
      null::text as flexpaie_reference,null::text as operator,
      case when t.currency='CDF' then t.balance_after else null end as balance_after,
      t.created_at
    from public.wallet_transactions t
    where t.pro_id=u and t.transaction_type<>'recharge'
    union all
    select r.id::text,'recharge'::text,
      case when r.currency='CDF' then r.amount else null end,
      case when r.currency='CDF' then 'CDF' else 'ARCHIVE' end,
      r.status,null::text,r.reference,r.flexpaie_reference,r.operator,
      null::numeric,r.created_at
    from public.recharge_requests r where r.pro_id=u
  )
  select coalesce(jsonb_agg(to_jsonb(page)),'[]'::jsonb) into result from (
    select * from entries
    where (p_type is null or transaction_type=p_type)
      and (p_status is null or status=p_status)
    order by created_at desc,id desc
    limit p_limit offset p_offset
  ) page;
  return result;
end;
$$;

notify pgrst, 'reload schema';
commit;
