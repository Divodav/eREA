-- Compare a wider nearby pool by road distance before dispatching.
-- This reduces misses caused by straight-line proximity across Kinshasa's
-- river/road network while keeping the Routes matrix bounded to 20 elements.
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
      LIMIT 20
    ) candidate
  ), '[]'::jsonb);
END;
$$;
