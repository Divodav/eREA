-- Keep online presence separate from active service, and rank dispatch by
-- proximity first, then the customers' published review rating.

ALTER TABLE public.pro_profiles
  DROP CONSTRAINT IF EXISTS pro_profiles_check
;
-- Existing active services were automatically marked offline by the old
-- acceptance code. Restore online presence only when heartbeat and wallet
-- eligibility are still valid.
UPDATE public.pro_profiles p
SET is_live = true,
    updated_at = now()
FROM public.app_settings s, public.profiles a
WHERE p.is_in_service
  AND a.id = p.id
  AND EXISTS (
    SELECT 1 FROM public.orders o
    WHERE o.pro_id = p.id AND o.status IN ('accepted', 'in_progress')
  )
  AND p.verification_status = 'approved'
  AND NOT a.is_suspended
  AND a.deleted_at IS NULL
  AND p.heartbeat_at > now() - make_interval(secs => s.presence_seconds)
  AND (s.promo_live_enabled OR coalesce((
    SELECT w.balance FROM public.wallet_accounts w
    WHERE w.pro_id = p.id AND w.currency = 'CDF'
  ), 0) >= s.minimum_cdf)
;
CREATE OR REPLACE FUNCTION public.set_live(
  p_live boolean,
  p_currency public.currency_code DEFAULT NULL,
  p_lat float8 DEFAULT NULL,
  p_lng float8 DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, extensions, pg_temp
AS $$
DECLARE
  u uuid := app_private.active_user();
  p public.pro_profiles;
  s public.app_settings;
  b numeric;
BEGIN
  SELECT * INTO p FROM public.pro_profiles WHERE id = u FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Compte professionnel requis.'; END IF;

  IF NOT p_live THEN
    UPDATE public.pro_profiles
    SET is_live = false, active_currency = 'CDF', updated_at = now()
    WHERE id = u;
    RETURN jsonb_build_object('is_live', false);
  END IF;

  IF p.verification_status <> 'approved' THEN
    RAISE EXCEPTION 'Votre identité doit être validée avant de passer en Live.';
  END IF;
  IF p_lat IS NULL OR p_lng IS NULL
     OR p_lat NOT BETWEEN -5 AND -3 OR p_lng NOT BETWEEN 14 AND 17 THEN
    RAISE EXCEPTION 'Activez votre position dans la zone de Kinshasa.';
  END IF;

  SELECT * INTO s FROM public.app_settings;
  SELECT balance INTO b FROM public.wallet_accounts
  WHERE pro_id = u AND currency = 'CDF';
  b := coalesce(b, 0);
  IF NOT s.promo_live_enabled AND b < s.minimum_cdf THEN
    RETURN jsonb_build_object(
      'is_live', false, 'reason', 'insufficient_balance',
      'balance', b, 'minimum', s.minimum_cdf, 'missing', s.minimum_cdf - b
    );
  END IF;

  -- A serving Pro may remain online. is_in_service excludes them from dispatch.
  UPDATE public.pro_profiles
  SET is_live = true, active_currency = 'CDF',
      current_lat = p_lat, current_lng = p_lng,
      location = st_setsrid(st_makepoint(p_lng, p_lat), 4326)::extensions.geography,
      heartbeat_at = now(), updated_at = now()
  WHERE id = u;
  RETURN jsonb_build_object(
    'is_live', true, 'balance', b, 'minimum', s.minimum_cdf,
    'promo_active', s.promo_live_enabled
  );
END;
$$
;
CREATE OR REPLACE FUNCTION app_private.release_pro(p_pro uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, app_private, pg_temp
AS $$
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
        AND (s.promo_live_enabled OR coalesce((
          SELECT w.balance FROM public.wallet_accounts w
          WHERE w.pro_id = p.id AND w.currency = 'CDF'
        ), 0) >= s.minimum_cdf),
      updated_at = now()
  FROM public.profiles a CROSS JOIN public.app_settings s
  WHERE p.id = p_pro AND a.id = p.id;
END;
$$
;
CREATE OR REPLACE FUNCTION public.quote_candidates(
  p_client uuid,
  p_service public.service_type,
  p_travel public.travel_option,
  p_currency public.currency_code,
  p_lat float8,
  p_lng float8,
  p_salon uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, extensions, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_client AND role = 'client'
      AND NOT is_suspended AND deleted_at IS NULL
  ) THEN RAISE EXCEPTION 'Compte client requis.'; END IF;

  IF p_currency <> 'CDF' THEN RAISE EXCEPTION 'Les prix sont uniquement en CDF.'; END IF;
  IF p_lat NOT BETWEEN -5 AND -3 OR p_lng NOT BETWEEN 14 AND 17 THEN
    RAISE EXCEPTION 'Indiquez une position dans la zone de Kinshasa.';
  END IF;

  RETURN coalesce((
    SELECT jsonb_agg(to_jsonb(candidate))
    FROM (
      SELECT p.id, ps.base_price,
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
      LEFT JOIN public.wallet_accounts w
        ON w.pro_id = p.id AND w.currency = p_currency
      CROSS JOIN public.app_settings cfg
      LEFT JOIN public.salons salon ON salon.pro_id = p.id AND salon.is_active
      LEFT JOIN LATERAL (
        SELECT round(avg(rv.rating)::numeric, 2) AS rating, count(*) AS review_count
        FROM public.reviews rv
        WHERE rv.pro_id = p.id AND rv.status = 'published'
      ) r ON true
      WHERE p.is_live AND NOT p.is_in_service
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
      LIMIT 6
    ) candidate
  ), '[]'::jsonb);
END;
$$
;
CREATE OR REPLACE FUNCTION app_private.advance_dispatch(p_order uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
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
    UPDATE public.orders SET status = 'cancelled',
      cancel_reason = 'Aucun professionnel n’a accepté la demande dans le délai imparti.',
      cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers SET status = 'cancelled'
    WHERE order_id = p_order AND status IN ('queued', 'offered');
    PERFORM app_private.order_event(p_order, 'cancelled', 'Aucun professionnel n’a accepté dans le délai imparti.');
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
    AND p.is_live AND NOT p.is_in_service
    AND p.verification_status = 'approved'
    AND NOT a.is_suspended AND a.deleted_at IS NULL
    AND p.heartbeat_at > now() - make_interval(secs => s.presence_seconds)
    AND (s.promo_live_enabled OR coalesce(w.balance, 0) >= s.minimum_cdf)
  ORDER BY d.rank
  LIMIT 1;

  IF NOT FOUND THEN
    UPDATE public.orders SET status = 'cancelled', cancel_reason = 'Aucun professionnel disponible.', cancelled_at = now()
    WHERE id = p_order;
    UPDATE public.dispatch_offers SET status = 'cancelled'
    WHERE order_id = p_order AND status = 'queued';
    PERFORM app_private.order_event(p_order, 'cancelled', 'Aucun professionnel disponible.');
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
$$
;
CREATE OR REPLACE FUNCTION public.respond_offer(p_offer uuid, p_accept boolean)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, app_private, pg_temp
AS $$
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
     OR (NOT s.promo_live_enabled AND coalesce(b, 0) < s.minimum_cdf) THEN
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
    'Votre demande a été acceptée. Consultez le suivi.', 'order', o.id
  );
  RETURN o.id;
END;
$$
;
CREATE OR REPLACE FUNCTION public.dispatch_tick()
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, app_private, pg_temp
AS $$
DECLARE o record;
BEGIN
  UPDATE public.pro_profiles p
  SET is_live = false, updated_at = now()
  FROM public.app_settings s
  WHERE p.is_live AND (
    p.heartbeat_at IS NULL
    OR p.heartbeat_at <= now() - make_interval(secs => s.presence_seconds)
    OR p.verification_status <> 'approved'
    OR EXISTS (
      SELECT 1 FROM public.profiles a
      WHERE a.id = p.id AND (a.is_suspended OR a.deleted_at IS NOT NULL)
    )
    OR (NOT s.promo_live_enabled AND coalesce((
      SELECT w.balance FROM public.wallet_accounts w
      WHERE w.pro_id = p.id AND w.currency = 'CDF'
    ), 0) < s.minimum_cdf)
  );

  FOR o IN
    SELECT id FROM public.orders
    WHERE status = 'pending' ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED
  LOOP
    PERFORM app_private.advance_dispatch(o.id);
  END LOOP;
END;
$$
;
CREATE OR REPLACE FUNCTION public.discover_salons(p_service public.service_type, p_currency public.currency_code)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, app_private, pg_temp
AS $$
BEGIN
  PERFORM app_private.active_user();
  RETURN coalesce((
    SELECT jsonb_agg(to_jsonb(t)) FROM (
      SELECT salon.*, a.full_name, a.avatar_path, ps.base_price, ps.currency,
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
      CROSS JOIN public.app_settings cfg
      WHERE salon.is_active AND p.verification_status = 'approved'
        AND NOT a.is_suspended AND a.deleted_at IS NULL
        AND ps.is_active AND ps.service_type = p_service AND ps.currency = p_currency
      LIMIT 100
    ) t
  ), '[]'::jsonb);
END;
$$
;
CREATE OR REPLACE FUNCTION public.get_active_pros()
RETURNS TABLE(id uuid, display_name text, commune text, avatar_url text, avg_rating numeric, service_type text)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT DISTINCT ON (p.id)
    p.id,
    coalesce(nullif(trim(pr.full_name), ''), 'Artisan'),
    'Kinshasa'::text,
    coalesce(pr.avatar_path, ''),
    coalesce(round((SELECT avg(r.rating)::numeric FROM public.reviews r
      WHERE r.pro_id = p.id AND r.status = 'published'), 1), 0::numeric),
    coalesce(ps.service_type::text, '')
  FROM public.pro_profiles p
  JOIN public.profiles pr ON pr.id = p.id
  LEFT JOIN public.pro_services ps ON ps.pro_id = p.id AND ps.is_active
  CROSS JOIN public.app_settings cfg
  WHERE p.is_live AND NOT p.is_in_service
    AND p.verification_status = 'approved'
    AND pr.is_suspended = false AND pr.deleted_at IS NULL
    AND p.heartbeat_at > now() - make_interval(secs => cfg.presence_seconds)
  ORDER BY p.id, ps.service_type
  LIMIT 20;
$$
;
-- Poll FlexPay as a callback fallback. Only transactions created after this
-- rollout are automatically reconciled, so old pending payments are left for
-- an explicit support/user check. The cron credential is stored in Vault.
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions
;
DO $migration$
DECLARE
  existing_job bigint;
BEGIN
  IF EXISTS (
       SELECT 1 FROM vault.decrypted_secrets
       WHERE name = 'erea_supabase_url'
     )
     AND EXISTS (
       SELECT 1 FROM vault.decrypted_secrets
       WHERE name = 'erea_recharge_cron_secret'
     ) THEN
    FOR existing_job IN
      SELECT jobid FROM cron.job
      WHERE jobname = 'erea-reconcile-pending-recharges'
    LOOP
      PERFORM cron.unschedule(existing_job);
    END LOOP;

    PERFORM cron.schedule(
      'erea-reconcile-pending-recharges',
      '*/5 * * * *',
      $cron$
        SELECT net.http_post(
          url := (
            SELECT decrypted_secret FROM vault.decrypted_secrets
            WHERE name = 'erea_supabase_url'
          ) || '/functions/v1/reconcile-pending-recharges',
          headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'x-erea-recharge-secret', (
              SELECT decrypted_secret FROM vault.decrypted_secrets
              WHERE name = 'erea_recharge_cron_secret'
            )
          ),
          body := '{}'::jsonb,
          timeout_milliseconds := 20000
        ) AS request_id;
      $cron$
    );
  END IF;
END;
$migration$;
