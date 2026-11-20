-- Keep delivery eligibility aligned with the launch promotion and make quote
-- persistence resilient to a missing route-matrix distance.
CREATE OR REPLACE FUNCTION public.store_quote(
  p_client uuid,
  p_service public.service_type,
  p_travel public.travel_option,
  p_currency public.currency_code,
  p_lat float8,
  p_lng float8,
  p_address text,
  p_landmark text,
  p_routes jsonb,
  p_salon uuid DEFAULT NULL
) RETURNS public.order_quotes
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  cfg public.app_settings;
  candidate jsonb;
  candidates jsonb := '[]'::jsonb;
  route jsonb;
  q public.order_quotes;
  base numeric;
  km numeric;
  route_base numeric;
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
  base := nullif(candidate->>'base_price', '')::numeric;
  IF base IS NULL OR base <= 0 THEN
    RAISE EXCEPTION 'Le tarif du professionnel est invalide.';
  END IF;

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
    route_base := nullif(route->>'base_price', '')::numeric;
    route_km := CASE
      WHEN p_travel = 'client_moves' THEN 0
      ELSE coalesce(
        nullif(route->>'distance_km', '')::numeric,
        round(nullif(route->>'straight_km', '')::numeric * 1.3, 2)
      )
    END;

    IF route_base = base
       AND route_km IS NOT NULL
       AND route_km BETWEEN 0 AND 150
       AND route_km <= km + 0.05 THEN
      route := route || jsonb_build_object('distance_km', route_km);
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
$$;

CREATE OR REPLACE FUNCTION app_private.advance_dispatch(p_order uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, app_private, pg_temp
AS $$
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
    UPDATE public.orders
    SET status = 'cancelled',
        cancel_reason = 'Aucun professionnel n’a accepté la demande dans le délai imparti.',
        cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers
    SET status = 'cancelled'
    WHERE order_id = p_order AND status IN ('queued', 'offered');
    PERFORM app_private.order_event(
      p_order, 'cancelled', 'Aucun professionnel n’a accepté dans le délai imparti.'
    );
    RETURN;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.dispatch_offers
    WHERE order_id = p_order AND status = 'offered'
  ) THEN
    RETURN;
  END IF;

  SELECT d.* INTO offer
  FROM public.dispatch_offers d
  JOIN public.pro_profiles p ON p.id = d.pro_id
  JOIN public.profiles a ON a.id = p.id
  LEFT JOIN public.wallet_accounts w ON w.pro_id = p.id AND w.currency = o.currency
  CROSS JOIN public.app_settings s
  WHERE d.order_id = p_order
    AND d.status = 'queued'
    AND p.is_live
    AND NOT p.is_in_service
    AND p.verification_status = 'approved'
    AND NOT a.is_suspended
    AND a.deleted_at IS NULL
    AND p.heartbeat_at > now() - make_interval(secs => s.presence_seconds)
    AND (s.promo_live_enabled OR coalesce(w.balance, 0) >= s.minimum_cdf)
  ORDER BY d.rank
  LIMIT 1;

  IF NOT FOUND THEN
    UPDATE public.orders
    SET status = 'cancelled', cancel_reason = 'Aucun professionnel disponible.', cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers
    SET status = 'cancelled'
    WHERE order_id = p_order AND status = 'queued';
    PERFORM app_private.order_event(p_order, 'cancelled', 'Aucun professionnel disponible.');
    RETURN;
  END IF;

  UPDATE public.dispatch_offers
  SET status = 'offered',
      offered_at = now(),
      expires_at = least(
        o.search_expires_at,
        now() + make_interval(secs => (o.settings_snapshot->>'offer_seconds')::int)
      )
  WHERE id = offer.id;

  PERFORM app_private.notify(
    offer.pro_id,
    'Nouvelle demande',
    'Une demande proche de vous attend votre réponse.',
    'offer',
    offer.id
  );
END;
$$;
