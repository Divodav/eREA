-- eREA production baseline schema
-- Generated from the canonical SQL modules in supabase/schema/.

-- Source: schema/00_domain.sql
-- Canonical schema for a clean eREA deployment. Not an incremental migration.
create schema if not exists extensions;
create extension if not exists postgis with schema extensions;
create schema app_private;
revoke all on schema app_private from public, anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;

create type public.user_role as enum ('client','pro','admin');
create type public.order_status as enum ('pending','accepted','in_progress','completed','cancelled');
create type public.service_type as enum ('coiffure_homme','nails','makeup');
create type public.travel_option as enum ('pro_moves','client_moves');
create type public.currency_code as enum ('USD','CDF');

create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 role public.user_role not null default 'client',
 full_name text not null default '' check (length(full_name)<=120),
 phone_number text unique check (phone_number ~ '^\+243[0-9]{9}$'),
 avatar_path text, is_suspended boolean not null default false,
 suspension_reason text, deleted_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.admin_memberships (
 user_id uuid primary key references public.profiles(id),
 admin_role text not null check(admin_role in ('super_admin','support','finance','read_only')),
 is_active boolean not null default true, created_at timestamptz not null default now()
);
create table public.app_settings (
 id boolean primary key default true check(id),
 commission_rate numeric(5,4) not null default .20 check(commission_rate between 0 and 1),
 minimum_usd numeric(12,2) not null default 5 check(minimum_usd>=0),
 minimum_cdf numeric(12,2) not null default 15000 check(minimum_cdf>=0),
 km_usd numeric(12,2) not null default .50 check(km_usd>=0),
 km_cdf numeric(12,2) not null default 2000 check(km_cdf>=0),
 penalty_usd numeric(12,2) not null default 1.40 check(penalty_usd>=0),
 penalty_cdf numeric(12,2) not null default 4000 check(penalty_cdf>=0),
 night_multiplier numeric(5,2) not null default 1.25 check(night_multiplier between 1 and 5),
 night_start integer not null default 22 check(night_start between 0 and 23),
 night_end integer not null default 6 check(night_end between 0 and 23),
 radius_km numeric(5,1) not null default 8 check(radius_km between 1 and 50),
 offer_seconds integer not null default 30 check(offer_seconds between 15 and 120),
 search_seconds integer not null default 180 check(search_seconds between 30 and 600),
 grace_seconds integer not null default 180 check(grace_seconds between 0 and 600),
 presence_seconds integer not null default 120 check(presence_seconds between 30 and 300),
 support_phone text default '+243890000000' check(support_phone ~ '^\+243[0-9]{9}$'),
 maintenance_message text, updated_at timestamptz not null default now()
);
insert into public.app_settings(id) values(true);
create table public.pro_profiles (
 id uuid primary key references public.profiles(id) on delete cascade,
 verification_status text not null default 'draft' check(verification_status in ('draft','pending','approved','rejected')),
 verification_reason text, document_type text,
 is_live boolean not null default false, is_in_service boolean not null default false,
 active_currency public.currency_code not null default 'USD',
 current_lat double precision check(current_lat between -90 and 90),
 current_lng double precision check(current_lng between -180 and 180),
 location extensions.geography(point,4326), heartbeat_at timestamptz,
 system_score integer not null default 100 check(system_score between 0 and 100),
 updated_at timestamptz not null default now(),
 check(not (is_live and is_in_service))
);
create index pro_location_idx on public.pro_profiles using gist(location);
create table public.wallet_accounts (
 pro_id uuid not null references public.pro_profiles(id),
 currency public.currency_code not null, balance numeric(12,2) not null default 0,
 updated_at timestamptz not null default now(), primary key(pro_id,currency)
);
create table public.pro_services (
 id uuid primary key default gen_random_uuid(), pro_id uuid not null references public.pro_profiles(id),
 service_type public.service_type not null, currency public.currency_code not null,
 base_price numeric(12,2) not null check(base_price>0 and base_price<=10000000),
 is_active boolean not null default true, unique(pro_id,service_type,currency)
);
create table public.salons (
 id uuid primary key default gen_random_uuid(), pro_id uuid not null unique references public.pro_profiles(id),
 name text not null check(length(name) between 2 and 120), address text not null,
 lat double precision not null check(lat between -90 and 90), lng double precision not null check(lng between -180 and 180),
 photos text[] not null default '{}', hours jsonb not null default '{}',
 share_opening boolean not null default false, is_active boolean not null default true,
 check(cardinality(photos)<=5)
);
create table public.pro_documents (
 id uuid primary key default gen_random_uuid(), pro_id uuid not null references public.pro_profiles(id),
 kind text not null check(kind in ('front','back','selfie')), object_path text not null,
 created_at timestamptz not null default now(), unique(pro_id,kind)
);
-- Addresses, candidate routes and exact positions stay private before acceptance.
create table public.order_quotes (
 id uuid primary key default gen_random_uuid(), client_id uuid not null references public.profiles(id),
 service_type public.service_type not null, travel_option public.travel_option not null,
 currency public.currency_code not null, base_price numeric(12,2) not null check(base_price>0),
 distance_km numeric(9,3) not null check(distance_km>=0), travel_price numeric(12,2) not null check(travel_price>=0),
 night_surcharge numeric(12,2) not null check(night_surcharge>=0), total numeric(12,2) not null check(total>0),
 commission_rate numeric(5,4) not null, commission_amount numeric(12,2) not null,
 settings_snapshot jsonb not null, candidates jsonb not null,
 origin_lat double precision not null, origin_lng double precision not null,
 address text not null, landmark text not null default '', salon_id uuid references public.salons(id),
 created_at timestamptz not null default now(), expires_at timestamptz not null default now()+interval '2 minutes',
 check(total=base_price+travel_price+night_surcharge)
);
create table public.orders (
 id uuid primary key default gen_random_uuid(), quote_id uuid not null unique references public.order_quotes(id),
 client_id uuid not null references public.profiles(id), pro_id uuid references public.pro_profiles(id),
 service_type public.service_type not null, travel_option public.travel_option not null,
 status public.order_status not null default 'pending', currency public.currency_code not null,
 base_price numeric(12,2) not null, distance_km numeric(9,3) not null,
 travel_price numeric(12,2) not null, night_surcharge numeric(12,2) not null,
 estimated_price numeric(12,2) not null, commission_rate numeric(5,4) not null, commission_amount numeric(12,2) not null,
 penalty_amount numeric(12,2) not null default 0, settings_snapshot jsonb not null,
 salon_id uuid references public.salons(id),
 created_at timestamptz not null default now(), accepted_at timestamptz, arrived_at timestamptz,
 started_at timestamptz, completed_at timestamptz, cancelled_at timestamptz,
 cancelled_by uuid, cancel_reason text, search_expires_at timestamptz not null,
 check(estimated_price=base_price+travel_price+night_surcharge),
 check(status not in ('accepted','in_progress','completed') or pro_id is not null)
);
create unique index one_active_client_order on public.orders(client_id) where status in ('pending','accepted','in_progress');
create unique index one_active_pro_order on public.orders(pro_id) where status in ('accepted','in_progress');
create index orders_history_idx on public.orders(created_at desc);
create index orders_pro_history_idx on public.orders(pro_id,created_at desc);
create table public.order_locations (
 order_id uuid primary key references public.orders(id),
 origin_lat double precision not null, origin_lng double precision not null,
 address text not null, landmark text not null default '',
 pro_lat double precision, pro_lng double precision, pro_updated_at timestamptz,
 client_lat double precision, client_lng double precision, client_updated_at timestamptz,
 client_sharing boolean not null default false
);
create table public.dispatch_offers (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id),
 pro_id uuid not null references public.pro_profiles(id), rank integer not null,
 service_type public.service_type not null, travel_option public.travel_option not null,
 currency public.currency_code not null, amount numeric(12,2) not null,
 distance_km numeric(9,3) not null, approximate_lat numeric(6,2), approximate_lng numeric(6,2),
 status text not null default 'queued' check(status in ('queued','offered','accepted','declined','expired','cancelled')),
 offered_at timestamptz, expires_at timestamptz, unique(order_id,pro_id)
);
create index dispatch_pro_idx on public.dispatch_offers(pro_id,status,expires_at);
create table public.order_events (
 id bigint generated always as identity primary key, order_id uuid not null references public.orders(id),
 status public.order_status not null, actor_id uuid, detail text, created_at timestamptz not null default now()
);
create table public.wallet_transactions (
 id uuid primary key default gen_random_uuid(), pro_id uuid not null references public.pro_profiles(id),
 currency public.currency_code not null, amount numeric(12,2) not null check(amount<>0),
 transaction_type text not null check(transaction_type in ('recharge','commission_deduction','penalty','admin_adjustment')),
 order_id uuid references public.orders(id), idempotency_key text not null unique,
 balance_after numeric(12,2) not null, justification text,
 status text not null default 'success' check(status='success'),
 created_at timestamptz not null default now()
);
create index wallet_history_idx on public.wallet_transactions(pro_id,created_at desc);
-- Recharge attempts are mutable; the posted ledger is append only.
create table public.recharge_requests (
 id uuid primary key default gen_random_uuid(), pro_id uuid not null references public.pro_profiles(id),
 idempotency_key uuid not null unique, amount numeric(12,2) not null check(amount>0 and amount<=10000000),
 currency public.currency_code not null, phone text not null check(phone ~ '^243[0-9]{9}$'),
 operator text not null check(operator in ('mpesa','orange','airtel','afrimoney')),
 reference text not null unique, flexpaie_reference text unique,
 status text not null default 'pending' check(status in ('pending','success','failed','unknown')),
 message text, initiated_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create unique index one_pending_recharge on public.recharge_requests(pro_id) where status in ('pending','unknown');
create table public.payment_events (
 id bigint generated always as identity primary key, recharge_id uuid references public.recharge_requests(id),
 event_key text not null unique, payload jsonb not null, created_at timestamptz not null default now()
);
create table public.reviews (
 id uuid primary key default gen_random_uuid(), order_id uuid not null unique references public.orders(id),
 client_id uuid not null references public.profiles(id), pro_id uuid not null references public.pro_profiles(id),
 rating integer not null check(rating between 1 and 5), comment text not null default '' check(length(comment)<=2000),
 tags text[] not null default '{}', status text not null default 'published' check(status in ('published','reported','hidden')),
 created_at timestamptz not null default now()
);
create table public.disputes (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id),
 author_id uuid not null references public.profiles(id), reason text not null,
 description text not null check(length(description) between 10 and 5000), attachments text[] not null default '{}',
 status text not null default 'open' check(status in ('open','in_progress','resolved','rejected')),
 assigned_to uuid references public.profiles(id), resolution text, created_at timestamptz not null default now(), resolved_at timestamptz
);
create table public.dispute_messages (
 id uuid primary key default gen_random_uuid(), dispute_id uuid not null references public.disputes(id),
 author_id uuid not null references public.profiles(id), body text not null check(length(body) between 1 and 5000),
 is_internal boolean not null default false, created_at timestamptz not null default now()
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id),
 title text not null, body text not null, target text, target_id uuid,
 read_at timestamptz, created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications(user_id,created_at desc);
create table public.device_tokens (
 token text primary key, user_id uuid not null references public.profiles(id), platform text not null default 'android',
 updated_at timestamptz not null default now()
);
create table public.admin_audit_log (
 id bigint generated always as identity primary key, actor_id uuid references public.profiles(id),
 action text not null, target_id uuid, justification text, details jsonb not null default '{}',
 created_at timestamptz not null default now()
);
create table public.account_deletion_requests (
 user_id uuid primary key references public.profiles(id), created_at timestamptz not null default now()
);

-- Future objects have no implicit Data API access.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;


-- Source: schema/10_identity.sql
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
declare r user_role:=case when new.raw_user_meta_data->>'app_role'='pro' then 'pro'::user_role else 'client'::user_role end;
 p text:=nullif(new.raw_user_meta_data->>'phone_number','');
begin
 insert into profiles(id,role,full_name,phone_number) values(new.id,r,left(coalesce(new.raw_user_meta_data->>'full_name',''),120),p);
 if r='pro' then
  insert into pro_profiles(id) values(new.id);
  insert into wallet_accounts(pro_id,currency) values(new.id,'USD'),(new.id,'CDF');
 end if;
 return new;
end $$;
create trigger erea_auth_created after insert on auth.users for each row execute function app_private.auth_created();

create function public.save_profile(p_name text,p_phone text,p_avatar text default null,p_role text default null) returns public.profiles language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); p profiles; changed boolean;
begin
 if length(trim(p_name)) not between 2 and 120 or p_phone !~ '^\+243[0-9]{9}$' then raise exception 'Vérifiez votre nom et votre numéro +243.'; end if;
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


-- Source: schema/20_orders.sql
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
  insert into dispatch_offers(order_id,pro_id,rank,service_type,travel_option,currency,amount,distance_km,approximate_lat,approximate_lng)
  values(o.id,(c->>'id')::uuid,n,o.service_type,o.travel_option,o.currency,o.estimated_price,(c->>'distance_km')::numeric,round(q.origin_lat::numeric,2),round(q.origin_lng::numeric,2));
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


-- Source: schema/30_operations.sql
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
 p.is_live and p.heartbeat_at>now()-interval '2 minutes' as available
 from salons s join pro_profiles p on p.id=s.pro_id join profiles a on a.id=p.id
 join pro_services ps on ps.pro_id=p.id
 where s.is_active and p.verification_status='approved' and not a.is_suspended and a.deleted_at is null
 and ps.is_active and ps.service_type=p_service and ps.currency=p_currency limit 100
 ) t),'[]'::jsonb);
end $$;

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
  update app_settings set commission_rate=next_settings.commission_rate,minimum_usd=next_settings.minimum_usd,minimum_cdf=next_settings.minimum_cdf,km_usd=next_settings.km_usd,km_cdf=next_settings.km_cdf,penalty_usd=next_settings.penalty_usd,penalty_cdf=next_settings.penalty_cdf,night_multiplier=next_settings.night_multiplier,night_start=next_settings.night_start,night_end=next_settings.night_end,radius_km=next_settings.radius_km,offer_seconds=next_settings.offer_seconds,search_seconds=next_settings.search_seconds,grace_seconds=next_settings.grace_seconds,presence_seconds=next_settings.presence_seconds,support_phone=next_settings.support_phone,maintenance_message=next_settings.maintenance_message,updated_at=now();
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

create function public.admin_dashboard(p_days integer default 7) returns jsonb language plpgsql stable security definer set search_path=public,pg_temp as $$
begin
 perform app_private.require_admin('read');
 return jsonb_build_object(
  'completed',(select count(*) from orders where status='completed' and completed_at>now()-make_interval(days=>least(greatest(p_days,1),365))),
  'live',(select count(*) from pro_profiles where is_live and heartbeat_at>now()-interval '2 minutes'),
  'pros',(select count(*) from pro_profiles),
  'pending_kyc',(select count(*) from pro_profiles where verification_status='pending'),
  'open_disputes',(select count(*) from disputes where status in ('open','in_progress')),
  'finance',case when public.admin_access() in ('super_admin','finance','read_only') then coalesce((select jsonb_agg(to_jsonb(t)) from (select currency,-coalesce(sum(amount) filter(where transaction_type='commission_deduction'),0) as commissions,coalesce(sum(amount) filter(where transaction_type='recharge'),0) as recharges,-coalesce(sum(amount) filter(where transaction_type='penalty'),0) as penalties from wallet_transactions where created_at>now()-make_interval(days=>least(greatest(p_days,1),365)) group by currency) t),'[]') else '[]'::jsonb end,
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
  if r.pro_id<>p_pro or r.amount<>p_amount or r.currency<>p_currency or r.phone<>p_phone then raise exception 'Référence de recharge déjà utilisée.'; end if;
  return r;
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
 update pro_profiles set is_live=false where is_live and heartbeat_at<now()-make_interval(secs=>(select presence_seconds from app_settings));
 for o in select id from orders where status='pending' order by created_at limit 100 for update skip locked loop perform app_private.advance_dispatch(o.id); end loop;
end $$;


-- Source: schema/35_pro_history.sql
-- History shown to a professional: successful ledger postings plus all
-- recharge attempts. A settled recharge is represented only once, by its
-- request row, which also retains the operator and Flexpaie reference.
create or replace function public.pro_transaction_history(
 p_type text default null,
 p_status text default null,
 p_offset integer default 0,
 p_limit integer default 50
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); result jsonb;
begin
 if p_type is not null and p_type not in ('recharge','commission_deduction','penalty','admin_adjustment') then
  raise exception 'Type de transaction invalide.';
 end if;
 if p_status is not null and p_status not in ('pending','success','failed','unknown') then
  raise exception 'Statut de transaction invalide.';
 end if;
 if p_offset<0 or p_offset>1000000 or p_limit<1 or p_limit>100 then
  raise exception 'Pagination invalide.';
 end if;
 with entries as (
  select t.id::text as id,t.transaction_type,t.amount,t.currency::text as currency,
   t.status,t.order_id::text as order_id,t.idempotency_key as reference,
   null::text as flexpaie_reference,null::text as operator,t.balance_after,t.created_at
  from public.wallet_transactions t
  where t.pro_id=u and t.transaction_type<>'recharge'
  union all
  select r.id::text,'recharge'::text,r.amount,r.currency::text,r.status,
   null::text,r.reference,r.flexpaie_reference,r.operator,null::numeric,r.created_at
  from public.recharge_requests r where r.pro_id=u
 )
 select coalesce(jsonb_agg(to_jsonb(page)), '[]'::jsonb) into result from (
  select * from entries
  where (p_type is null or transaction_type=p_type)
   and (p_status is null or status=p_status)
  order by created_at desc,id desc limit p_limit offset p_offset
 ) page;
 return result;
end $$;


-- Source: schema/40_security.sql
-- No client can directly mutate business tables. All state changes go through checked RPCs.
do $$ declare t record; begin
 for t in select tablename from pg_tables where schemaname='public' loop
  execute format('alter table public.%I enable row level security',t.tablename);
  execute format('revoke all on public.%I from public,anon,authenticated',t.tablename);
  execute format('grant all on public.%I to service_role',t.tablename);
  if t.tablename in ('wallet_accounts','wallet_transactions','recharge_requests','payment_events') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''finance'',''read_only''))',t.tablename);
  elsif t.tablename in ('admin_memberships','admin_audit_log','account_deletion_requests') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''read_only''))',t.tablename);
  elsif t.tablename in ('disputes','dispute_messages') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''support'',''read_only''))',t.tablename);
  else
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() is not null)',t.tablename);
  end if;
 end loop;
end $$;
grant usage,select on all sequences in schema public to service_role;
grant select on public.profiles,public.pro_profiles,public.admin_memberships,public.app_settings,public.wallet_accounts,public.pro_services,public.salons,public.pro_documents,public.orders,public.order_locations,public.dispatch_offers,public.order_events,public.wallet_transactions,public.recharge_requests,public.payment_events,public.reviews,public.disputes,public.dispute_messages,public.notifications,public.admin_audit_log to authenticated;
-- Quotes expose only the financial summary to the client, never server routing candidates.
grant select(id,client_id,service_type,travel_option,currency,base_price,distance_km,travel_price,night_surcharge,total,commission_rate,commission_amount,address,landmark,salon_id,created_at,expires_at) on public.order_quotes to authenticated;
create policy own_profile on public.profiles for select to authenticated using(id=auth.uid());
create policy own_pro on public.pro_profiles for select to authenticated using(id=auth.uid());
create policy own_membership on public.admin_memberships for select to authenticated using(user_id=auth.uid());
create policy public_settings on public.app_settings for select to authenticated using(true);
create policy own_wallet on public.wallet_accounts for select to authenticated using(pro_id=auth.uid());
create policy own_services on public.pro_services for select to authenticated using(pro_id=auth.uid());
create policy own_salon on public.salons for select to authenticated using(pro_id=auth.uid() or exists(select 1 from public.orders o where o.salon_id=salons.id and o.client_id=auth.uid()));
drop policy admin_read on public.pro_documents;
create policy kyc_admin on public.pro_documents for select to authenticated using(public.admin_access() in ('super_admin','support'));
create policy own_documents on public.pro_documents for select to authenticated using(pro_id=auth.uid());
create policy own_quote on public.order_quotes for select to authenticated using(client_id=auth.uid());
create policy own_order on public.orders for select to authenticated using(client_id=auth.uid() or pro_id=auth.uid());
create policy own_order_location on public.order_locations for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=auth.uid() or (o.pro_id=auth.uid() and o.status in ('accepted','in_progress','completed')))));
create policy own_offers on public.dispatch_offers for select to authenticated using(pro_id=auth.uid() and status<>'queued');
create policy own_events on public.order_events for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=auth.uid() or o.pro_id=auth.uid())));
create policy own_transactions on public.wallet_transactions for select to authenticated using(pro_id=auth.uid());
create policy own_recharges on public.recharge_requests for select to authenticated using(pro_id=auth.uid());
create policy visible_reviews on public.reviews for select to authenticated using(status='published' or client_id=auth.uid() or pro_id=auth.uid());
create policy own_disputes on public.disputes for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=auth.uid() or o.pro_id=auth.uid())));
create policy own_dispute_messages on public.dispute_messages for select to authenticated using(not is_internal and exists(select 1 from public.disputes d where d.id=dispute_id));
create policy own_notifications on public.notifications for select to authenticated using(user_id=auth.uid());

create function app_private.immutable_ledger() returns trigger language plpgsql set search_path=public,pg_temp as $$ begin raise exception 'Ce journal est immuable.'; end $$;
create trigger wallet_immutable before update or delete on public.wallet_transactions for each row execute function app_private.immutable_ledger();
create trigger audit_immutable before update or delete on public.admin_audit_log for each row execute function app_private.immutable_ledger();
create trigger payment_immutable before update or delete on public.payment_events for each row execute function app_private.immutable_ledger();
create trigger events_immutable before update or delete on public.order_events for each row execute function app_private.immutable_ledger();

revoke all on all functions in schema public from public,anon,authenticated;
revoke all on all functions in schema app_private from public,anon,authenticated;
grant execute on all functions in schema public to service_role;
do $$ declare f record; begin
 for f in select p.oid::regprocedure as signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname not in ('quote_candidates','store_quote','begin_recharge','claim_recharge','settle_recharge','dispatch_tick') loop
  execute format('grant execute on function %s to authenticated',f.signature);
 end loop;
end $$;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('avatars','avatars',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('salons','salons',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('kyc-documents','kyc-documents',false,10485760,array['image/jpeg','image/png','image/webp']),
 ('dispute-attachments','dispute-attachments',false,10485760,array['image/jpeg','image/png','image/webp'])
 on conflict(id) do update set public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
create policy erea_upload on storage.objects for insert to authenticated with check(bucket_id in ('avatars','salons','kyc-documents','dispute-attachments') and (storage.foldername(name))[1]=auth.uid()::text and exists(select 1 from public.profiles where id=auth.uid() and not is_suspended and deleted_at is null));
create policy erea_own_files on storage.objects for select to authenticated using((storage.foldername(name))[1]=auth.uid()::text and bucket_id in ('avatars','salons','kyc-documents','dispute-attachments'));
-- Admin private document access is issued by an audited Edge Function with a 120s URL.
-- Immutable object paths: replacing a document uploads a new UUID, so an approved file cannot change silently.

do $$ declare t text; begin
 foreach t in array array['orders','order_locations','dispatch_offers','pro_profiles','wallet_accounts','recharge_requests','notifications','disputes'] loop
  execute format('alter publication supabase_realtime add table public.%I',t);
 end loop;
end $$;
notify pgrst,'reload schema';


-- Source: schema/50_jobs.sql
create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('erea-dispatch-tick','10 seconds','select public.dispatch_tick();');
revoke all on schema cron from anon,authenticated;
