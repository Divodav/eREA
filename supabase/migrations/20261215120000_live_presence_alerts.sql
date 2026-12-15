-- Mode en ligne du pro : il ne s'arrête que dans trois cas.
--   1. le pro passe lui-même hors ligne (set_live(false), inchangé) ;
--   2. son téléphone ne donne plus signe de vie (éteint, sans réseau ou app
--      arrêtée par le système) pendant 3 minutes ;
--   3. son compte de facturation ne permet plus de recevoir des demandes
--      (règle suspendue tant que la promo de lancement est active).
-- Quitter l'application ou verrouiller l'écran ne le met plus hors ligne :
-- l'app continue d'envoyer sa présence en arrière-plan.
-- Dans les cas 2 et 3, le pro reçoit une notification sonore.

begin;

-- 3 minutes de tolérance (au lieu de 2) : absorbe les coupures réseau
-- courtes sans laisser en ligne un téléphone éteint.
update public.app_settings set presence_seconds = 180 where presence_seconds < 180;

-- Les alertes de présence vont à l'application Pro.
create or replace function app_private.notification_audience(
  p_recipient uuid, p_target text, p_target_id uuid
) returns text
language sql stable security definer
set search_path = public, pg_temp
as $$
  select case
    when p_target in ('offer', 'kyc', 'recharge', 'reviews', 'presence') then 'pro'
    when p_target = 'order' then (
      select case when o.pro_id = p_recipient then 'pro'
                  when o.client_id = p_recipient then 'client' end
      from public.orders o where o.id = p_target_id)
    when p_target = 'dispute' then (
      select case when o.pro_id = p_recipient then 'pro'
                  when o.client_id = p_recipient then 'client' end
      from public.disputes d join public.orders o on o.id = d.order_id
      where d.id = p_target_id)
  end
$$;
revoke all on function app_private.notification_audience(uuid, text, uuid) from public, anon, authenticated;

create or replace function public.dispatch_tick()
returns void
language plpgsql
security definer
set search_path = public, app_private, pg_temp
as $$
declare
  o record;
  r record;
begin
  for r in
    with expired as (
      update public.pro_profiles p
         set is_live = false, updated_at = now()
        from public.app_settings s
       where p.is_live and (
         p.heartbeat_at is null
         or p.heartbeat_at <= now() - make_interval(secs => s.presence_seconds)
         or p.verification_status <> 'approved'
         or exists (
           select 1 from public.profiles a
           where a.id = p.id and (a.is_suspended or a.deleted_at is not null)
         )
         or (not s.promo_live_enabled and coalesce((
           select w.balance from public.wallet_accounts w
           where w.pro_id = p.id and w.currency = 'CDF'
         ), 0) < s.minimum_cdf)
       )
      returning p.id,
        p.verification_status = 'approved'
          and not exists (
            select 1 from public.profiles a
            where a.id = p.id and (a.is_suspended or a.deleted_at is not null)
          ) as eligible,
        p.heartbeat_at is null
          or p.heartbeat_at <= now() - make_interval(secs => s.presence_seconds) as silent
    )
    select * from expired where eligible
  loop
    perform app_private.notify(
      r.id, 'Vous êtes hors ligne',
      case when r.silent
        then 'Votre téléphone n’a plus donné signe de vie depuis 3 minutes. Ouvrez eREA Pro pour repasser en ligne.'
        else 'Votre compte de facturation doit être à jour pour recevoir des demandes.'
      end,
      'presence', null
    );
  end loop;

  for o in
    select id from public.orders
    where status = 'pending' order by created_at limit 100 for update skip locked
  loop
    perform app_private.advance_dispatch(o.id);
  end loop;
end;
$$;

create or replace function app_private.enforce_pro_wallet_live_minimum()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  threshold numeric;
  promo_enabled boolean;
  stopped uuid;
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
     where id = new.pro_id and is_live and active_currency = 'CDF'
    returning id into stopped;
    if stopped is not null then
      perform app_private.notify(
        stopped, 'Vous êtes hors ligne',
        'Votre compte de facturation doit être à jour pour recevoir des demandes.',
        'presence', null
      );
    end if;
  end if;
  return new;
end;
$$;

commit;
