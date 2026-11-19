-- Migration: CDF only display + période promotionnelle Live
-- Les wallets gardent USD+CDF en base (historique préservé).
-- La période promo permet aux pros de passer en Live sans minimum de wallet.

-- 1. Ajouter promo_live_enabled à app_settings
ALTER TABLE public.app_settings
  ADD COLUMN IF NOT EXISTS promo_live_enabled boolean NOT NULL DEFAULT false;

UPDATE public.app_settings
SET updated_at = now()
WHERE id = true;

-- 2. Remplacer set_live : bypasse le check balance quand promo_live_enabled = true
CREATE OR REPLACE FUNCTION public.set_live(
  p_live     boolean,
  p_currency public.currency_code DEFAULT NULL,
  p_lat      float8 DEFAULT NULL,
  p_lng      float8 DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions, pg_temp
AS $$
DECLARE
  u       uuid    := app_private.active_user();
  p       pro_profiles;
  s       app_settings;
  b       numeric;
  minimum numeric;
BEGIN
  SELECT * INTO p FROM pro_profiles WHERE id = u FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Compte professionnel requis.';
  END IF;

  p_currency := COALESCE(p_currency, p.active_currency);

  IF p.is_in_service AND p_currency <> p.active_currency THEN
    RAISE EXCEPTION 'Terminez votre prestation avant de changer de devise.';
  END IF;

  -- Passer hors ligne : toujours autorisé
  IF NOT p_live THEN
    UPDATE pro_profiles
    SET is_live = false, active_currency = p_currency
    WHERE id = u;
    RETURN jsonb_build_object('is_live', false);
  END IF;

  -- Vérifications communes pour passer en ligne
  IF p.verification_status <> 'approved' THEN
    RAISE EXCEPTION 'Votre identité doit être validée avant de passer en Live.';
  END IF;
  IF p.is_in_service THEN
    RAISE EXCEPTION 'Une prestation est déjà en cours.';
  END IF;
  IF p_lat IS NULL OR p_lng IS NULL
     OR p_lat NOT BETWEEN -5 AND -3
     OR p_lng NOT BETWEEN 14 AND 17 THEN
    RAISE EXCEPTION 'Activez votre position dans la zone de Kinshasa.';
  END IF;

  SELECT * INTO s FROM app_settings;
  minimum := CASE WHEN p_currency = 'USD' THEN s.minimum_usd ELSE s.minimum_cdf END;
  SELECT balance INTO b FROM wallet_accounts WHERE pro_id = u AND currency = p_currency;
  b := COALESCE(b, 0);

  -- Check balance : bypassé si période promotionnelle active
  IF NOT s.promo_live_enabled AND b < minimum THEN
    RETURN jsonb_build_object(
      'is_live',  false,
      'reason',   'insufficient_balance',
      'balance',  b,
      'minimum',  minimum,
      'missing',  minimum - b
    );
  END IF;

  UPDATE pro_profiles
  SET is_live         = true,
      active_currency = p_currency,
      current_lat     = p_lat,
      current_lng     = p_lng,
      location        = st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
      heartbeat_at    = now(),
      updated_at      = now()
  WHERE id = u;

  RETURN jsonb_build_object(
    'is_live',      true,
    'balance',      b,
    'minimum',      minimum,
    'promo_active', s.promo_live_enabled
  );
END $$;

-- 3. Remplacer admin_action : ajouter l'action 'promo_live' (super_admin uniquement)
CREATE OR REPLACE FUNCTION public.admin_action(
  p_action text,
  p_target uuid    DEFAULT NULL,
  p_data   jsonb   DEFAULT '{}',
  p_reason text    DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  amount        numeric;
  cur           currency_code;
  b             numeric;
  next_settings app_settings;
  old_settings  jsonb;
  target_role   text;
  previous      jsonb;
BEGIN
  -- Contrôle d'accès
  IF p_action IN ('approve_kyc','reject_kyc','suspend','reactivate','assign_dispute','resolve_dispute','moderate_review') THEN
    PERFORM app_private.require_admin('support');
  ELSIF p_action = 'adjust_wallet' THEN
    PERFORM app_private.require_admin('finance');
  ELSE
    PERFORM app_private.require_admin('super_admin');
  END IF;

  -- Justification obligatoire pour certaines actions
  IF p_action IN ('reject_kyc','suspend','adjust_wallet','resolve_dispute','moderate_review','settings','membership')
     AND length(trim(coalesce(p_reason,''))) < 3 THEN
    RAISE EXCEPTION 'Une justification est obligatoire.';
  END IF;

  IF p_action IN ('approve_kyc','reject_kyc') THEN
    PERFORM 1 FROM pro_profiles WHERE id = p_target AND verification_status = 'pending' FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ce dossier ne nécessite plus de décision.'; END IF;
    IF p_action = 'approve_kyc' AND (SELECT count(*) FROM pro_documents WHERE pro_id = p_target) <> 3 THEN
      RAISE EXCEPTION 'Dossier incomplet.';
    END IF;
    UPDATE pro_profiles
    SET verification_status = CASE WHEN p_action = 'approve_kyc' THEN 'approved' ELSE 'rejected' END,
        verification_reason = p_reason,
        is_live = false
    WHERE id = p_target;
    PERFORM app_private.notify(
      p_target,
      CASE WHEN p_action = 'approve_kyc' THEN 'Compte validé' ELSE 'Documents à corriger' END,
      coalesce(p_reason, 'Vous pouvez maintenant recharger votre wallet et passer en Live.'),
      'kyc', p_target
    );

  ELSIF p_action IN ('suspend','reactivate') THEN
    IF p_target = auth.uid() OR EXISTS(SELECT 1 FROM admin_memberships WHERE user_id = p_target AND is_active) THEN
      RAISE EXCEPTION 'La gestion de ce compte passe par les rôles administrateurs.';
    END IF;
    UPDATE profiles
    SET is_suspended = (p_action = 'suspend'),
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

  ELSIF p_action = 'adjust_wallet' THEN
    amount := (p_data->>'amount')::numeric;
    cur    := (p_data->>'currency')::currency_code;
    IF amount IS NULL OR amount = 0 OR abs(amount) > 10000000
       OR nullif(p_data->>'idempotency_key','') IS NULL THEN
      RAISE EXCEPTION 'Montant ou référence invalide.';
    END IF;
    PERFORM 1 FROM pro_profiles WHERE id = p_target FOR UPDATE;
    b := app_private.post_wallet(p_target, cur, amount, 'admin_adjustment',
         'admin:' || (p_data->>'idempotency_key'), null, p_reason);
    -- Passer hors ligne si solde insuffisant ET pas de promo active
    IF b < (SELECT CASE WHEN cur='USD' THEN minimum_usd ELSE minimum_cdf END FROM app_settings)
       AND NOT (SELECT promo_live_enabled FROM app_settings) THEN
      UPDATE pro_profiles SET is_live = false WHERE id = p_target AND active_currency = cur;
    END IF;

  ELSIF p_action = 'assign_dispute' THEN
    UPDATE disputes SET assigned_to = auth.uid(), status = 'in_progress'
    WHERE id = p_target AND status IN ('open','in_progress');
    IF NOT FOUND THEN RAISE EXCEPTION 'Litige introuvable ou clos.'; END IF;

  ELSIF p_action = 'resolve_dispute' THEN
    UPDATE disputes
    SET resolution = p_reason,
        status = CASE WHEN p_data->>'decision' = 'reject' THEN 'rejected' ELSE 'resolved' END,
        resolved_at = now()
    WHERE id = p_target AND status IN ('open','in_progress');
    IF NOT FOUND THEN RAISE EXCEPTION 'Litige introuvable ou clos.'; END IF;
    INSERT INTO notifications(user_id, title, body, target, target_id)
    SELECT DISTINCT unnest(array[o.client_id, o.pro_id]),
           'Litige clôturé', p_reason, 'dispute', p_target
    FROM disputes d
    JOIN orders o ON o.id = d.order_id
    WHERE d.id = p_target AND o.pro_id IS NOT NULL;

  ELSIF p_action = 'moderate_review' THEN
    IF p_data->>'status' NOT IN ('published','hidden') THEN RAISE EXCEPTION 'Statut invalide.'; END IF;
    UPDATE reviews SET status = p_data->>'status' WHERE id = p_target;
    IF NOT FOUND THEN RAISE EXCEPTION 'Avis introuvable.'; END IF;

  ELSIF p_action = 'settings' THEN
    SELECT to_jsonb(s) INTO old_settings FROM app_settings s FOR UPDATE;
    IF EXISTS(
      SELECT 1 FROM jsonb_object_keys(p_data) k
      WHERE k NOT IN ('commission_rate','minimum_usd','minimum_cdf','km_usd','km_cdf',
                      'penalty_usd','penalty_cdf','night_multiplier','night_start','night_end',
                      'radius_km','offer_seconds','search_seconds','grace_seconds',
                      'presence_seconds','support_phone','maintenance_message')
    ) THEN RAISE EXCEPTION 'Paramètre inconnu.'; END IF;
    next_settings := jsonb_populate_record(null::app_settings, old_settings || p_data);
    UPDATE app_settings SET
      commission_rate     = next_settings.commission_rate,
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

  ELSIF p_action = 'promo_live' THEN
    -- Réservé super_admin (vérifié plus haut)
    -- p_data attendu : {"enabled": true} ou {"enabled": false}
    IF p_data->>'enabled' IS NULL THEN
      RAISE EXCEPTION 'Le champ "enabled" (true/false) est requis.';
    END IF;
    SELECT to_jsonb(s) INTO old_settings FROM app_settings s FOR UPDATE;
    UPDATE app_settings
    SET promo_live_enabled = (p_data->>'enabled')::boolean,
        updated_at         = now();
    p_data := jsonb_build_object(
      'before', jsonb_build_object('promo_live_enabled', (old_settings->>'promo_live_enabled')::boolean),
      'after',  jsonb_build_object('promo_live_enabled', (p_data->>'enabled')::boolean)
    );

  ELSIF p_action = 'membership' THEN
    target_role := p_data->>'admin_role';
    IF p_target = auth.uid() THEN RAISE EXCEPTION 'Vous ne pouvez pas modifier votre propre rôle.'; END IF;
    IF target_role NOT IN ('super_admin','support','finance','read_only') THEN RAISE EXCEPTION 'Rôle invalide.'; END IF;
    IF NOT EXISTS(SELECT 1 FROM profiles WHERE id = p_target) THEN
      RAISE EXCEPTION 'Le titulaire doit d''abord créer son compte.';
    END IF;
    SELECT to_jsonb(m) INTO previous FROM admin_memberships m WHERE user_id = p_target;
    UPDATE profiles SET role = 'admin' WHERE id = p_target;
    INSERT INTO admin_memberships(user_id, admin_role, is_active)
    VALUES (p_target, target_role, coalesce((p_data->>'is_active')::boolean, true))
    ON CONFLICT(user_id) DO UPDATE
    SET admin_role = excluded.admin_role, is_active = excluded.is_active;
    UPDATE pro_profiles SET is_live = false WHERE id = p_target;
    p_data := jsonb_build_object('before', previous, 'after', p_data);

  ELSE
    RAISE EXCEPTION 'Action inconnue.';
  END IF;

  PERFORM app_private.audit(p_action, p_target, p_reason, p_data);
  RETURN jsonb_build_object('ok', true, 'balance', b);
END $$;
