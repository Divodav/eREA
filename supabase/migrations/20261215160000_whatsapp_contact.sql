-- Appel WhatsApp entre client et pro.
--   * Numéro WhatsApp (+243) obligatoire pour tous les comptes : save_profile
--     refuse un numéro vide, et un client sans numéro ne peut pas commander.
--   * À l'acceptation, le client est invité à appeler son pro sur WhatsApp.
--   * Le numéro de l'autre partie reste visible 24 h après la prestation,
--     puis il est masqué (jamais avant acceptation, ni après annulation).

begin;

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
    'Votre professionnel a accepté. Appelez-le sur WhatsApp pour vous coordonner.', 'order', o.id
  );
  RETURN o.id;
END;
$function$;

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
  changed := p.full_name <> trim(p_name) or (p_avatar is not null and p_avatar is distinct from p.avatar_path);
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

create or replace function public.order_contact(p_order uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  u uuid := app_private.active_user();
  o orders;
begin
  -- Le numéro WhatsApp de l'autre partie n'est visible qu'après
  -- l'acceptation, pendant la prestation, et 24 h après sa fin (objet
  -- oublié, réclamation). Jamais avant l'acceptation ni après annulation.
  select * into o from orders
   where id = p_order and u in (client_id, pro_id)
     and (status in ('accepted', 'in_progress')
          or (status = 'completed'
              and coalesce(completed_at, now()) > now() - interval '24 hours'));
  if not found then
    raise exception 'Contact indisponible pour cette commande.' using errcode = '42501';
  end if;
  return (
    select jsonb_build_object('id', id, 'full_name', full_name,
             'phone_number', phone_number, 'avatar_path', avatar_path)
      from profiles
     where id = case when u = o.client_id then o.pro_id else o.client_id end
  );
end;
$function$;

commit;
