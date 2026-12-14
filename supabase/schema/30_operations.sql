create function public.create_dispute(p_order uuid,p_reason text,p_description text,p_attachments text[] default '{}') returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); result uuid; path text;
begin
 if not exists(select 1 from orders where id=p_order and (client_id=u or pro_id=u)) then raise exception 'Commande introuvable.'; end if;
 if length(trim(p_reason))<3 or cardinality(p_attachments)>5 then raise exception 'Motif ou pièces jointes invalides.'; end if;
 foreach path in array p_attachments loop
  if split_part(path,'/',1)<>u::text then raise exception 'Pièce jointe invalide.'; end if;
 end loop;
 insert into disputes(order_id,author_id,reason,description,attachments) values(p_order,u,p_reason,p_description,p_attachments) returning id into result;
 return result;
end $$;
create function public.add_dispute_message(p_dispute uuid,p_body text,p_internal boolean default false) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user();
begin
 if p_internal then perform app_private.require_admin('support');
 elsif not exists(select 1 from disputes d join orders o on o.id=d.order_id where d.id=p_dispute and u in (o.client_id,o.pro_id)) then perform app_private.require_admin('support'); end if;
 insert into dispute_messages(dispute_id,author_id,body,is_internal) values(p_dispute,u,p_body,p_internal);
end $$;

create function public.order_contact(p_order uuid) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and u in (client_id,pro_id) and status in ('accepted','in_progress','completed');
 if not found then raise exception 'Contact indisponible avant acceptation.' using errcode='42501'; end if;
 return (select jsonb_build_object('id',id,'full_name',full_name,'phone_number',phone_number,'avatar_path',avatar_path) from profiles where id=case when u=o.client_id then o.pro_id else o.client_id end);
end $$;
create function public.discover_salons(p_service service_type,p_currency currency_code) returns jsonb language plpgsql stable security definer set search_path=public,pg_temp as $$
begin
 perform app_private.active_user();
 return coalesce((select jsonb_agg(to_jsonb(t)) from (
 select s.*,a.full_name,a.avatar_path,ps.base_price,ps.currency,
 (select round(avg(r.rating),1) from reviews r where r.pro_id=p.id and r.status='published') rating,
 (select count(*) from reviews r where r.pro_id=p.id and r.status='published') review_count,
 coalesce(p.is_live and not p.is_in_service and p.heartbeat_at is not null and p.heartbeat_at>now()-make_interval(secs=>(select presence_seconds from app_settings)),false) as available
 from salons s join pro_profiles p on p.id=s.pro_id join profiles a on a.id=p.id
 join pro_services ps on ps.pro_id=p.id
 where s.is_active and p.verification_status='approved' and not a.is_suspended and a.deleted_at is null
 and ps.is_active and ps.service_type=p_service and ps.currency=p_currency limit 100
 ) t),'[]'::jsonb);
end $$;

create or replace function public.get_active_pros()
returns table(id uuid,display_name text,commune text,avatar_url text,avg_rating numeric,service_type text)
language sql security definer stable set search_path=public,pg_temp as $$
 select distinct on (p.id)
  p.id,coalesce(nullif(trim(pr.full_name),''),'Artisan'),'Kinshasa'::text,
  coalesce(pr.avatar_path,''),
  coalesce(round((select avg(r.rating)::numeric from reviews r where r.pro_id=p.id and r.status='published'),1),0::numeric),
  coalesce(ps.service_type::text,'')
 from pro_profiles p
 join profiles pr on pr.id=p.id
 left join pro_services ps on ps.pro_id=p.id and ps.is_active
 cross join app_settings cfg
 where p.is_live and not p.is_in_service and p.verification_status='approved'
  and pr.is_suspended=false and pr.deleted_at is null
  and p.heartbeat_at>now()-make_interval(secs=>cfg.presence_seconds)
 order by p.id,ps.service_type
 limit 20;
$$;

create function public.admin_action(p_action text,p_target uuid default null,p_data jsonb default '{}',p_reason text default null) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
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
  if cur<>'CDF' then raise exception 'Les ajustements wallet sont enregistrés en CDF.'; end if;
  if b<(select minimum_cdf from app_settings) then update pro_profiles set is_live=false where id=p_target and active_currency=cur; end if;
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
  if exists(select 1 from jsonb_object_keys(p_data) k where k not in ('commission_rate','minimum_cdf','km_cdf','penalty_cdf','night_multiplier','night_start','night_end','radius_km','offer_seconds','search_seconds','grace_seconds','presence_seconds','support_phone','maintenance_message')) then raise exception 'Paramètre inconnu.'; end if;
  next_settings:=jsonb_populate_record(null::app_settings,old_settings||p_data);
  update app_settings set commission_rate=next_settings.commission_rate,minimum_cdf=next_settings.minimum_cdf,km_cdf=next_settings.km_cdf,penalty_cdf=next_settings.penalty_cdf,night_multiplier=next_settings.night_multiplier,night_start=next_settings.night_start,night_end=next_settings.night_end,radius_km=next_settings.radius_km,offer_seconds=next_settings.offer_seconds,search_seconds=next_settings.search_seconds,grace_seconds=next_settings.grace_seconds,presence_seconds=next_settings.presence_seconds,support_phone=next_settings.support_phone,maintenance_message=next_settings.maintenance_message,updated_at=now() where id=true;
  p_data:=jsonb_build_object('before',old_settings,'after',to_jsonb(next_settings));
 elsif p_action='promo_live' then
  if p_data->>'enabled' is null then raise exception 'Le champ enabled est requis.'; end if;
  select to_jsonb(s) into old_settings from app_settings s for update;
  update app_settings set promo_live_enabled=(p_data->>'enabled')::boolean,updated_at=now() where id=true;
  p_data:=jsonb_build_object(
   'before',jsonb_build_object('promo_live_enabled',(old_settings->>'promo_live_enabled')::boolean),
   'after',jsonb_build_object('promo_live_enabled',(p_data->>'enabled')::boolean)
  );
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

create function public.authorize_recharge_retry(
 p_id uuid,p_confirmation text,p_reason text
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare r recharge_requests; before_state jsonb; retry_message text:='Le support a vérifié le paiement précédent. Vous pouvez lancer une nouvelle recharge.';
begin
 perform app_private.require_admin('finance');
 if p_confirmation is null or p_confirmation not in ('provider_failed','not_charged') then
  raise exception 'La vérification du paiement est obligatoire.';
 end if;
 if length(trim(coalesce(p_reason,'')))<12 then
  raise exception 'Précisez la vérification effectuée auprès de Flexpaie ou de l’opérateur.';
 end if;
 select * into r from public.recharge_requests where id=p_id for update;
 if not found then raise exception 'Recharge introuvable.'; end if;
 if r.currency<>'CDF' then raise exception 'Cette recharge antérieure doit être traitée par le support.'; end if;
 if r.status not in ('pending','unknown') then raise exception 'Cette recharge n’est plus en attente; aucune reprise n’est nécessaire.'; end if;
 before_state:=jsonb_build_object('status',r.status,'reference',r.reference,'flexpaie_reference',r.flexpaie_reference,'amount',r.amount,'currency',r.currency);
 update public.recharge_requests set status='failed',message=retry_message,updated_at=now() where id=p_id returning * into r;
 perform app_private.audit('authorize_recharge_retry',p_id,trim(p_reason),jsonb_build_object(
  'confirmation',p_confirmation,'before',before_state,
  'after',jsonb_build_object('status',r.status,'reference',r.reference)
 ));
 perform app_private.notify(r.pro_id,'Nouvelle tentative autorisée','Après vérification de votre recharge précédente, vous pouvez en lancer une nouvelle.','recharge',r.id);
 return jsonb_build_object('ok',true,'status',r.status,'recharge_id',r.id);
end $$;

create function public.admin_dashboard(p_days integer default 7) returns jsonb language plpgsql stable security definer set search_path=public,pg_temp as $$
begin
 perform app_private.require_admin('read');
 return jsonb_build_object(
  'completed',(select count(*) from orders where status='completed' and completed_at>now()-make_interval(days=>least(greatest(p_days,1),365))),
  'live',(select count(*) from pro_profiles where is_live and heartbeat_at>now()-interval '2 minutes'),
  'pros',(select count(*) from pro_profiles),
  'pending_kyc',(select count(*) from pro_profiles where verification_status='pending'),
  'open_disputes',(select count(*) from disputes where status in ('open','in_progress')),
  'finance',case when public.admin_access() in ('super_admin','finance') then coalesce((select jsonb_agg(to_jsonb(t)) from (select currency,-coalesce(sum(amount) filter(where transaction_type='commission_deduction'),0) as commissions,coalesce(sum(amount) filter(where transaction_type='recharge'),0) as recharges,-coalesce(sum(amount) filter(where transaction_type='penalty'),0) as penalties from wallet_transactions where created_at>now()-make_interval(days=>least(greatest(p_days,1),365)) group by currency) t),'[]') else '[]'::jsonb end,
  'daily',coalesce((select jsonb_agg(to_jsonb(t)) from (select (created_at at time zone 'Africa/Kinshasa')::date as day,count(*) as total,count(*) filter(where status='completed') as completed from orders where created_at>now()-make_interval(days=>least(greatest(p_days,1),365)) group by 1 order by 1) t),'[]'),
  'services',coalesce((select jsonb_agg(to_jsonb(t)) from (select service_type,count(*) as total from orders where created_at>now()-make_interval(days=>least(greatest(p_days,1),365)) group by 1) t),'[]')
 );
end $$;

create function public.begin_recharge(p_pro uuid,p_amount numeric,p_currency currency_code,p_phone text,p_operator text,p_key uuid) returns public.recharge_requests language plpgsql security definer set search_path=public,pg_temp as $$
declare r recharge_requests;
begin
 perform 1 from pro_profiles p join profiles a on a.id=p.id where p.id=p_pro and not a.is_suspended and a.deleted_at is null for update of p;
 if not found then raise exception 'Compte professionnel indisponible.'; end if;
 select * into r from recharge_requests where idempotency_key=p_key;
 if found then
  if r.pro_id<>p_pro or r.amount<>p_amount or r.currency<>p_currency or r.phone<>p_phone or r.operator<>p_operator then raise exception 'Référence de recharge déjà utilisée.'; end if;
  return r;
 end if;
 if (select count(*) from recharge_requests where pro_id=p_pro and created_at>now()-interval '1 minute')>=3 then
  raise exception 'Trop de tentatives rapprochées. Attendez une minute avant de réessayer.';
 end if;
 insert into recharge_requests(pro_id,idempotency_key,amount,currency,phone,operator,reference)
 values(p_pro,p_key,p_amount,p_currency,p_phone,p_operator,'EREA_'||replace(p_key::text,'-','')) returning * into r;
 return r;
end $$;
create function public.settle_recharge(p_id uuid,p_reference text,p_amount numeric,p_currency currency_code,p_order_number text,p_status text,p_event_key text,p_payload jsonb) returns public.recharge_requests language plpgsql security definer set search_path=public,pg_temp as $$
declare r recharge_requests;
begin
 select * into r from recharge_requests where id=p_id for update;
 if not found then raise exception 'Recharge introuvable.'; end if;
 if r.reference<>p_reference or r.amount<>p_amount or r.currency<>p_currency or (r.flexpaie_reference is not null and r.flexpaie_reference<>p_order_number) or length(coalesce(p_order_number,''))=0 then raise exception 'Les données du paiement ne correspondent pas à la recharge.'; end if;
 insert into payment_events(recharge_id,event_key,payload) values(r.id,p_event_key,p_payload) on conflict(event_key) do nothing;
 if r.status='success' then return r; end if;
 if p_status='success' then
  perform app_private.post_wallet(r.pro_id,r.currency,r.amount,'recharge','recharge:'||r.id,null,'Recharge Flexpaie '||p_order_number);
  update recharge_requests set status='success',flexpaie_reference=p_order_number,updated_at=now(),message='Recharge réussie' where id=r.id;
  perform app_private.notify(r.pro_id,'Recharge réussie',r.amount||' '||r.currency||' ajoutés à votre wallet.','recharge',r.id);
 elsif p_status='failed' then
  update recharge_requests set status='failed',flexpaie_reference=p_order_number,updated_at=now(),message='Paiement non abouti' where id=r.id;
 else update recharge_requests set flexpaie_reference=p_order_number,updated_at=now() where id=r.id;
 end if;
 select * into r from recharge_requests where id=p_id; return r;
end $$;
create function public.claim_recharge(p_id uuid) returns boolean language plpgsql security definer set search_path=public,pg_temp as $$
begin
 update recharge_requests set initiated_at=now() where id=p_id and initiated_at is null and status='pending';
 return found;
end $$;
create function public.dispatch_tick() returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare o record;
begin
 update pro_profiles p set is_live=false,updated_at=now()
 from app_settings s
 where p.is_live and (
  p.heartbeat_at is null
  or p.heartbeat_at<=now()-make_interval(secs=>s.presence_seconds)
  or p.verification_status<>'approved'
  or exists(select 1 from profiles a where a.id=p.id and (a.is_suspended or a.deleted_at is not null))
  or (not s.promo_live_enabled and coalesce((select w.balance from wallet_accounts w where w.pro_id=p.id and w.currency='CDF'),0)<s.minimum_cdf)
 );
 for o in select id from orders where status='pending' order by created_at limit 100 for update skip locked loop perform app_private.advance_dispatch(o.id); end loop;
end $$;
