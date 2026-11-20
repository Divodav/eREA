-- Let launch-promo professionals accept requests without the normal wallet minimum.
CREATE OR REPLACE FUNCTION public.respond_offer(p_offer uuid, p_accept boolean)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

  IF NOT p.is_live
     OR p.is_in_service
     OR p.verification_status <> 'approved'
     OR p.heartbeat_at < now() - make_interval(secs => s.presence_seconds)
     OR p.active_currency IS DISTINCT FROM o.currency
     OR (NOT s.promo_live_enabled AND coalesce(b, 0) < s.minimum_cdf) THEN
    RAISE EXCEPTION 'Votre disponibilité ou votre solde a changé.';
  END IF;

  UPDATE public.orders SET pro_id = u, status = 'accepted', accepted_at = now() WHERE id = o.id;
  UPDATE public.pro_profiles SET is_live = false, is_in_service = true WHERE id = u;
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
$function$;
