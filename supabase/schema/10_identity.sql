create function app_private.active_user() returns uuid language plpgsql stable security definer set search_path=public,pg_temp as $$
begin
 if auth.uid() is null or not exists(select 1 from profiles where id=auth.uid() and not is_suspended and deleted_at is null) then
  raise exception 'Session invalide ou compte suspendu.' using errcode='42501';
 end if;
 return auth.uid();
end $$;
create function public.admin_access() returns text language sql stable security definer set search_path=public,pg_temp as $$
 select m.admin_role from admin_memberships m join profiles p on p.id=m.user_id
 where m.user_id=auth.uid() and m.is_active and p.role='admin' and not p.is_suspended
 and p.deleted_at is null and auth.jwt()->>'aal'='aal2'
$$;
create function app_private.require_admin(capability text) returns void language plpgsql stable security definer set search_path=public,pg_temp as $$
declare r text:=public.admin_access();
begin
 if r is null or not (r='super_admin' or capability='read' or (r='support' and capability='support') or (r='finance' and capability='finance')) then
  raise exception 'Accès administrateur refusé. Vérifiez votre rôle et le code de sécurité.' using errcode='42501';
 end if;
end $$;
create function app_private.audit(action text,target uuid,reason text,details jsonb default '{}') returns void language sql security definer set search_path=public,pg_temp as $$
 insert into admin_audit_log(actor_id,action,target_id,justification,details) values(auth.uid(),action,target,reason,details)
$$;
create function app_private.notify(recipient uuid,title text,body text,target text default null,target_id uuid default null) returns void language sql security definer set search_path=public,pg_temp as $$
 insert into notifications(user_id,title,body,target,target_id) select recipient,title,body,target,target_id where recipient is not null
$$;
create function app_private.auth_created() returns trigger language plpgsql security definer set search_path=public,pg_temp as $$
declare
 r user_role:=case when coalesce(new.raw_user_meta_data->>'app_role',new.raw_user_meta_data->>'requested_role',new.raw_user_meta_data->>'role')='pro' then 'pro'::user_role else 'client'::user_role end;
 p text:=nullif(trim(coalesce(new.raw_user_meta_data->>'phone_number',new.phone,'')),'');
 n text:=left(trim(coalesce(nullif(new.raw_user_meta_data->>'full_name',''),nullif(new.raw_user_meta_data->>'name',''),nullif(new.raw_user_meta_data->>'user_name',''),split_part(coalesce(new.email,'Utilisateur eREA'),'@',1),'Utilisateur eREA')),120);
begin
 if length(n) < 2 then n := 'Utilisateur eREA'; end if;
 if p is not null and p !~ '^\+243[0-9]{9}$' then
  p := null;
 end if;
 if p is not null and exists(select 1 from public.profiles where phone_number=p and id<>new.id) then
  raise exception 'phone_already_exists: Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.' using errcode='23505';
 end if;
 insert into public.profiles(id,role,full_name,phone_number) values(new.id,r,n,p)
 on conflict(id) do update set full_name=coalesce(nullif(excluded.full_name,''),public.profiles.full_name),phone_number=coalesce(excluded.phone_number,public.profiles.phone_number);
 if r='pro' then
  insert into public.pro_profiles(id) values(new.id) on conflict(id) do nothing;
  insert into public.wallet_accounts(pro_id,currency) values(new.id,'USD'),(new.id,'CDF') on conflict(pro_id,currency) do nothing;
 end if;
 return new;
end $$;
create trigger erea_auth_created after insert on auth.users for each row execute function app_private.auth_created();

create function public.check_phone_available(p_phone text) returns boolean language sql stable security definer set search_path=public,pg_temp as $$
 select not exists(select 1 from public.profiles where phone_number=trim(p_phone) and (auth.uid() is null or id<>auth.uid()));
$$;

create function public.save_profile(p_name text,p_phone text,p_avatar text default null,p_role text default null) returns public.profiles language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); p profiles; changed boolean;
begin
 if length(trim(p_name)) not between 2 and 120 or p_phone !~ '^\+243[0-9]{9}$' then raise exception 'Vérifiez votre nom et votre numéro +243.'; end if;
 if exists(select 1 from profiles where phone_number=p_phone and id<>u) then raise exception 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.'; end if;
 select * into p from profiles where id=u for update;
 changed:=p.full_name<>trim(p_name) or (p_avatar is not null and p_avatar is distinct from p.avatar_path);
 if p_role='pro' and p.role='client' then
  if exists(select 1 from orders where client_id=u) then raise exception 'Ce compte possède déjà une activité client.'; end if;
  update profiles set role='pro' where id=u;
  insert into pro_profiles(id) values(u) on conflict do nothing;
  insert into wallet_accounts(pro_id,currency) values(u,'USD'),(u,'CDF') on conflict do nothing;
 end if;
 if p_avatar is not null and split_part(p_avatar,'/',1)<>u::text then raise exception 'Photo invalide.'; end if;
 update profiles set full_name=trim(p_name),phone_number=p_phone,avatar_path=coalesce(p_avatar,avatar_path) where id=u returning * into p;
 if changed then update pro_profiles set verification_status=case when verification_status='approved' then 'pending' else verification_status end,is_live=false where id=u; end if;
 return p;
end $$;

create function public.save_avatar(p_avatar text) returns public.profiles language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); p public.profiles;
begin
 if p_avatar is null or length(trim(p_avatar))<3 or split_part(trim(p_avatar),'/',1)<>u::text then
  raise exception 'Photo invalide.' using errcode='22023';
 end if;
 update public.profiles set avatar_path=trim(p_avatar) where id=u returning * into p;
 return p;
end $$;
revoke all on function public.save_avatar(text) from public;
grant execute on function public.save_avatar(text) to authenticated;

create function public.save_services(p_services jsonb) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); item jsonb;
begin
 perform 1 from pro_profiles where id=u for update;
 if not found then raise exception 'Compte professionnel requis.'; end if;
 if exists(select 1 from orders where pro_id=u and status in ('accepted','in_progress')) then raise exception 'Modification impossible pendant une prestation.'; end if;
 if jsonb_typeof(p_services)<>'array' or jsonb_array_length(p_services) not between 1 and 6 then raise exception 'Choisissez au moins un service et son tarif.'; end if;
 update pro_services set is_active=false where pro_id=u;
 for item in select value from jsonb_array_elements(p_services) loop
  insert into pro_services(pro_id,service_type,currency,base_price) values(u,(item->>'service_type')::service_type,(item->>'currency')::currency_code,(item->>'base_price')::numeric)
  on conflict(pro_id,service_type,currency) do update set base_price=excluded.base_price,is_active=true;
 end loop;
end $$;
create function public.save_salon(p_salon jsonb) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user();
begin
 perform 1 from pro_profiles where id=u for update;
 if not found then raise exception 'Compte professionnel requis.'; end if;
 if exists(select 1 from orders where pro_id=u and status in ('accepted','in_progress')) then raise exception 'Modification impossible pendant une prestation.'; end if;
 if p_salon is null then update salons set is_active=false where pro_id=u; return; end if;
 insert into salons(pro_id,name,address,lat,lng,hours,share_opening,photos)
 values(u,p_salon->>'name',p_salon->>'address',(p_salon->>'lat')::float8,(p_salon->>'lng')::float8,coalesce(p_salon->'hours','{}'),coalesce((p_salon->>'share_opening')::boolean,false),array(select jsonb_array_elements_text(coalesce(p_salon->'photos','[]'))))
 on conflict(pro_id) do update set name=excluded.name,address=excluded.address,lat=excluded.lat,lng=excluded.lng,hours=excluded.hours,share_opening=excluded.share_opening,photos=excluded.photos,is_active=true;
end $$;
create function public.save_kyc_document(p_document_type text,p_kind text,p_path text) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user();
begin
 perform 1 from pro_profiles where id=u for update;
 if not found then raise exception 'Compte professionnel requis.'; end if;
 if exists(select 1 from orders where pro_id=u and status in ('accepted','in_progress')) then raise exception 'Terminez votre prestation avant de modifier votre identité.'; end if;
 if p_document_type not in ('voter_card','passport','national_id') or p_kind not in ('front','back','selfie') then raise exception 'Type de document invalide.'; end if;
 if split_part(p_path,'/',1)<>u::text or not exists(select 1 from storage.objects where bucket_id='kyc-documents' and name=p_path) then raise exception 'Document manquant ou invalide.'; end if;
 insert into pro_documents(pro_id,kind,object_path) values(u,p_kind,p_path) on conflict(pro_id,kind) do update set object_path=excluded.object_path,created_at=now();
 update pro_profiles set document_type=p_document_type,verification_status='draft',verification_reason=null,is_live=false where id=u;
end $$;
create function public.submit_kyc(p_document_type text,p_documents jsonb) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); item jsonb;
begin
 perform 1 from pro_profiles where id=u for update;
 if not found then raise exception 'Compte professionnel requis.'; end if;
 if exists(select 1 from orders where pro_id=u and status in ('accepted','in_progress')) then raise exception 'Terminez votre prestation avant de modifier votre identité.'; end if;
 if p_document_type not in ('voter_card','passport','national_id') then raise exception 'Type de pièce invalide.'; end if;
 if not exists(select 1 from profiles where id=u and avatar_path is not null and phone_number is not null and length(full_name)>1) then raise exception 'Complétez votre photo et votre profil.'; end if;
 if not exists(select 1 from pro_services where pro_id=u and is_active) then raise exception 'Ajoutez au moins un service.'; end if;
 if jsonb_array_length(p_documents)<>3 or (select count(distinct x->>'kind') from jsonb_array_elements(p_documents) x where x->>'kind' in ('front','back','selfie'))<>3 then raise exception 'Recto, verso et selfie sont requis.'; end if;
 for item in select value from jsonb_array_elements(p_documents) loop
  if split_part(item->>'object_path','/',1)<>u::text or not exists(select 1 from storage.objects where bucket_id='kyc-documents' and name=item->>'object_path') then raise exception 'Document manquant ou invalide.'; end if;
  insert into pro_documents(pro_id,kind,object_path) values(u,item->>'kind',item->>'object_path') on conflict(pro_id,kind) do update set object_path=excluded.object_path,created_at=now();
 end loop;
 update pro_profiles set document_type=p_document_type,verification_status='pending',verification_reason=null,is_live=false where id=u;
end $$;

create function public.set_live(p_live boolean,p_currency public.currency_code default null,p_lat float8 default null,p_lng float8 default null) returns jsonb language plpgsql security definer set search_path=public,extensions,pg_temp as $$
declare u uuid:=app_private.active_user(); p pro_profiles; s app_settings; b numeric; minimum numeric;
begin
 select * into p from pro_profiles where id=u for update;
 if not found then raise exception 'Compte professionnel requis.'; end if;
 p_currency:=coalesce(p_currency,p.active_currency);
 if p.is_in_service and p_currency<>p.active_currency then raise exception 'Terminez votre prestation avant de changer de devise.'; end if;
 if not p_live then update pro_profiles set is_live=false,active_currency=p_currency where id=u; return jsonb_build_object('is_live',false); end if;
 select * into s from app_settings;
 minimum:=case when p_currency='USD' then s.minimum_usd else s.minimum_cdf end;
 select balance into b from wallet_accounts where pro_id=u and currency=p_currency;
 if p.verification_status<>'approved' then raise exception 'Votre identité doit être validée avant de passer en Live.'; end if;
 if p.is_in_service then raise exception 'Une prestation est déjà en cours.'; end if;
 if b<minimum then return jsonb_build_object('is_live',false,'reason','insufficient_balance','balance',b,'minimum',minimum,'missing',minimum-b); end if;
 if p_lat is null or p_lng is null or p_lat not between -5 and -3 or p_lng not between 14 and 17 then raise exception 'Activez votre position dans la zone de Kinshasa.'; end if;
 update pro_profiles set is_live=true,active_currency=p_currency,current_lat=p_lat,current_lng=p_lng,location=st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography,heartbeat_at=now(),updated_at=now() where id=u;
 return jsonb_build_object('is_live',true,'balance',b,'minimum',minimum);
end $$;
create function public.heartbeat(p_lat float8,p_lng float8,p_share_client boolean default false) returns void language plpgsql security definer set search_path=public,extensions,pg_temp as $$
declare u uuid:=app_private.active_user();
begin
 if p_lat not between -90 and 90 or p_lng not between -180 and 180 then raise exception 'Position invalide.'; end if;
 update pro_profiles set current_lat=p_lat,current_lng=p_lng,location=st_setsrid(st_makepoint(p_lng,p_lat),4326)::geography,heartbeat_at=now(),updated_at=now() where id=u;
 update order_locations l set pro_lat=p_lat,pro_lng=p_lng,pro_updated_at=now() from orders o where o.id=l.order_id and o.pro_id=u and o.status in ('accepted','in_progress');
 update order_locations l set client_lat=case when p_share_client then p_lat end,client_lng=case when p_share_client then p_lng end,client_updated_at=now(),client_sharing=p_share_client from orders o where o.id=l.order_id and o.client_id=u and o.travel_option='client_moves' and o.status='accepted';
end $$;

create function public.mark_notifications_read(p_id uuid default null) returns void language sql security definer set search_path=public,pg_temp as $$
 update notifications set read_at=now() where user_id=auth.uid() and (p_id is null or id=p_id)
$$;
create function public.save_device_token(p_token text) returns void language plpgsql security definer set search_path=public,pg_temp as $$
begin
 if length(p_token) not between 20 and 4096 then raise exception 'Jeton invalide.'; end if;
 insert into device_tokens(token,user_id) values(p_token,app_private.active_user()) on conflict(token) do update set user_id=excluded.user_id,updated_at=now();
end $$;
create function public.request_account_deletion() returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user();
begin
 if exists(select 1 from orders where (client_id=u or pro_id=u) and status in ('pending','accepted','in_progress')) then raise exception 'Terminez ou annulez votre commande avant de supprimer votre compte.'; end if;
 if exists(select 1 from wallet_accounts where pro_id=u and balance<>0) then raise exception 'Contactez le support pour régulariser votre wallet avant la suppression.'; end if;
 insert into account_deletion_requests(user_id) values(u) on conflict do nothing;
 update profiles set deleted_at=now(),full_name='Compte supprimé',phone_number=null,avatar_path=null where id=u;
 update pro_profiles set is_live=false where id=u;
 delete from device_tokens where user_id=u;
end $$;
