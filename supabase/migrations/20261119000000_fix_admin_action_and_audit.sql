-- =============================================================================
-- Fix 1 : admin_action — ajout promo_live_enabled dans le whitelist settings
--         + fix adjust_wallet (min CDF seulement)
-- Fix 2 : admin_access — robustesse si aal absent du JWT
-- Fix 3 : Edge Function CORS — handled in _shared/server.ts (redéploiement)
-- =============================================================================

-- Remplace la fonction admin_action avec les corrections
CREATE OR REPLACE FUNCTION public.admin_action(
  p_action text,
  p_target uuid DEFAULT NULL,
  p_data   jsonb DEFAULT '{}',
  p_reason text  DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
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
      coalesce(p_reason, 'Vous pouvez maintenant recharger votre wallet et passer en Live.'),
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
    UPDATE app_settings
       SET promo_live_enabled = coalesce((p_data->>'enabled')::boolean, false),
           updated_at         = now();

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
END $$;

-- Corrige admin_access pour robustesse si claim 'aal' absent
CREATE OR REPLACE FUNCTION public.admin_access() RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT m.admin_role
    FROM admin_memberships m
    JOIN profiles p ON p.id = m.user_id
   WHERE m.user_id    = auth.uid()
     AND m.is_active
     AND p.role       = 'admin'
     AND NOT p.is_suspended
     AND p.deleted_at IS NULL
     AND coalesce(auth.jwt()->>'aal', 'aal1') = 'aal2'
$$;
