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
create type public.currency_code as enum ('CDF');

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
create index profiles_suspended_clients_idx
 on public.profiles(role,is_suspended,created_at desc);
create table public.app_settings (
 id boolean primary key default true check(id),
 commission_rate numeric(5,4) not null default .20 check(commission_rate between 0 and 1),
 promo_live_enabled boolean not null default false,
 minimum_cdf numeric(12,2) not null default 15000 check(minimum_cdf>=0),
 km_cdf numeric(12,2) not null default 2000 check(km_cdf>=0),
 penalty_cdf numeric(12,2) not null default 4000 check(penalty_cdf>=0),
 night_multiplier numeric(5,2) not null default 1.25 check(night_multiplier between 1 and 5),
 night_start integer not null default 22 check(night_start between 0 and 23),
 night_end integer not null default 6 check(night_end between 0 and 23),
 radius_km numeric(5,1) not null default 8 check(radius_km between 1 and 50),
 offer_seconds integer not null default 30 check(offer_seconds between 15 and 120),
 search_seconds integer not null default 180 check(search_seconds between 30 and 600),
 grace_seconds integer not null default 180 check(grace_seconds between 0 and 600),
 presence_seconds integer not null default 120 check(presence_seconds between 30 and 300),
 support_phone text default '+243817947605' check(support_phone ~ '^\+243[0-9]{9}$'),
 maintenance_message text, updated_at timestamptz not null default now()
);
insert into public.app_settings(id) values(true);
create table public.pro_profiles (
 id uuid primary key references public.profiles(id) on delete cascade,
 verification_status text not null default 'draft' check(verification_status in ('draft','pending','approved','rejected')),
 verification_reason text, document_type text,
 is_live boolean not null default false, is_in_service boolean not null default false,
 active_currency public.currency_code not null default 'CDF',
 current_lat double precision check(current_lat between -90 and 90),
 current_lng double precision check(current_lng between -180 and 180),
 location extensions.geography(point,4326), heartbeat_at timestamptz,
 system_score integer not null default 100 check(system_score between 0 and 100),
 updated_at timestamptz not null default now()
);
-- is_live records the professional's online choice. A professional can stay
-- online while serving; is_in_service independently blocks further offers.
create index pro_location_idx on public.pro_profiles using gist(location);
create index pro_verification_queue_idx
 on public.pro_profiles(verification_status,updated_at asc);
create index pro_stale_live_idx
 on public.pro_profiles(heartbeat_at asc) where is_live;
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
create index orders_client_history_idx on public.orders(client_id,created_at desc);
create index orders_client_status_history_idx on public.orders(client_id,status,created_at desc);
create index orders_pro_status_history_idx on public.orders(pro_id,status,created_at desc);
create index orders_pending_queue_idx on public.orders(status,created_at asc);
create index orders_salon_client_idx on public.orders(salon_id,client_id);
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
 commission_rate numeric(5,4) not null check(commission_rate between 0 and 1),
 commission_amount numeric(12,2) not null check(commission_amount>=0),
 distance_km numeric(9,3) not null, approximate_lat numeric(6,2), approximate_lng numeric(6,2),
 status text not null default 'queued' check(status in ('queued','offered','accepted','declined','expired','cancelled')),
 offered_at timestamptz, expires_at timestamptz, unique(order_id,pro_id)
);
create index dispatch_pro_idx on public.dispatch_offers(pro_id,status,expires_at);
create index dispatch_order_status_idx on public.dispatch_offers(order_id,status);
create table public.order_events (
 id bigint generated always as identity primary key, order_id uuid not null references public.orders(id),
 status public.order_status not null, actor_id uuid, detail text, created_at timestamptz not null default now()
);
create index order_events_order_history_idx on public.order_events(order_id,created_at asc);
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
create index recharge_pro_history_idx on public.recharge_requests(pro_id,created_at desc);
create index recharge_queue_idx on public.recharge_requests(status,created_at asc);
create table public.payment_events (
 id bigint generated always as identity primary key, recharge_id uuid references public.recharge_requests(id),
 event_key text not null unique, payload jsonb not null, created_at timestamptz not null default now()
);
create index payment_events_recharge_idx
 on public.payment_events(recharge_id,created_at desc);
create table public.reviews (
 id uuid primary key default gen_random_uuid(), order_id uuid not null unique references public.orders(id),
 client_id uuid not null references public.profiles(id), pro_id uuid not null references public.pro_profiles(id),
 rating integer not null check(rating between 1 and 5), comment text not null default '' check(length(comment)<=2000),
 tags text[] not null default '{}', status text not null default 'published' check(status in ('published','reported','hidden')),
 created_at timestamptz not null default now()
);
create index reviews_pro_history_idx on public.reviews(pro_id,created_at desc);
create index reviews_report_queue_idx on public.reviews(status,created_at asc);
create table public.disputes (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id),
 author_id uuid not null references public.profiles(id), reason text not null,
 description text not null check(length(description) between 10 and 5000), attachments text[] not null default '{}',
 status text not null default 'open' check(status in ('open','in_progress','resolved','rejected')),
 assigned_to uuid references public.profiles(id), resolution text, created_at timestamptz not null default now(), resolved_at timestamptz
);
create index disputes_order_idx on public.disputes(order_id);
create index disputes_queue_idx on public.disputes(status,created_at asc);
create table public.dispute_messages (
 id uuid primary key default gen_random_uuid(), dispute_id uuid not null references public.disputes(id),
 author_id uuid not null references public.profiles(id), body text not null check(length(body) between 1 and 5000),
 is_internal boolean not null default false, created_at timestamptz not null default now()
);
create index dispute_messages_dispute_history_idx on public.dispute_messages(dispute_id,created_at asc);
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
