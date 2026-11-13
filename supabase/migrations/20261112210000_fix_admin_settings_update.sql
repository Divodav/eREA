-- Correction de `admin_action` : la mise à jour de `app_settings` n'avait pas de
-- clause WHERE. Sur Supabase, l'extension pg_safeupdate refuse les UPDATE sans
-- WHERE (code 21000), ce qui rendait toute publication de paramètres impossible.
--
-- Vérifié en recette le 12/11/2026 : `admin_action('settings', …)` renvoyait
-- « UPDATE requires a WHERE clause ». Le reste de la fonction est inchangé.

create or replace function public.admin_action(p_action text,p_target uuid default null,p_data jsonb default '{}',p_reason text default null) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare amount numeric; cur currency_code; b numeric; next_settings app_settings; old_settings jsonb; target_role text; previous jsonb;
begin
 if p_action in ('approve_kyc','reject_kyc','suspend','reactivate','assign_dispute','resolve_dispute','moderate_review') then perform app_private.require_admin('support');
 elsif p_action='adjust_wallet' then perform app_private.require_admin('finance');
 else perform app_private.require_admin('super_admin'); end if;
 if p_action in ('reject_kyc','suspend','adjust_wallet','resolve_dispute','moderate_review','settings','membership') and length(trim(coalesce(p_reason,'')))<3 then raise exception 'Une justification est obligatoire.'; end if;
 if p_action in ('approve_kyc','reject_kyc') then
  perform 1 from pro_profiles where id=p_target and verification_status='pending' for update;
  if not found then raise exception 'Ce dossier ne nécessite plus de décision.'; end if;
  if p_action='approve_kyc' and (select count(*) from pro_documents where pro_id=p_target)<>3 then raise exception 'Dossier incomplet.'; end if;
  update pro_profiles set verification_status=case when p_action='approve_kyc' then 'approved' else 'rejected' end,verification_reason=p_reason,is_live=false where id=p_target;
  perform app_private.notify(p_target,case when p_action='approve_kyc' then 'Compte validé' else 'Documents à corriger' end,coalesce(p_reason,'Vous pouvez maintenant recharger votre wallet et passer en Live.'),'kyc',p_target);
 elsif p_action in ('suspend','reactivate') then
  if p_target=auth.uid() or exists(select 1 from admin_memberships where user_id=p_target and is_active) then raise exception 'La gestion de ce compte passe par les rôles administrateurs.'; end if;
  update profiles set is_suspended=p_action='suspend',suspension_reason=case when p_action='suspend' then p_reason end where id=p_target;
  if not found then raise exception 'Compte introuvable.'; end if;
  if p_action='suspend' then update pro_profiles set is_live=false where id=p_target; end if;
  perform app_private.notify(p_target,case when p_action='suspend' then 'Compte suspendu' else 'Compte réactivé' end,coalesce(p_reason,'Votre accès a été rétabli.'),'profile',p_target);
 elsif p_action='adjust_wallet' then
  amount:=(p_data->>'amount')::numeric; cur:=(p_data->>'currency')::currency_code;
  if amount is null or amount=0 or abs(amount)>10000000 or nullif(p_data->>'idempotency_key','') is null then raise exception 'Montant ou référence invalide.'; end if;
  perform 1 from pro_profiles where id=p_target for update;
  b:=app_private.post_wallet(p_target,cur,amount,'admin_adjustment','admin:'||(p_data->>'idempotency_key'),null,p_reason);
  if b<(select case when cur='USD' then minimum_usd else minimum_cdf end from app_settings) then update pro_profiles set is_live=false where id=p_target and active_currency=cur; end if;
 elsif p_action='assign_dispute' then
  update disputes set assigned_to=auth.uid(),status='in_progress' where id=p_target and status in ('open','in_progress');
  if not found then raise exception 'Litige introuvable ou clos.'; end if;
 elsif p_action='resolve_dispute' then
  update disputes set resolution=p_reason,status=case when p_data->>'decision'='reject' then 'rejected' else 'resolved' end,resolved_at=now() where id=p_target and status in ('open','in_progress');
  if not found then raise exception 'Litige introuvable ou clos.'; end if;
  insert into notifications(user_id,title,body,target,target_id) select distinct unnest(array[o.client_id,o.pro_id]),'Litige clôturé',p_reason,'dispute',p_target from disputes d join orders o on o.id=d.order_id where d.id=p_target and o.pro_id is not null;
 elsif p_action='moderate_review' then
  if p_data->>'status' not in ('published','hidden') then raise exception 'Statut invalide.'; end if;
  update reviews set status=p_data->>'status' where id=p_target;
  if not found then raise exception 'Avis introuvable.'; end if;
 elsif p_action='settings' then
  select to_jsonb(s) into old_settings from app_settings s for update;
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in ('commission_rate','minimum_usd','minimum_cdf','km_usd','km_cdf','penalty_usd','penalty_cdf','night_multiplier','night_start','night_end','radius_km','offer_seconds','search_seconds','grace_seconds','presence_seconds','support_phone','maintenance_message')) then raise exception 'Paramètre inconnu.'; end if;
  next_settings:=jsonb_populate_record(null::app_settings,old_settings||p_data);
  update app_settings set commission_rate=next_settings.commission_rate,minimum_usd=next_settings.minimum_usd,minimum_cdf=next_settings.minimum_cdf,km_usd=next_settings.km_usd,km_cdf=next_settings.km_cdf,penalty_usd=next_settings.penalty_usd,penalty_cdf=next_settings.penalty_cdf,night_multiplier=next_settings.night_multiplier,night_start=next_settings.night_start,night_end=next_settings.night_end,radius_km=next_settings.radius_km,offer_seconds=next_settings.offer_seconds,search_seconds=next_settings.search_seconds,grace_seconds=next_settings.grace_seconds,presence_seconds=next_settings.presence_seconds,support_phone=next_settings.support_phone,maintenance_message=next_settings.maintenance_message,updated_at=now() where id;
  p_data:=jsonb_build_object('before',old_settings,'after',to_jsonb(next_settings));
 elsif p_action='membership' then
  target_role:=p_data->>'admin_role';
  if p_target=auth.uid() then raise exception 'Vous ne pouvez pas modifier votre propre rôle.'; end if;
  if target_role not in ('super_admin','support','finance','read_only') then raise exception 'Rôle invalide.'; end if;
  if not exists(select 1 from profiles where id=p_target) then raise exception 'Le titulaire doit d’abord créer son compte.'; end if;
  select to_jsonb(m) into previous from admin_memberships m where user_id=p_target;
  update profiles set role='admin' where id=p_target;
  insert into admin_memberships(user_id,admin_role,is_active) values(p_target,target_role,coalesce((p_data->>'is_active')::boolean,true)) on conflict(user_id) do update set admin_role=excluded.admin_role,is_active=excluded.is_active;
  update pro_profiles set is_live=false where id=p_target;
  p_data:=jsonb_build_object('before',previous,'after',p_data);
 else raise exception 'Action inconnue.'; end if;
 perform app_private.audit(p_action,p_target,p_reason,p_data);
 return jsonb_build_object('ok',true,'balance',b);
end $$;
