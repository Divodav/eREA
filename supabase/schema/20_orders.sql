create function app_private.post_wallet(p_pro uuid,p_currency currency_code,p_amount numeric,p_type text,p_key text,p_order uuid default null,p_reason text default null) returns numeric language plpgsql security definer set search_path=public,pg_temp as $$
declare b numeric; previous wallet_transactions;
begin
 perform 1 from wallet_accounts where pro_id=p_pro and currency=p_currency for update;
 if not found then raise exception 'Portefeuille introuvable.'; end if;
 select * into previous from wallet_transactions where idempotency_key=p_key;
 if found then
  if previous.pro_id<>p_pro or previous.currency<>p_currency or previous.amount<>p_amount then raise exception 'Clé de transaction déjà utilisée.'; end if;
  return previous.balance_after;
 end if;
 update wallet_accounts set balance=balance+p_amount,updated_at=now() where pro_id=p_pro and currency=p_currency returning balance into b;
 insert into wallet_transactions(pro_id,currency,amount,transaction_type,idempotency_key,order_id,balance_after,justification) values(p_pro,p_currency,p_amount,p_type,p_key,p_order,b,p_reason);
 return b;
end $$;
create function app_private.release_pro(p_pro uuid) returns void language plpgsql security definer set search_path=public,pg_temp as $$
begin
 update pro_profiles p set is_in_service=false,is_live=(p.verification_status='approved'
  and p.heartbeat_at>now()-make_interval(secs=>s.presence_seconds)
  and not a.is_suspended and a.deleted_at is null
  and w.balance>=case when p.active_currency='USD' then s.minimum_usd else s.minimum_cdf end)
 from profiles a,wallet_accounts w,app_settings s where p.id=p_pro and a.id=p.id and w.pro_id=p.id and w.currency=p.active_currency;
end $$;
create function app_private.order_event(p_order uuid,p_status order_status,p_detail text default null) returns void language sql security definer set search_path=public,pg_temp as $$
 insert into order_events(order_id,status,actor_id,detail) values(p_order,p_status,auth.uid(),p_detail)
$$;

-- Only the server Edge Function may obtain exact candidate coordinates to call Google Routes.
create function public.quote_candidates(p_client uuid,p_service service_type,p_travel travel_option,p_currency currency_code,p_lat float8,p_lng float8,p_salon uuid default null) returns jsonb language plpgsql security definer set search_path=public,extensions,pg_temp as $$
begin
 if not exists(select 1 from profiles where id=p_client and role='client' and not is_suspended and deleted_at is null) then raise exception 'Compte client requis.'; end if;
 if p_lat not between -5 and -3 or p_lng not between 14 and 17 then raise exception 'Indiquez une position dans la zone de Kinshasa.'; end if;
 return coalesce((select jsonb_agg(to_jsonb(c)) from (
 select p.id,ps.base_price,p.current_lat as lat,p.current_lng as lng,s.id as salon_id,s.name as salon_name,s.lat as salon_lat,s.lng as salon_lng,
 st_distance(p.location,st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography)/1000 as straight_km
 from pro_profiles p join profiles a on a.id=p.id join pro_services ps on ps.pro_id=p.id
 join wallet_accounts w on w.pro_id=p.id and w.currency=p_currency cross join app_settings cfg
 left join salons s on s.pro_id=p.id and s.is_active
 where p.is_live and not p.is_in_service and p.verification_status='approved' and not a.is_suspended and a.deleted_at is null
 and ps.is_active and ps.service_type=p_service and ps.currency=p_currency and p.active_currency=p_currency
 and p.heartbeat_at>now()-make_interval(secs=>cfg.presence_seconds)
 and w.balance>=case when p_currency='USD' then cfg.minimum_usd else cfg.minimum_cdf end
 and st_dwithin(p.location,st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography,cfg.radius_km*1000)
 and (p_travel='pro_moves' or s.id=p_salon)
 order by p.location <-> st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography,p.system_score desc limit 6
 ) c),'[]'::jsonb);
end $$;

create function public.store_quote(p_client uuid,p_service service_type,p_travel travel_option,p_currency currency_code,p_lat float8,p_lng float8,p_address text,p_landmark text,p_routes jsonb,p_salon uuid default null) returns public.order_quotes language plpgsql security definer set search_path=public,pg_temp as $$
declare cfg app_settings; candidate jsonb; candidates jsonb:='[]'; route jsonb; q order_quotes; base numeric; km numeric; fee numeric; surcharge numeric; total numeric; is_night boolean; h integer; rate numeric;
begin
 select * into cfg from app_settings;
 if length(trim(p_address)) not between 3 and 300 or length(p_landmark)>500 then raise exception 'Vérifiez votre adresse et vos indications.'; end if;
 if jsonb_typeof(p_routes)<>'array' or jsonb_array_length(p_routes)=0 then raise exception 'Aucun prestataire disponible.'; end if;
 candidate:=p_routes->0; base:=(candidate->>'base_price')::numeric;
 km:=case when p_travel='client_moves' then 0 else (candidate->>'distance_km')::numeric end;
 if km<0 or km>150 then raise exception 'Distance routière invalide.'; end if;
 -- Every invited pro explicitly accepts the same locked price and has the same base tariff.
 for route in select value from jsonb_array_elements(p_routes) loop
  if (route->>'base_price')::numeric=base and (route->>'distance_km')::numeric<=km+0.05 then candidates:=candidates||jsonb_build_array(route); end if;
 end loop;
 h:=extract(hour from now() at time zone 'Africa/Kinshasa');
 is_night:=case when cfg.night_start>cfg.night_end then h>=cfg.night_start or h<cfg.night_end else h>=cfg.night_start and h<cfg.night_end end;
 rate:=case when p_currency='USD' then cfg.km_usd else cfg.km_cdf end;
 fee:=round(km*rate,case when p_currency='CDF' then 0 else 2 end);
 surcharge:=case when is_night then round(fee*(cfg.night_multiplier-1),case when p_currency='CDF' then 0 else 2 end) else 0 end;
 total:=base+fee+surcharge;
 insert into order_quotes(client_id,service_type,travel_option,currency,base_price,distance_km,travel_price,night_surcharge,total,commission_rate,commission_amount,settings_snapshot,candidates,origin_lat,origin_lng,address,landmark,salon_id)
 values(p_client,p_service,p_travel,p_currency,base,km,fee,surcharge,total,cfg.commission_rate,round(total*cfg.commission_rate,case when p_currency='CDF' then 0 else 2 end),to_jsonb(cfg),candidates,p_lat,p_lng,trim(p_address),p_landmark,p_salon) returning * into q;
 return q;
end $$;

create function app_private.advance_dispatch(p_order uuid) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare o orders; offer dispatch_offers;
begin
 select * into o from orders where id=p_order for update;
 if o.status<>'pending' then return; end if;
 update dispatch_offers set status='expired' where order_id=p_order and status='offered' and expires_at<=now();
 if o.search_expires_at<=now() then
  update orders set status='cancelled',cancel_reason='Aucun prestataire disponible',cancelled_at=now() where id=p_order;
  update dispatch_offers set status='cancelled' where order_id=p_order and status in ('queued','offered');
  perform app_private.order_event(p_order,'cancelled','Recherche expirée'); return;
 end if;
 if exists(select 1 from dispatch_offers where order_id=p_order and status='offered') then return; end if;
 select d.* into offer from dispatch_offers d join pro_profiles p on p.id=d.pro_id join profiles a on a.id=p.id
 join wallet_accounts w on w.pro_id=p.id and w.currency=o.currency cross join app_settings s
 where d.order_id=p_order and d.status='queued' and p.is_live and not p.is_in_service and p.verification_status='approved'
 and not a.is_suspended and a.deleted_at is null and p.heartbeat_at>now()-make_interval(secs=>s.presence_seconds)
 and w.balance>=case when o.currency='USD' then s.minimum_usd else s.minimum_cdf end order by d.rank limit 1;
 if not found then
  update orders set status='cancelled',cancel_reason='Aucun prestataire disponible',cancelled_at=now() where id=p_order;
  update dispatch_offers set status='cancelled' where order_id=p_order and status='queued';
  perform app_private.order_event(p_order,'cancelled','Aucun prestataire disponible'); return;
 end if;
 update dispatch_offers set status='offered',offered_at=now(),expires_at=least(o.search_expires_at,now()+make_interval(secs=>(o.settings_snapshot->>'offer_seconds')::int)) where id=offer.id;
 perform app_private.notify(offer.pro_id,'Nouvelle demande','Une demande proche de vous attend votre réponse.','offer',offer.id);
end $$;
create function public.confirm_order(p_quote uuid) returns public.orders language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); q order_quotes; o orders; c jsonb; n integer:=0;
begin
 perform 1 from profiles where id=u for update;
 select * into q from order_quotes where id=p_quote and client_id=u for update;
 if not found then raise exception 'Estimation introuvable.'; end if;
 select * into o from orders where quote_id=p_quote;
 if found then return o; end if;
 if q.expires_at<=now() then raise exception 'Votre estimation a expiré. Recalculez le prix avant de confirmer.'; end if;
 insert into orders(quote_id,client_id,service_type,travel_option,currency,base_price,distance_km,travel_price,night_surcharge,estimated_price,commission_rate,commission_amount,settings_snapshot,salon_id,search_expires_at)
 values(q.id,u,q.service_type,q.travel_option,q.currency,q.base_price,q.distance_km,q.travel_price,q.night_surcharge,q.total,q.commission_rate,q.commission_amount,q.settings_snapshot,q.salon_id,now()+make_interval(secs=>(q.settings_snapshot->>'search_seconds')::int)) returning * into o;
 insert into order_locations(order_id,origin_lat,origin_lng,address,landmark) values(o.id,q.origin_lat,q.origin_lng,q.address,q.landmark);
 for c in select value from jsonb_array_elements(q.candidates) loop
  n:=n+1;
  insert into dispatch_offers(order_id,pro_id,rank,service_type,travel_option,currency,amount,commission_rate,commission_amount,distance_km,approximate_lat,approximate_lng)
  values(o.id,(c->>'id')::uuid,n,o.service_type,o.travel_option,o.currency,o.estimated_price,o.commission_rate,o.commission_amount,(c->>'distance_km')::numeric,round(q.origin_lat::numeric,2),round(q.origin_lng::numeric,2));
 end loop;
 perform app_private.order_event(o.id,'pending');
 perform app_private.advance_dispatch(o.id);
 select * into o from orders where id=o.id;
 return o;
end $$;
create function public.refresh_order(p_order uuid) returns public.orders language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and (client_id=u or pro_id=u);
 if not found then raise exception 'Commande introuvable.' using errcode='42501'; end if;
 perform app_private.advance_dispatch(p_order);
 select * into o from orders where id=p_order;
 return o;
end $$;
create function public.respond_offer(p_offer uuid,p_accept boolean) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); d dispatch_offers; o orders; p pro_profiles; s app_settings; b numeric;
begin
 select * into d from dispatch_offers where id=p_offer and pro_id=u;
 if not found then raise exception 'Demande introuvable.'; end if;
 select * into o from orders where id=d.order_id for update;
 select * into d from dispatch_offers where id=p_offer for update;
 if d.status='accepted' and o.pro_id=u then return o.id; end if;
 if o.status<>'pending' or d.status<>'offered' or d.expires_at<=now() then raise exception 'Cette demande n’est plus disponible.'; end if;
 if not p_accept then update dispatch_offers set status='declined' where id=p_offer; perform app_private.advance_dispatch(o.id); return null; end if;
 select * into p from pro_profiles where id=u for update;
 select * into s from app_settings;
 select balance into b from wallet_accounts where pro_id=u and currency=o.currency for update;
 if not p.is_live or p.is_in_service or p.verification_status<>'approved' or p.heartbeat_at<now()-make_interval(secs=>s.presence_seconds) or b<(case when o.currency='USD' then s.minimum_usd else s.minimum_cdf end) then raise exception 'Votre disponibilité ou votre solde a changé.'; end if;
 update orders set pro_id=u,status='accepted',accepted_at=now() where id=o.id;
 update pro_profiles set is_live=false,is_in_service=true where id=u;
 update dispatch_offers set status=case when id=p_offer then 'accepted' else 'cancelled' end where order_id=o.id and status in ('offered','queued');
 update order_locations set pro_lat=p.current_lat,pro_lng=p.current_lng,pro_updated_at=p.heartbeat_at where order_id=o.id;
 perform app_private.order_event(o.id,'accepted');
 perform app_private.notify(o.client_id,'Prestataire trouvé','Votre demande a été acceptée. Consultez le suivi.','order',o.id);
 return o.id;
end $$;
create function public.progress_order(p_order uuid,p_action text) returns public.orders language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and pro_id=u for update;
 if not found then raise exception 'Prestation introuvable.'; end if;
 if p_action='arrive' and o.status='accepted' then
  update orders set arrived_at=coalesce(arrived_at,now()) where id=o.id;
  if o.arrived_at is null then perform app_private.notify(o.client_id,'Votre prestataire est arrivé','Vous pouvez commencer la prestation.','order',o.id); end if;
 elsif p_action='start' and o.status='accepted' then
  update orders set status='in_progress',started_at=now() where id=o.id;
  perform app_private.order_event(o.id,'in_progress');
 elsif p_action='complete' and o.status='in_progress' then
  perform 1 from pro_profiles where id=u for update;
  if o.commission_amount>0 then perform app_private.post_wallet(u,o.currency,-o.commission_amount,'commission_deduction','commission:'||o.id,o.id,'Commission de prestation'); end if;
  update orders set status='completed',completed_at=now() where id=o.id;
  perform app_private.release_pro(u);
  perform app_private.order_event(o.id,'completed');
  perform app_private.notify(o.client_id,'Prestation terminée','Réglez '||o.estimated_price||' '||o.currency||' en espèces au prestataire.','order',o.id);
 elsif (p_action='complete' and o.status='completed') or (p_action='start' and o.status='in_progress') then return o;
 else raise exception 'Cette action ne correspond pas à l’état de la prestation.';
 end if;
 select * into o from orders where id=p_order; return o;
end $$;
create function public.cancel_order(p_order uuid,p_reason text default '') returns public.orders language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); o orders; penalty numeric:=0;
begin
 select * into o from orders where id=p_order and (client_id=u or pro_id=u) for update;
 if not found then raise exception 'Commande introuvable.'; end if;
 if o.status='cancelled' then return o; end if;
 if o.status not in ('pending','accepted') then raise exception 'La prestation a commencé. Contactez le support.'; end if;
 if u=o.pro_id then
  if length(trim(p_reason))<3 then raise exception 'Indiquez le motif de votre annulation.'; end if;
  perform 1 from pro_profiles where id=u for update;
  if now()>o.accepted_at+make_interval(secs=>(o.settings_snapshot->>'grace_seconds')::int) then
   penalty:=(o.settings_snapshot->>case when o.currency='USD' then 'penalty_usd' else 'penalty_cdf' end)::numeric;
   if penalty>0 then perform app_private.post_wallet(u,o.currency,-penalty,'penalty','cancel:'||o.id,o.id,p_reason); end if;
   update pro_profiles set system_score=greatest(0,system_score-5) where id=u;
  end if;
 end if;
 update orders set status='cancelled',cancelled_at=now(),cancelled_by=u,cancel_reason=left(p_reason,500),penalty_amount=penalty where id=o.id;
 update dispatch_offers set status='cancelled' where order_id=o.id and status in ('queued','offered');
 if o.pro_id is not null then perform app_private.release_pro(o.pro_id); end if;
 perform app_private.order_event(o.id,'cancelled',p_reason);
 perform app_private.notify(case when u=o.client_id then o.pro_id else o.client_id end,'Commande annulée',coalesce(nullif(p_reason,''),'La commande a été annulée.'),'order',o.id);
 select * into o from orders where id=p_order; return o;
end $$;
create function public.submit_review(p_order uuid,p_rating integer,p_comment text default '',p_tags text[] default '{}') returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); o orders;
begin
 select * into o from orders where id=p_order and client_id=u and status='completed';
 if not found then raise exception 'Vous pouvez noter uniquement une prestation terminée.'; end if;
 insert into reviews(order_id,client_id,pro_id,rating,comment,tags) values(o.id,u,o.pro_id,p_rating,p_comment,p_tags);
 perform app_private.notify(o.pro_id,'Nouvel avis','Vous avez reçu un avis sur votre prestation.','reviews',o.id);
end $$;
