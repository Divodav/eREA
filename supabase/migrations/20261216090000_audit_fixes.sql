-- Corrections issues de l'audit du 15/12/2026 (docs/Audit complet eREA.md).
-- Lot 1 : dispatch vers plusieurs pros (C1) et re-dispatch après désistement (M3).
-- Lot 3 : RPC anonyme supprimée (H5), messages de litige/KYC (M10, B2).
-- Lot 5 : plafond de dette en promo (H2), totaux arrondis à 500 CDF (M8),
--         montants formatés (M7), tarif strict (B5), branche USD retirée (B9).
-- Lot 6 : photo sans re-vérification (M5), lien « avis » (B3).
-- Lot 7 : présence de l'admin alignée sur presence_seconds (M6).

-- Plafond de dette autorisé tant que la promo « Live sans minimum » est active.
alter table public.app_settings
  add column if not exists promo_debt_limit_cdf numeric(12,2) not null default 50000;
do $$ begin
  alter table public.app_settings add constraint app_settings_promo_debt_limit_cdf_check
    check (promo_debt_limit_cdf >= 0 and promo_debt_limit_cdf <= 10000000);
exception when duplicate_object then null; end $$;

-- Solde minimal pour recevoir des demandes : seuil normal, ou dette plafonnée en promo.
create or replace function app_private.wallet_floor(s public.app_settings)
returns numeric language sql stable set search_path = public, pg_temp as $$
  select case when coalesce(s.promo_live_enabled, false)
    then -coalesce(s.promo_debt_limit_cdf, 50000)
    else coalesce(s.minimum_cdf, 5000) end
$$;
revoke all on function app_private.wallet_floor(public.app_settings) from public, anon, authenticated;

-- Montant lisible en CDF : « 12 500 CDF » (espace insécable).
create or replace function app_private.cdf(p numeric)
returns text language sql immutable set search_path = pg_catalog, pg_temp as $$
  select replace(to_char(round(coalesce(p, 0)), 'FM999,999,999,990'), ',', chr(160)) || chr(160) || 'CDF'
$$;
revoke all on function app_private.cdf(numeric) from public, anon, authenticated;

-- H5 : plus utilisée par les apps, exposait les pros en ligne sans connexion.
revoke all on function public.get_active_pros() from public, anon, authenticated;
drop function if exists public.get_active_pros();

-- app_private.advance_dispatch
CREATE OR REPLACE FUNCTION app_private.advance_dispatch(p_order uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'pg_temp'
AS $function$
DECLARE
  o public.orders;
  offer public.dispatch_offers;
BEGIN
  SELECT * INTO o FROM public.orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.status <> 'pending' THEN RETURN; END IF;

  UPDATE public.dispatch_offers
  SET status = 'expired'
  WHERE order_id = p_order AND status = 'offered' AND expires_at <= now();

  IF o.search_expires_at <= now() THEN
    UPDATE public.orders SET status = 'cancelled',
      cancel_reason = 'Aucun professionnel n’a accepté la demande dans le délai imparti.',
      cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers SET status = 'cancelled'
    WHERE order_id = p_order AND status IN ('queued', 'offered');
    PERFORM app_private.order_event(p_order, 'cancelled', 'Aucun professionnel n’a accepté dans le délai imparti.');
    PERFORM app_private.notify(o.client_id, 'Commande annulée',
      'Aucun professionnel n’a accepté votre demande. Relancez une recherche.', 'order', p_order);
    RETURN;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.dispatch_offers
    WHERE order_id = p_order AND status = 'offered'
  ) THEN RETURN; END IF;

  SELECT d.* INTO offer
  FROM public.dispatch_offers d
  JOIN public.pro_profiles p ON p.id = d.pro_id
  JOIN public.profiles a ON a.id = p.id
  LEFT JOIN public.wallet_accounts w ON w.pro_id = p.id AND w.currency = o.currency
  CROSS JOIN public.app_settings s
  WHERE d.order_id = p_order AND d.status = 'queued'
    AND d.pro_id <> o.client_id
    AND p.is_live AND NOT p.is_in_service
    AND p.verification_status = 'approved'
    AND NOT a.is_suspended AND a.deleted_at IS NULL
    AND p.heartbeat_at > now() - make_interval(secs => s.presence_seconds)
    AND coalesce(w.balance, 0) >= app_private.wallet_floor(s)
  ORDER BY d.rank
  LIMIT 1;

  IF NOT FOUND THEN
    UPDATE public.orders SET status = 'cancelled', cancel_reason = 'Aucun professionnel disponible.', cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers SET status = 'cancelled'
    WHERE order_id = p_order AND status = 'queued';
    PERFORM app_private.order_event(p_order, 'cancelled', 'Aucun professionnel disponible.');
    PERFORM app_private.notify(o.client_id, 'Commande annulée',
      'Aucun professionnel n’est disponible pour le moment. Relancez une recherche.', 'order', p_order);
    RETURN;
  END IF;

  UPDATE public.dispatch_offers
  SET status = 'offered', offered_at = now(),
      expires_at = least(o.search_expires_at,
        now() + make_interval(secs => (o.settings_snapshot->>'offer_seconds')::int))
  WHERE id = offer.id;
  PERFORM app_private.notify(
    offer.pro_id, 'Nouvelle demande',
    'Une demande proche de vous attend votre réponse.', 'offer', offer.id
  );
END;
$function$;

-- app_private.release_pro
CREATE OR REPLACE FUNCTION app_private.release_pro(p_pro uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.pro_profiles p
  SET is_in_service = false,
      -- Preserve an explicit manual offline choice. Only clear online state
      -- when the Pro no longer meets presence, KYC, account, or wallet rules.
      is_live = p.is_live
        AND p.verification_status = 'approved'
        AND p.heartbeat_at IS NOT NULL
        AND p.heartbeat_at > now() - make_interval(secs => s.presence_seconds)
        AND NOT a.is_suspended AND a.deleted_at IS NULL
        AND coalesce((
          SELECT w.balance FROM public.wallet_accounts w
          WHERE w.pro_id = p.id AND w.currency = 'CDF'
        ), 0) >= app_private.wallet_floor(s),
      updated_at = now()
  FROM public.profiles a CROSS JOIN public.app_settings s
  WHERE p.id = p_pro AND a.id = p.id;
END;
$function$;

-- app_private.enforce_pro_wallet_live_minimum
CREATE OR REPLACE FUNCTION app_private.enforce_pro_wallet_live_minimum()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  s public.app_settings;
  stopped uuid;
begin
  if new.currency <> 'CDF' then return new; end if;
  select * into s from public.app_settings where id = true;
  if coalesce(new.balance, 0) < app_private.wallet_floor(s) then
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
$function$;

-- app_private.enforce_service_tariff
CREATE OR REPLACE FUNCTION app_private.enforce_service_tariff()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare floor_price numeric;
begin
  if tg_table_name = 'order_quotes' then
    floor_price := app_private.service_tariff(new.service_type);
  else
    select base_price into floor_price from public.order_quotes where id = new.quote_id;
    floor_price := coalesce(floor_price, app_private.service_tariff(new.service_type));
  end if;
  if new.base_price is distinct from floor_price then
    raise exception 'Le prix de la prestation doit être le tarif eREA en vigueur.';
  end if;
  return new;
end $function$;

-- public.settle_recharge
CREATE OR REPLACE FUNCTION public.settle_recharge(p_id uuid, p_reference text, p_amount numeric, p_currency currency_code, p_order_number text, p_status text, p_event_key text, p_payload jsonb)
 RETURNS recharge_requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
      app_private.cdf(r.amount) || ' ajoutés à votre wallet.',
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
$function$;

-- public.progress_order
CREATE OR REPLACE FUNCTION public.progress_order(p_order uuid, p_action text)
 RETURNS orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and pro_id=u for update;
 if not found then raise exception 'Prestation introuvable.'; end if;
 if p_action='arrive' and o.status='accepted' then
  update orders set arrived_at=coalesce(arrived_at,now()) where id=o.id;
  if o.arrived_at is null then perform app_private.notify(o.client_id,'Votre prestataire est arrivé','Vous pouvez commencer la prestation.','order',o.id); end if;
 elsif p_action='start' and o.status='accepted' then
  update orders set status='in_progress',started_at=now() where id=o.id;
  perform app_private.order_event(o.id,'in_progress');
 elsif p_action='complete' and o.status='in_progress' then
  perform 1 from pro_profiles where id=u for update;
  if o.commission_amount>0 then perform app_private.post_wallet(u,o.currency,-o.commission_amount,'commission_deduction','commission:'||o.id,o.id,'Commission de prestation'); end if;
  update orders set status='completed',completed_at=now() where id=o.id;
  perform app_private.release_pro(u);
  perform app_private.order_event(o.id,'completed');
  perform app_private.notify(o.client_id,'Prestation terminée','Réglez '||app_private.cdf(o.estimated_price)||' en espèces au prestataire.','order',o.id);
 elsif (p_action='complete' and o.status='completed') or (p_action='start' and o.status='in_progress') then return o;
 else raise exception 'Cette action ne correspond pas à l’état de la prestation.';
 end if;
 select * into o from orders where id=p_order; return o;
end $function$;

-- public.store_quote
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
  -- Pros invités au-delà du plus proche : écart de route toléré et nombre
  -- maximal. Le prix reste calculé sur le plus proche : chaque pro voit sa
  -- propre distance dans l'offre et peut la décliner.
  max_extra_km constant numeric := 2;
  max_candidates constant integer := 5;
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
       AND route_km <= km + max_extra_km
       AND jsonb_array_length(candidates) < max_candidates THEN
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
  -- Montants payés en espèces : arrondis au multiple de 500 CDF supérieur.
  fee := ceil(km * rate / 500) * 500;
  surcharge := CASE WHEN is_night THEN ceil(fee * (cfg.night_multiplier - 1) / 500) * 500 ELSE 0 END;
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

-- public.quote_candidates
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

  -- Le pro appelle le client sur WhatsApp dès l'acceptation.
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_client AND phone_number ~ '^\+243[0-9]{9}$'
  ) THEN
    RAISE EXCEPTION 'Ajoutez votre numéro WhatsApp (+243) dans votre profil avant de commander.';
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
        AND coalesce(w.balance, 0) >= app_private.wallet_floor(cfg)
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

-- public.respond_offer
CREATE OR REPLACE FUNCTION public.respond_offer(p_offer uuid, p_accept boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'pg_temp'
AS $function$
DECLARE
  u uuid := app_private.active_user();
  d public.dispatch_offers;
  o public.orders;
  p public.pro_profiles;
  s public.app_settings;
  b numeric;
BEGIN
  SELECT * INTO d FROM public.dispatch_offers WHERE id = p_offer AND pro_id = u;
  IF NOT FOUND THEN RAISE EXCEPTION 'Demande introuvable.'; END IF;

  SELECT * INTO o FROM public.orders WHERE id = d.order_id FOR UPDATE;
  IF o.client_id = u THEN RAISE EXCEPTION 'Cette demande n’est plus disponible.'; END IF;
  SELECT * INTO d FROM public.dispatch_offers WHERE id = p_offer FOR UPDATE;
  IF d.status = 'accepted' AND o.pro_id = u THEN RETURN o.id; END IF;
  IF o.status <> 'pending' OR d.status <> 'offered' OR d.expires_at <= now() THEN
    RAISE EXCEPTION 'Cette demande n’est plus disponible.';
  END IF;

  IF NOT p_accept THEN
    UPDATE public.dispatch_offers SET status = 'declined' WHERE id = p_offer;
    PERFORM app_private.advance_dispatch(o.id);
    RETURN NULL;
  END IF;

  SELECT * INTO p FROM public.pro_profiles WHERE id = u FOR UPDATE;
  SELECT * INTO s FROM public.app_settings;
  SELECT balance INTO b FROM public.wallet_accounts
  WHERE pro_id = u AND currency = o.currency FOR UPDATE;

  IF NOT p.is_live OR p.is_in_service
     OR p.verification_status <> 'approved'
     OR p.heartbeat_at IS NULL
     OR p.heartbeat_at <= now() - make_interval(secs => s.presence_seconds)
     OR p.active_currency IS DISTINCT FROM o.currency
     OR coalesce(b, 0) < app_private.wallet_floor(s) THEN
    RAISE EXCEPTION 'Votre disponibilité ou votre solde a changé.';
  END IF;

  UPDATE public.orders SET pro_id = u, status = 'accepted', accepted_at = now()
  WHERE id = o.id;
  UPDATE public.pro_profiles SET is_live = true, is_in_service = true, updated_at = now()
  WHERE id = u;
  UPDATE public.dispatch_offers
  SET status = CASE WHEN id = p_offer THEN 'accepted' ELSE 'cancelled' END
  WHERE order_id = o.id AND status IN ('offered', 'queued');
  UPDATE public.order_locations
  SET pro_lat = p.current_lat, pro_lng = p.current_lng, pro_updated_at = p.heartbeat_at
  WHERE order_id = o.id;
  PERFORM app_private.order_event(o.id, 'accepted');
  PERFORM app_private.notify(
    o.client_id, 'Prestataire trouvé',
    'Votre professionnel a accepté. Appelez-le sur WhatsApp pour vous coordonner.', 'order', o.id
  );
  RETURN o.id;
END;
$function$;

-- public.dispatch_tick
CREATE OR REPLACE FUNCTION public.dispatch_tick()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'pg_temp'
AS $function$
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
         or coalesce((
           select w.balance from public.wallet_accounts w
           where w.pro_id = p.id and w.currency = 'CDF'
         ), 0) < app_private.wallet_floor(s)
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
$function$;

-- public.pro_order_eligibility
CREATE OR REPLACE FUNCTION public.pro_order_eligibility()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  s public.app_settings;
  current_balance numeric;
begin
  if u is null or not exists (select 1 from public.pro_profiles where id = u) then
    raise exception 'Compte professionnel requis.';
  end if;
  select * into s from public.app_settings where id = true;
  select balance into current_balance
    from public.wallet_accounts where pro_id = u and currency = 'CDF';
  return jsonb_build_object(
    'eligible', coalesce(current_balance, 0) >= app_private.wallet_floor(s),
    'minimum_cdf', coalesce(s.minimum_cdf, 5000),
    'floor_cdf', app_private.wallet_floor(s),
    'promo_active', coalesce(s.promo_live_enabled, false)
  );
end;
$function$;

-- public.set_live
CREATE OR REPLACE FUNCTION public.set_live(p_live boolean, p_currency currency_code DEFAULT NULL::currency_code, p_lat double precision DEFAULT NULL::double precision, p_lng double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  p public.pro_profiles;
  s public.app_settings;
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
  -- Compte unique : pas de passage en ligne pendant une commande client.
  if exists(
    select 1 from public.orders
    where client_id = u and status in ('pending','accepted','in_progress')
  ) then
    raise exception 'Terminez votre commande client avant de passer en ligne.';
  end if;
  if p_lat is null or p_lng is null
     or p_lat not between -5 and -3 or p_lng not between 14 and 17 then
    raise exception 'Activez votre position dans la zone de Kinshasa.';
  end if;

  select * into s from public.app_settings where id = true;
  select balance into current_balance
    from public.wallet_accounts
   where pro_id = u and currency = 'CDF'
   for update;
  if coalesce(current_balance, 0) < app_private.wallet_floor(s) then
    return jsonb_build_object(
      'is_live', false,
      'reason', 'insufficient_balance',
      'balance', coalesce(current_balance, 0),
      'minimum', app_private.wallet_floor(s),
      'missing', app_private.wallet_floor(s) - coalesce(current_balance, 0),
      'promo_active', coalesce(s.promo_live_enabled, false)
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
    'minimum', app_private.wallet_floor(s),
    'promo_active', coalesce(s.promo_live_enabled, false)
  );
end;
$function$;

-- public.cancel_order
CREATE OR REPLACE FUNCTION public.cancel_order(p_order uuid, p_reason text DEFAULT ''::text)
 RETURNS orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare u uuid:=app_private.active_user(); o orders; penalty numeric:=0; requeued integer:=0;
begin
 select * into o from orders where id=p_order and (client_id=u or pro_id=u) for update;
 if not found then raise exception 'Commande introuvable.'; end if;
 if o.status='cancelled' then return o; end if;
 if o.status not in ('pending','accepted') then raise exception 'La prestation a commencé. Contactez le support.'; end if;
 if u=o.pro_id then
  if length(trim(p_reason))<3 then raise exception 'Indiquez le motif de votre annulation.'; end if;
  perform 1 from pro_profiles where id=u for update;
  if now()>o.accepted_at+make_interval(secs=>(o.settings_snapshot->>'grace_seconds')::int) then
   penalty:=(o.settings_snapshot->>'penalty_cdf')::numeric;
   if penalty>0 then perform app_private.post_wallet(u,o.currency,-penalty,'penalty','cancel:'||o.id,o.id,p_reason); end if;
   update pro_profiles set system_score=greatest(0,system_score-5) where id=u;
  end if;
 end if;
 -- Le pro se désiste d'une commande acceptée : on cherche un autre pro
 -- parmi les candidats jamais sollicités au lieu d'annuler pour le client.
 if u=o.pro_id and o.status='accepted' then
  update dispatch_offers set status='cancelled' where order_id=o.id and pro_id=u;
  update dispatch_offers set status='queued',offered_at=null,expires_at=null
   where order_id=o.id and status='cancelled' and offered_at is null and pro_id<>u;
  get diagnostics requeued = row_count;
 end if;
 if requeued>0 then
  update orders set status='pending',pro_id=null,accepted_at=null,arrived_at=null,
   search_expires_at=now()+make_interval(secs=>(o.settings_snapshot->>'search_seconds')::int)
   where id=o.id;
  update order_locations set pro_lat=null,pro_lng=null,pro_updated_at=null where order_id=o.id;
  perform app_private.release_pro(u);
  perform app_private.order_event(o.id,'pending','Désistement du professionnel : '||left(p_reason,300));
  perform app_private.notify(o.client_id,'Recherche d’un autre professionnel',
   'Votre professionnel a dû annuler. Nous cherchons un autre professionnel proche.','order',o.id);
  perform app_private.advance_dispatch(o.id);
  select * into o from orders where id=p_order; return o;
 end if;
 update orders set status='cancelled',cancelled_at=now(),cancelled_by=u,cancel_reason=left(p_reason,500),penalty_amount=penalty where id=o.id;
 update dispatch_offers set status='cancelled' where order_id=o.id and status in ('queued','offered');
 if o.pro_id is not null then perform app_private.release_pro(o.pro_id); end if;
 perform app_private.order_event(o.id,'cancelled',p_reason);
 perform app_private.notify(case when u=o.client_id then o.pro_id else o.client_id end,'Commande annulée',coalesce(nullif(p_reason,''),'La commande a été annulée.'),'order',o.id);
 select * into o from orders where id=p_order; return o;
end $function$;

-- public.save_profile
CREATE OR REPLACE FUNCTION public.save_profile(p_name text, p_phone text, p_avatar text DEFAULT NULL::text, p_role text DEFAULT NULL::text)
 RETURNS profiles
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  p profiles;
  changed boolean;
begin
  -- Numéro WhatsApp obligatoire pour tous (un numéro vide ne passe plus).
  if length(trim(coalesce(p_name, ''))) not between 2 and 120
     or coalesce(p_phone, '') !~ '^\+243[0-9]{9}$' then
    raise exception 'Vérifiez votre nom et votre numéro WhatsApp +243.';
  end if;
  if exists(select 1 from profiles where phone_number=p_phone and id<>u) then
    raise exception 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.';
  end if;
  select * into p from profiles where id=u for update;
  -- Seul un changement de nom relance la vérification d'identité.
  changed := p.full_name <> trim(p_name);
  if p_role='pro' and p.role='client' then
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
$function$;

-- public.submit_review
CREATE OR REPLACE FUNCTION public.submit_review(p_order uuid, p_rating integer, p_comment text DEFAULT ''::text, p_tags text[] DEFAULT '{}'::text[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and client_id=u and status='completed';
 if not found then raise exception 'Vous pouvez noter uniquement une prestation terminée.'; end if;
 insert into reviews(order_id,client_id,pro_id,rating,comment,tags) values(o.id,u,o.pro_id,p_rating,p_comment,p_tags);
 perform app_private.notify(o.pro_id,'Nouvel avis','Vous avez reçu un avis sur votre prestation.','reviews',null);
end $function$;

-- public.admin_dashboard
CREATE OR REPLACE FUNCTION public.admin_dashboard(p_days integer DEFAULT 7)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  perform app_private.require_admin('read');
  return jsonb_build_object(
    'completed',(select count(*) from orders where status='completed' and completed_at>now()-make_interval(days=>least(greatest(p_days,1),365))),
    'live',(select count(*) from pro_profiles p, app_settings s where p.is_live and p.heartbeat_at>now()-make_interval(secs=>s.presence_seconds)),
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
$function$;

-- public.admin_action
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
      CASE WHEN p_action = 'approve_kyc'
        THEN 'Votre compte est validé. Vous pouvez maintenant passer en ligne.'
        ELSE p_reason END,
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
    IF b < (SELECT app_private.wallet_floor(s) FROM app_settings s) THEN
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
    -- La justification reste dans l'audit ; les parties reçoivent un
    -- message public (facultatif) ou un texte neutre.
    PERFORM app_private.notify(x.recipient, 'Litige clôturé',
        coalesce(nullif(left(trim(p_data->>'public_message'), 500), ''),
                 'Votre dossier d’assistance a été traité. Consultez le détail dans l’application.'),
        'dispute', p_target)
      FROM (
        SELECT DISTINCT unnest(ARRAY[o.client_id, o.pro_id]) AS recipient
          FROM disputes d JOIN orders o ON o.id = d.order_id
         WHERE d.id = p_target
      ) x
     WHERE x.recipient IS NOT NULL;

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
         'support_phone','maintenance_message','promo_debt_limit_cdf'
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
           promo_debt_limit_cdf = next_settings.promo_debt_limit_cdf,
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
