-- Tarif unique des prestations, fixé par l'admin, en CDF uniquement.
--
-- Avant : chaque pro saisissait son prix dans « Mes services » et le client
-- voyait des prix « Dès … » écrits en dur dans l'app. Désormais :
--   * l'admin fixe un tarif unique par prestation (service_tariffs) ;
--   * le devis part toujours de ce tarif (+ déplacement au km + nuit) ;
--   * la base refuse un devis ou une commande sous ce tarif ;
--   * le pro choisit seulement les prestations qu'il propose.
-- Corrige aussi les accents de admin_action, abîmés par la migration
-- 20261215100000 (texte réenregistré à l'identique, encodage réparé).

begin;

create table if not exists public.service_tariffs (
  service_type service_type primary key,
  price_cdf numeric not null check (price_cdf between 1000 and 1000000 and price_cdf = trunc(price_cdf)),
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

insert into public.service_tariffs(service_type, price_cdf) values
  ('coiffure_homme', 10000), ('nails', 15000), ('makeup', 30000)
on conflict (service_type) do nothing;

alter table public.service_tariffs enable row level security;
revoke all on public.service_tariffs from anon, authenticated;
grant select on public.service_tariffs to authenticated;
drop policy if exists service_tariffs_read on public.service_tariffs;
create policy service_tariffs_read on public.service_tariffs
  for select to authenticated using (true);

do $$ begin
  alter publication supabase_realtime add table public.service_tariffs;
exception when duplicate_object then null; end $$;

create or replace function app_private.service_tariff(p_service service_type)
returns numeric
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare price numeric;
begin
  select price_cdf into price from public.service_tariffs
   where service_type = p_service and is_active;
  if price is null then
    raise exception 'Cette prestation n’est pas disponible pour le moment.';
  end if;
  return price;
end $$;
revoke all on function app_private.service_tariff(service_type) from public, anon, authenticated;

-- Garde-fou : jamais de prestation facturée sous le tarif admin.
create or replace function app_private.enforce_service_tariff()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare floor_price numeric;
begin
  if tg_table_name = 'order_quotes' then
    floor_price := app_private.service_tariff(new.service_type);
  else
    select base_price into floor_price from public.order_quotes where id = new.quote_id;
    floor_price := coalesce(floor_price, app_private.service_tariff(new.service_type));
  end if;
  if new.base_price < floor_price then
    raise exception 'Le prix de la prestation ne peut pas être inférieur au tarif eREA.';
  end if;
  return new;
end $$;
revoke all on function app_private.enforce_service_tariff() from public, anon, authenticated;

drop trigger if exists service_tariff_quote on public.order_quotes;
create trigger service_tariff_quote before insert on public.order_quotes
  for each row execute function app_private.enforce_service_tariff();
drop trigger if exists service_tariff_order on public.orders;
create trigger service_tariff_order before insert on public.orders
  for each row execute function app_private.enforce_service_tariff();

-- Les fiches existantes des pros prennent le tarif en vigueur.
update public.pro_services ps set base_price = t.price_cdf
  from public.service_tariffs t
 where t.service_type = ps.service_type and ps.base_price <> t.price_cdf;

CREATE OR REPLACE FUNCTION public.quote_candidates(p_client uuid, p_service service_type, p_travel travel_option, p_currency currency_code, p_lat double precision, p_lng double precision, p_salon uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_client AND role IN ('client', 'pro')
      AND NOT is_suspended AND deleted_at IS NULL
  ) THEN RAISE EXCEPTION 'Compte client requis.'; END IF;
  -- Compte unique : pas de commande pendant une activité pro.
  IF EXISTS (
    SELECT 1 FROM public.pro_profiles
    WHERE id = p_client AND (is_live OR is_in_service)
  ) THEN
    RAISE EXCEPTION 'Passez hors ligne dans eREA Pro avant de commander.';
  END IF;

  IF p_currency <> 'CDF' THEN RAISE EXCEPTION 'Les prix sont uniquement en CDF.'; END IF;
  IF p_lat NOT BETWEEN -5 AND -3 OR p_lng NOT BETWEEN 14 AND 17 THEN
    RAISE EXCEPTION 'Indiquez une position dans la zone de Kinshasa.';
  END IF;

  RETURN coalesce((
    SELECT jsonb_agg(to_jsonb(candidate))
    FROM (
      SELECT p.id, t.price_cdf AS base_price,
        p.current_lat AS lat, p.current_lng AS lng,
        salon.id AS salon_id, salon.name AS salon_name,
        salon.lat AS salon_lat, salon.lng AS salon_lng,
        coalesce(r.rating, 0)::numeric AS rating,
        coalesce(r.review_count, 0)::bigint AS review_count,
        st_distance(
          p.location,
          st_setsrid(st_makepoint(p_lng, p_lat), 4326)::extensions.geography
        ) / 1000 AS straight_km
      FROM public.pro_profiles p
      JOIN public.profiles a ON a.id = p.id
      JOIN public.pro_services ps ON ps.pro_id = p.id
      -- Tarif unique fixé par l'admin : jamais le prix saisi par le pro.
      JOIN public.service_tariffs t ON t.service_type = ps.service_type AND t.is_active
      LEFT JOIN public.wallet_accounts w
        ON w.pro_id = p.id AND w.currency = p_currency
      CROSS JOIN public.app_settings cfg
      LEFT JOIN public.salons salon ON salon.pro_id = p.id AND salon.is_active
      LEFT JOIN LATERAL (
        SELECT round(avg(rv.rating)::numeric, 2) AS rating, count(*) AS review_count
        FROM public.reviews rv
        WHERE rv.pro_id = p.id AND rv.status = 'published'
      ) r ON true
      WHERE p.id <> p_client
        AND p.is_live AND NOT p.is_in_service
        AND p.verification_status = 'approved'
        AND NOT a.is_suspended AND a.deleted_at IS NULL
        AND ps.is_active AND ps.service_type = p_service
        AND ps.currency = p_currency AND p.active_currency = p_currency
        AND p.heartbeat_at > now() - make_interval(secs => cfg.presence_seconds)
        AND (cfg.promo_live_enabled OR coalesce(w.balance, 0) >= cfg.minimum_cdf)
        AND st_dwithin(
          p.location,
          st_setsrid(st_makepoint(p_lng, p_lat), 4326)::extensions.geography,
          cfg.radius_km * 1000
        )
        AND (p_travel = 'pro_moves' OR salon.id = p_salon)
      ORDER BY
        p.location <-> st_setsrid(st_makepoint(p_lng, p_lat), 4326)::extensions.geography,
        coalesce(r.rating, 0) DESC,
        coalesce(r.review_count, 0) DESC,
        p.id
      LIMIT 20
    ) candidate
  ), '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.store_quote(p_client uuid, p_service service_type, p_travel travel_option, p_currency currency_code, p_lat double precision, p_lng double precision, p_address text, p_landmark text, p_routes jsonb, p_salon uuid DEFAULT NULL::uuid)
 RETURNS order_quotes
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  cfg public.app_settings;
  candidate jsonb;
  candidates jsonb := '[]'::jsonb;
  route jsonb;
  q public.order_quotes;
  base numeric;
  km numeric;
  route_km numeric;
  fee numeric;
  surcharge numeric;
  total numeric;
  is_night boolean;
  h integer;
  rate numeric;
BEGIN
  SELECT * INTO cfg FROM public.app_settings;
  IF p_currency <> 'CDF' THEN
    RAISE EXCEPTION 'Les prix sont uniquement en CDF.';
  END IF;
  IF length(trim(coalesce(p_address, ''))) NOT BETWEEN 3 AND 300
     OR length(coalesce(p_landmark, '')) > 500 THEN
    RAISE EXCEPTION 'Vérifiez votre adresse et vos indications.';
  END IF;
  IF jsonb_typeof(p_routes) <> 'array' OR jsonb_array_length(p_routes) = 0 THEN
    RAISE EXCEPTION 'Aucun professionnel disponible.';
  END IF;

  candidate := p_routes->0;
  -- Tarif unique de la prestation, fixé par l'admin. Le prix transmis par
  -- l'appel n'est jamais repris.
  base := app_private.service_tariff(p_service);

  km := CASE
    WHEN p_travel = 'client_moves' THEN 0
    ELSE coalesce(
      nullif(candidate->>'distance_km', '')::numeric,
      round(nullif(candidate->>'straight_km', '')::numeric * 1.3, 2)
    )
  END;
  IF km IS NULL THEN
    RAISE EXCEPTION 'Le calcul du trajet a échoué. Vérifiez la position et réessayez.';
  END IF;
  IF km < 0 OR km > 150 THEN
    RAISE EXCEPTION 'Distance routière invalide.';
  END IF;

  -- Persist a normalized, non-null distance on every dispatch candidate.
  FOR route IN SELECT value FROM jsonb_array_elements(p_routes) LOOP
    route_km := CASE
      WHEN p_travel = 'client_moves' THEN 0
      ELSE coalesce(
        nullif(route->>'distance_km', '')::numeric,
        round(nullif(route->>'straight_km', '')::numeric * 1.3, 2)
      )
    END;

    IF route_km IS NOT NULL
       AND route_km BETWEEN 0 AND 150
       AND route_km <= km + 0.05 THEN
      route := route || jsonb_build_object('distance_km', route_km, 'base_price', base);
      candidates := candidates || jsonb_build_array(route);
    END IF;
  END LOOP;

  IF jsonb_array_length(candidates) = 0 THEN
    RAISE EXCEPTION 'Aucun professionnel ne peut être invité à ce tarif. Relancez la recherche.';
  END IF;

  h := extract(hour FROM now() AT TIME ZONE 'Africa/Kinshasa');
  is_night := CASE
    WHEN cfg.night_start > cfg.night_end
      THEN h >= cfg.night_start OR h < cfg.night_end
    ELSE h >= cfg.night_start AND h < cfg.night_end
  END;
  rate := cfg.km_cdf;
  fee := round(km * rate, 0);
  surcharge := CASE WHEN is_night THEN round(fee * (cfg.night_multiplier - 1), 0) ELSE 0 END;
  total := base + fee + surcharge;

  INSERT INTO public.order_quotes(
    client_id,service_type,travel_option,currency,base_price,distance_km,
    travel_price,night_surcharge,total,commission_rate,commission_amount,
    settings_snapshot,candidates,origin_lat,origin_lng,address,landmark,salon_id
  ) VALUES (
    p_client,p_service,p_travel,p_currency,base,km,fee,surcharge,total,
    cfg.commission_rate,round(total * cfg.commission_rate, 0),to_jsonb(cfg),
    candidates,p_lat,p_lng,trim(p_address),coalesce(p_landmark, ''),p_salon
  ) RETURNING * INTO q;

  RETURN q;
END;
$function$;

CREATE OR REPLACE FUNCTION public.discover_salons(p_service service_type, p_currency currency_code)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'pg_temp'
AS $function$
BEGIN
  PERFORM app_private.active_user();
  RETURN coalesce((
    SELECT jsonb_agg(to_jsonb(t)) FROM (
      SELECT salon.*, a.full_name, a.avatar_path, t.price_cdf AS base_price, ps.currency,
        (SELECT round(avg(r.rating), 1) FROM public.reviews r
          WHERE r.pro_id = p.id AND r.status = 'published') AS rating,
        (SELECT count(*) FROM public.reviews r
          WHERE r.pro_id = p.id AND r.status = 'published') AS review_count,
        coalesce(p.is_live AND NOT p.is_in_service
          AND p.heartbeat_at IS NOT NULL
          AND p.heartbeat_at > now() - make_interval(secs => cfg.presence_seconds), false) AS available
      FROM public.salons salon
      JOIN public.pro_profiles p ON p.id = salon.pro_id
      JOIN public.profiles a ON a.id = p.id
      JOIN public.pro_services ps ON ps.pro_id = p.id
      JOIN public.service_tariffs t ON t.service_type = ps.service_type AND t.is_active
      CROSS JOIN public.app_settings cfg
      WHERE salon.is_active AND p.verification_status = 'approved'
        AND NOT a.is_suspended AND a.deleted_at IS NULL
        AND ps.is_active AND ps.service_type = p_service AND ps.currency = p_currency
      LIMIT 100
    ) t
  ), '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.save_services(p_services jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  item jsonb;
  svc service_type;
begin
  perform 1 from pro_profiles where id = u for update;
  if not found then raise exception 'Compte professionnel requis.'; end if;
  if exists(select 1 from orders where pro_id = u and status in ('accepted','in_progress')) then
    raise exception 'Modification impossible pendant une prestation.';
  end if;
  if jsonb_typeof(p_services) <> 'array' or jsonb_array_length(p_services) not between 1 and 6 then
    raise exception 'Choisissez au moins un service.';
  end if;
  update pro_services set is_active = false where pro_id = u;
  for item in select value from jsonb_array_elements(p_services) loop
    -- Le pro choisit ses prestations ; le tarif est celui fixé par eREA.
    svc := (item->>'service_type')::service_type;
    insert into pro_services(pro_id, service_type, currency, base_price)
    values (u, svc, 'CDF', app_private.service_tariff(svc))
    on conflict (pro_id, service_type, currency)
      do update set base_price = excluded.base_price, is_active = true;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.admin_action(p_action text, p_target uuid DEFAULT NULL::uuid, p_data jsonb DEFAULT '{}'::jsonb, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  amount numeric;
  cur currency_code;
  b numeric;
  next_settings app_settings;
  old_settings jsonb;
  target_role text;
  previous jsonb;
BEGIN
  -- Vérification du rôle requis
  IF p_action IN ('approve_kyc','reject_kyc','suspend','reactivate','assign_dispute','resolve_dispute','moderate_review')
    THEN PERFORM app_private.require_admin('support');
  ELSIF p_action = 'adjust_wallet'
    THEN PERFORM app_private.require_admin('finance');
  ELSE
    PERFORM app_private.require_admin('super_admin');
  END IF;

  -- Justification obligatoire pour certaines actions
  IF p_action IN ('reject_kyc','suspend','adjust_wallet','resolve_dispute','moderate_review','settings','membership','service_tariff')
     AND length(trim(coalesce(p_reason,''))) < 3
  THEN RAISE EXCEPTION 'Une justification est obligatoire.'; END IF;

  -- ── KYC ──────────────────────────────────────────────────────────────────
  IF p_action IN ('approve_kyc','reject_kyc') THEN
    PERFORM 1 FROM pro_profiles WHERE id = p_target AND verification_status = 'pending' FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ce dossier ne nécessite plus de décision.'; END IF;
    IF p_action = 'approve_kyc' AND (SELECT count(*) FROM pro_documents WHERE pro_id = p_target) <> 3
      THEN RAISE EXCEPTION 'Dossier incomplet (3 pièces requises).'; END IF;
    UPDATE pro_profiles
       SET verification_status = CASE WHEN p_action = 'approve_kyc' THEN 'approved' ELSE 'rejected' END,
           verification_reason  = p_reason,
           is_live              = false
     WHERE id = p_target;
    PERFORM app_private.notify(
      p_target,
      CASE WHEN p_action = 'approve_kyc' THEN 'Compte validé' ELSE 'Documents à corriger' END,
      coalesce(p_reason, 'Votre compte est validé. Vous pouvez maintenant passer en ligne.'),
      'kyc', p_target
    );

  -- ── Suspension / Réactivation ─────────────────────────────────────────────
  ELSIF p_action IN ('suspend','reactivate') THEN
    IF p_target = auth.uid() OR EXISTS(SELECT 1 FROM admin_memberships WHERE user_id = p_target AND is_active)
      THEN RAISE EXCEPTION 'La gestion de ce compte passe par les rôles administrateurs.'; END IF;
    UPDATE profiles
       SET is_suspended      = (p_action = 'suspend'),
           suspension_reason = CASE WHEN p_action = 'suspend' THEN p_reason END
     WHERE id = p_target;
    IF NOT FOUND THEN RAISE EXCEPTION 'Compte introuvable.'; END IF;
    IF p_action = 'suspend' THEN UPDATE pro_profiles SET is_live = false WHERE id = p_target; END IF;
    PERFORM app_private.notify(
      p_target,
      CASE WHEN p_action = 'suspend' THEN 'Compte suspendu' ELSE 'Compte réactivé' END,
      coalesce(p_reason, 'Votre accès a été rétabli.'),
      'profile', p_target
    );

  -- ── Ajustement wallet ─────────────────────────────────────────────────────
  ELSIF p_action = 'adjust_wallet' THEN
    amount := (p_data->>'amount')::numeric;
    cur    := (p_data->>'currency')::currency_code;
    IF amount IS NULL OR amount = 0 OR abs(amount) > 10000000
       OR nullif(p_data->>'idempotency_key','') IS NULL
    THEN RAISE EXCEPTION 'Montant ou référence invalide.'; END IF;
    PERFORM 1 FROM pro_profiles WHERE id = p_target FOR UPDATE;
    b := app_private.post_wallet(
      p_target, cur, amount, 'admin_adjustment',
      'admin:' || (p_data->>'idempotency_key'), NULL, p_reason
    );
    -- Passe hors ligne si solde inférieur au minimum CDF (seule devise active)
    IF b < (SELECT minimum_cdf FROM app_settings) THEN
      UPDATE pro_profiles SET is_live = false WHERE id = p_target AND active_currency = cur;
    END IF;

  -- ── Litige ───────────────────────────────────────────────────────────────
  ELSIF p_action = 'assign_dispute' THEN
    UPDATE disputes SET assigned_to = auth.uid(), status = 'in_progress'
     WHERE id = p_target AND status IN ('open','in_progress');
    IF NOT FOUND THEN RAISE EXCEPTION 'Litige introuvable ou clos.'; END IF;

  ELSIF p_action = 'resolve_dispute' THEN
    UPDATE disputes
       SET resolution  = p_reason,
           status      = CASE WHEN p_data->>'decision' = 'reject' THEN 'rejected' ELSE 'resolved' END,
           resolved_at = now()
     WHERE id = p_target AND status IN ('open','in_progress');
    IF NOT FOUND THEN RAISE EXCEPTION 'Litige introuvable ou clos.'; END IF;
    INSERT INTO notifications(user_id, title, body, target, target_id)
      SELECT DISTINCT unnest(ARRAY[o.client_id, o.pro_id]),
             'Litige clôturé', p_reason, 'dispute', p_target
        FROM disputes d
        JOIN orders o ON o.id = d.order_id
       WHERE d.id = p_target AND o.pro_id IS NOT NULL;

  -- ── Modération avis ───────────────────────────────────────────────────────
  ELSIF p_action = 'moderate_review' THEN
    IF p_data->>'status' NOT IN ('published','hidden')
      THEN RAISE EXCEPTION 'Statut invalide.'; END IF;
    UPDATE reviews SET status = p_data->>'status' WHERE id = p_target;
    IF NOT FOUND THEN RAISE EXCEPTION 'Avis introuvable.'; END IF;

  -- ── Paramètres plateforme ─────────────────────────────────────────────────
  ELSIF p_action = 'settings' THEN
    SELECT to_jsonb(s) INTO old_settings FROM app_settings s FOR UPDATE;
    IF EXISTS (
      SELECT 1 FROM jsonb_object_keys(p_data) k
       WHERE k NOT IN (
         'commission_rate','minimum_usd','minimum_cdf','km_usd','km_cdf',
         'penalty_usd','penalty_cdf','night_multiplier','night_start','night_end',
         'radius_km','offer_seconds','search_seconds','grace_seconds','presence_seconds',
         'support_phone','maintenance_message'
       )
    ) THEN RAISE EXCEPTION 'Paramètre inconnu.'; END IF;
    next_settings := jsonb_populate_record(NULL::app_settings, old_settings || p_data);
    UPDATE app_settings
       SET commission_rate     = next_settings.commission_rate,
           minimum_usd         = next_settings.minimum_usd,
           minimum_cdf         = next_settings.minimum_cdf,
           km_usd              = next_settings.km_usd,
           km_cdf              = next_settings.km_cdf,
           penalty_usd         = next_settings.penalty_usd,
           penalty_cdf         = next_settings.penalty_cdf,
           night_multiplier    = next_settings.night_multiplier,
           night_start         = next_settings.night_start,
           night_end           = next_settings.night_end,
           radius_km           = next_settings.radius_km,
           offer_seconds       = next_settings.offer_seconds,
           search_seconds      = next_settings.search_seconds,
           grace_seconds       = next_settings.grace_seconds,
           presence_seconds    = next_settings.presence_seconds,
           support_phone       = next_settings.support_phone,
           maintenance_message = next_settings.maintenance_message,
           updated_at          = now();
    p_data := jsonb_build_object('before', old_settings, 'after', to_jsonb(next_settings));

  -- ── Promo live ────────────────────────────────────────────────────────────
  ELSIF p_action = 'promo_live' THEN
    UPDATE app_settings SET promo_live_enabled = coalesce((p_data->>'enabled')::boolean, false), updated_at = now() WHERE id = true;

  -- ── Droits admin ──────────────────────────────────────────────────────────
  ELSIF p_action = 'membership' THEN
    target_role := p_data->>'admin_role';
    IF p_target = auth.uid() THEN RAISE EXCEPTION 'Vous ne pouvez pas modifier votre propre rôle.'; END IF;
    IF target_role NOT IN ('super_admin','support','finance','read_only')
      THEN RAISE EXCEPTION 'Rôle invalide.'; END IF;
    IF NOT EXISTS(SELECT 1 FROM profiles WHERE id = p_target)
      THEN RAISE EXCEPTION 'Le titulaire doit d''abord créer son compte.'; END IF;
    SELECT to_jsonb(m) INTO previous FROM admin_memberships m WHERE user_id = p_target;
    UPDATE profiles SET role = 'admin' WHERE id = p_target;
    INSERT INTO admin_memberships(user_id, admin_role, is_active)
      VALUES (p_target, target_role, coalesce((p_data->>'is_active')::boolean, true))
      ON CONFLICT(user_id) DO UPDATE
        SET admin_role = excluded.admin_role,
            is_active  = excluded.is_active;
    UPDATE pro_profiles SET is_live = false WHERE id = p_target;
    p_data := jsonb_build_object('before', previous, 'after', p_data);

  -- ── Tarifs des prestations (prix unique, en CDF) ──────────────────────────
  ELSIF p_action = 'service_tariff' THEN
    amount := (p_data->>'price_cdf')::numeric;
    IF amount IS NULL OR amount <> trunc(amount) OR amount NOT BETWEEN 1000 AND 1000000 THEN
      RAISE EXCEPTION 'Le tarif doit être un montant entier entre 1 000 et 1 000 000 CDF.';
    END IF;
    SELECT to_jsonb(t) INTO previous FROM service_tariffs t
     WHERE t.service_type = (p_data->>'service_type')::service_type FOR UPDATE;
    IF previous IS NULL THEN RAISE EXCEPTION 'Prestation inconnue.'; END IF;
    UPDATE service_tariffs
       SET price_cdf = amount, updated_at = now(), updated_by = auth.uid()
     WHERE service_type = (p_data->>'service_type')::service_type;
    -- Les fiches des pros reflètent le tarif en vigueur.
    UPDATE pro_services SET base_price = amount
     WHERE service_type = (p_data->>'service_type')::service_type;
    p_data := jsonb_build_object('before', previous, 'after', p_data);

  ELSE
    RAISE EXCEPTION 'Action inconnue.';
  END IF;

  PERFORM app_private.audit(p_action, p_target, p_reason, p_data);
  RETURN jsonb_build_object('ok', true, 'balance', b);
END $function$;

commit;
