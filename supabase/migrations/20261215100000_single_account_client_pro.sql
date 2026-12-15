-- Un seul compte pour eREA Client et eREA Pro (plan : docs/13).
--
-- La capacité pro reste portée par pro_profiles ; profiles.role est conservé
-- ('pro' pour tout compte qui a un profil pro, 'client' sinon, 'admin'
-- inchangé) pour rester compatible avec les versions des apps déjà installées.
-- Un compte pro peut désormais aussi commander.
--
-- Règles :
--   * un compte ne reçoit jamais sa propre commande (contrainte + dispatch) ;
--   * pas de commande pendant une activité pro (en ligne ou en mission) ;
--   * pas de passage en ligne pendant une commande client ;
--   * un client existant peut devenir pro sans perdre son historique ;
--   * notifications et jetons push sont routés vers la bonne application.

begin;

-- 1. Jamais la même personne des deux côtés d'une commande.
alter table public.orders
  add constraint orders_pro_is_not_client
  check (pro_id is null or pro_id <> client_id);

-- 2. Routage des notifications par application.
alter table public.notifications
  add column if not exists audience text
  check (audience in ('client', 'pro'));
alter table public.device_tokens
  add column if not exists app text
  check (app in ('client', 'pro'));
grant select (audience) on public.notifications to authenticated;

create or replace function app_private.notification_audience(
  p_recipient uuid, p_target text, p_target_id uuid
) returns text
language sql stable security definer
set search_path = public, pg_temp
as $$
  select case
    when p_target in ('offer', 'kyc', 'recharge', 'reviews') then 'pro'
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

create or replace function app_private.notify(
  recipient uuid, title text, body text,
  target text default null, target_id uuid default null
) returns void
language sql security definer
set search_path = public, pg_temp
as $$
  insert into notifications(user_id, title, body, target, target_id, audience)
  select recipient, title, body, target, target_id,
         app_private.notification_audience(recipient, target, target_id)
  where recipient is not null
$$;

CREATE OR REPLACE FUNCTION app_private.dispatch_notification_push()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'app_private', 'vault', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  push_url text;
  push_secret text;
  http_schema text;
  request_id bigint;
  payload jsonb;
BEGIN
  BEGIN
    SELECT decrypted_secret INTO push_url
    FROM vault.decrypted_secrets
    WHERE name = 'erea_fcm_push_url'
    LIMIT 1;

    SELECT decrypted_secret INTO push_secret
    FROM vault.decrypted_secrets
    WHERE name = 'erea_fcm_push_secret'
    LIMIT 1;

    IF push_url IS NULL OR push_secret IS NULL THEN
      RETURN NEW;
    END IF;

    SELECT n.nspname INTO http_schema
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    JOIN pg_depend d
      ON d.classid = 'pg_proc'::regclass::oid
     AND d.objid = p.oid
     AND d.refclassid = 'pg_extension'::regclass::oid
     AND d.deptype = 'e'
    JOIN pg_extension e ON e.oid = d.refobjid AND e.extname = 'pg_net'
    WHERE p.proname = 'http_post'
      AND p.pronargs = 5
      AND p.proargtypes[0] = 'text'::regtype::oid
      AND p.proargtypes[1] = 'jsonb'::regtype::oid
      AND p.proargtypes[2] = 'jsonb'::regtype::oid
      AND p.proargtypes[3] = 'jsonb'::regtype::oid
      AND p.proargtypes[4] = 'integer'::regtype::oid
    ORDER BY n.nspname
    LIMIT 1;

    IF http_schema IS NULL THEN
      RETURN NEW;
    END IF;

    payload := jsonb_build_object(
      'type', 'INSERT',
      'table', 'notifications',
      'schema', 'public',
      'record', jsonb_build_object(
        'id', NEW.id,
        'user_id', NEW.user_id,
        'title', NEW.title,
        'body', NEW.body,
        'target', NEW.target,
        'target_id', NEW.target_id,
        'audience', NEW.audience,
        'created_at', NEW.created_at
      )
    );

    EXECUTE format(
      'SELECT %I.http_post($1, $2, ''{}''::jsonb, $3, $4)',
      http_schema
    ) INTO request_id USING
      push_url,
      payload,
      jsonb_build_object(
        'Content-Type', 'application/json',
        'x-erea-push-secret', push_secret
      ),
      5000;
  EXCEPTION WHEN OTHERS THEN
    -- Push delivery is best effort; keep the in-app notification and the
    -- business transaction (KYC decision, suspension, etc.) intact.
    RAISE WARNING 'FCM push enqueue failed (SQLSTATE %): %', SQLSTATE, SQLERRM;
  END;

  RETURN NEW;
END;
$function$;

-- Historique : les comptes étaient jusqu'ici liés à une seule application.
update public.notifications n
   set audience = coalesce(
     app_private.notification_audience(n.user_id, n.target, n.target_id),
     case p.role when 'pro' then 'pro' when 'client' then 'client' end)
  from public.profiles p
 where p.id = n.user_id and n.audience is null;
update public.device_tokens t
   set app = case p.role when 'pro' then 'pro' when 'client' then 'client' end
  from public.profiles p
 where p.id = t.user_id and t.app is null;

drop function if exists public.save_device_token(text, text);
create function public.save_device_token(
  p_token text, p_platform text, p_app text default null
) returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if p_token is null or length(p_token) not between 20 and 4096 then
    raise exception 'Jeton invalide.';
  end if;
  if p_platform is null or p_platform not in ('android', 'ios') then
    raise exception 'Plateforme invalide.';
  end if;
  if p_app is not null and p_app not in ('client', 'pro') then
    raise exception 'Application invalide.';
  end if;

  insert into public.device_tokens(token, user_id, platform, app)
  values (p_token, app_private.active_user(), p_platform, p_app)
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        app = coalesce(excluded.app, public.device_tokens.app),
        updated_at = now();
end;
$$;
revoke all on function public.save_device_token(text, text, text) from public, anon, authenticated;
grant execute on function public.save_device_token(text, text, text) to authenticated, service_role;

-- 3. Commandes et disponibilité.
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

CREATE OR REPLACE FUNCTION public.confirm_order(p_quote uuid)
 RETURNS orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  q order_quotes;
  o orders;
  c jsonb;
  n integer := 0;
begin
  perform 1 from profiles where id = u for update;
  -- Compte unique : pas de commande pendant une activité pro.
  if exists(
    select 1 from pro_profiles where id = u and (is_live or is_in_service)
  ) then
    raise exception 'Passez hors ligne dans eREA Pro avant de commander.';
  end if;
  select * into q from order_quotes where id = p_quote and client_id = u for update;
  if not found then raise exception 'Estimation introuvable.'; end if;

  select * into o from orders where quote_id = p_quote;
  if found then return o; end if;
  if q.expires_at <= now() then
    raise exception 'Votre estimation a expiré. Recalculez le prix avant de confirmer.';
  end if;

  insert into orders(
    quote_id,client_id,service_type,travel_option,currency,base_price,
    distance_km,travel_price,night_surcharge,estimated_price,commission_rate,
    commission_amount,settings_snapshot,salon_id,search_expires_at
  )
  values(
    q.id,u,q.service_type,q.travel_option,q.currency,q.base_price,q.distance_km,
    q.travel_price,q.night_surcharge,q.total,q.commission_rate,q.commission_amount,
    q.settings_snapshot,q.salon_id,
    now()+make_interval(secs=>(q.settings_snapshot->>'search_seconds')::int)
  )
  returning * into o;

  insert into order_locations(order_id,origin_lat,origin_lng,address,landmark)
  values(o.id,q.origin_lat,q.origin_lng,q.address,q.landmark);

  for c in select value from jsonb_array_elements(q.candidates)
           where (value->>'id')::uuid <> u loop
    n := n + 1;
    insert into dispatch_offers(
      order_id,pro_id,rank,service_type,travel_option,currency,amount,
      commission_rate,commission_amount,distance_km,approximate_lat,approximate_lng
    )
    values(
      o.id,(c->>'id')::uuid,n,o.service_type,o.travel_option,o.currency,
      o.estimated_price,o.commission_rate,o.commission_amount,
      (c->>'distance_km')::numeric,round(q.origin_lat::numeric,2),
      round(q.origin_lng::numeric,2)
    );
  end loop;

  perform app_private.order_event(o.id,'pending');
  perform app_private.advance_dispatch(o.id);
  select * into o from orders where id = o.id;
  return o;
end;
$function$;

CREATE OR REPLACE FUNCTION public.set_live(p_live boolean, p_currency currency_code DEFAULT NULL::currency_code, p_lat double precision DEFAULT NULL::double precision, p_lng double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  p public.pro_profiles;
  threshold numeric;
  current_balance numeric;
  promo_enabled boolean;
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

  select minimum_cdf, promo_live_enabled
    into threshold, promo_enabled
    from public.app_settings
   where id = true;
  select balance into current_balance
    from public.wallet_accounts
   where pro_id = u and currency = 'CDF'
   for update;
  if not coalesce(promo_enabled, false)
     and coalesce(current_balance, 0) < coalesce(threshold, 5000) then
    return jsonb_build_object(
      'is_live', false,
      'reason', 'insufficient_balance',
      'balance', coalesce(current_balance, 0),
      'minimum', coalesce(threshold, 5000),
      'missing', coalesce(threshold, 5000) - coalesce(current_balance, 0),
      'promo_active', false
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
    'minimum', coalesce(threshold, 5000),
    'promo_active', coalesce(promo_enabled, false)
  );
end;
$function$;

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
    'Votre demande a été acceptée. Consultez le suivi.', 'order', o.id
  );
  RETURN o.id;
END;
$function$;

-- 4. Un client existant peut devenir pro sans perdre son historique.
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
  if length(trim(p_name)) not between 2 and 120 or p_phone !~ '^\+243[0-9]{9}$' then
    raise exception 'Vérifiez votre nom et votre numéro +243.';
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

-- 5. Vocabulaire neutre dans l'app Pro (docs/12) : la notification de KYC
--    validé ne parle plus de wallet ni de recharge.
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
  IF p_action IN ('reject_kyc','suspend','adjust_wallet','resolve_dispute','moderate_review','settings','membership')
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

  ELSE
    RAISE EXCEPTION 'Action inconnue.';
  END IF;

  PERFORM app_private.audit(p_action, p_target, p_reason, p_data);
  RETURN jsonb_build_object('ok', true, 'balance', b);
END $function$;
update public.notifications
   set body = 'Votre compte est validé. Vous pouvez maintenant passer en ligne.'
 where target = 'kyc'
   and body = 'Vous pouvez maintenant recharger votre wallet et passer en Live.';

commit;
