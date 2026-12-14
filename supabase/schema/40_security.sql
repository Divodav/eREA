-- No client can directly mutate business tables. All state changes go through checked RPCs.
do $$ declare t record; begin
 for t in select tablename from pg_tables where schemaname='public' loop
  execute format('alter table public.%I enable row level security',t.tablename);
  execute format('revoke all on public.%I from public,anon,authenticated',t.tablename);
  execute format('grant all on public.%I to service_role',t.tablename);
  if t.tablename in ('wallet_accounts','wallet_transactions','recharge_requests','payment_events') then
   execute format('create policy admin_read on public.%I for select to authenticated using ((select public.admin_access()) in (''super_admin'',''finance''))',t.tablename);
  elsif t.tablename in ('admin_memberships','admin_audit_log','account_deletion_requests') then
   execute format('create policy admin_read on public.%I for select to authenticated using ((select public.admin_access()) = ''super_admin'')',t.tablename);
  elsif t.tablename in ('disputes','dispute_messages') then
   execute format('create policy admin_read on public.%I for select to authenticated using ((select public.admin_access()) in (''super_admin'',''support''))',t.tablename);
  elsif t.tablename in ('app_settings','device_tokens') then
   null;
  else
   execute format('create policy admin_read on public.%I for select to authenticated using ((select public.admin_access()) in (''super_admin'',''support''))',t.tablename);
  end if;
 end loop;
end $$;
drop policy if exists admin_read on public.profiles;
create policy admin_read on public.profiles for select to authenticated using((select public.admin_access())='super_admin');
grant usage,select on all sequences in schema public to service_role;
grant select,delete on public.device_tokens to service_role;
grant select on public.profiles,public.pro_profiles,public.admin_memberships,public.app_settings,public.wallet_accounts,public.pro_services,public.salons,public.pro_documents,public.orders,public.order_locations,public.dispatch_offers,public.order_events,public.wallet_transactions,public.recharge_requests,public.payment_events,public.reviews,public.disputes,public.dispute_messages,public.notifications,public.admin_audit_log to authenticated;
-- Quotes expose only the financial summary to the client, never server routing candidates.
grant select(id,client_id,service_type,travel_option,currency,base_price,distance_km,travel_price,night_surcharge,total,commission_rate,commission_amount,address,landmark,salon_id,created_at,expires_at) on public.order_quotes to authenticated;
create policy own_profile on public.profiles for select to authenticated using(id=(select auth.uid()));
create or replace view public.admin_profiles with (security_barrier=true) as
select
 p.id,
 case when (select public.admin_access())='super_admin' then p.full_name else (
  select string_agg(left(part,1)||repeat('•',least(greatest(char_length(part)-1,2),8)),' ' order by ord)
  from unnest(regexp_split_to_array(trim(p.full_name),'\s+')) with ordinality as words(part,ord)
 ) end as full_name,
 case when (select public.admin_access())='super_admin' then p.phone_number when p.phone_number is null then null else '••••••••'||right(p.phone_number,2) end as phone_number,
 case when (select public.admin_access())='super_admin' then p.avatar_path else null end as avatar_path,
 p.role,p.is_suspended,
 case when (select public.admin_access())='super_admin' then p.suspension_reason else 'Confidentiel' end as suspension_reason,
 p.deleted_at,p.created_at
from public.profiles p
where (select public.admin_access()) in ('super_admin','support','finance','read_only');
revoke all on public.admin_profiles from public,anon;
grant select on public.admin_profiles to authenticated;
create or replace function public.admin_search_profiles(p_query text,p_limit integer default 8)
returns table(id uuid,full_name text,phone_number text,role public.user_role,is_suspended boolean,created_at timestamptz,total_count bigint)
language sql stable security definer set search_path=public,pg_temp as $$
 with actor as (select public.admin_access() as admin_role), query_text as (select nullif(trim(p_query),'') as value), matched as (
  select p.* from public.profiles p cross join query_text q cross join actor a
  where a.admin_role in ('super_admin','support','finance','read_only') and length(q.value)>=2
   and (p.id::text=q.value or position(lower(q.value) in lower(coalesce(p.full_name,'')))>0 or position(lower(q.value) in lower(coalesce(p.phone_number,'')))>0)
 )
 select m.id,
  case when (select admin_role from actor)='super_admin' then m.full_name else (
   select string_agg(left(part,1)||repeat('•',least(greatest(char_length(part)-1,2),8)),' ' order by ord)
   from unnest(regexp_split_to_array(trim(m.full_name),'\s+')) with ordinality as words(part,ord)
  ) end,
  case when (select admin_role from actor)='super_admin' then m.phone_number when m.phone_number is null then null else '••••••••'||right(m.phone_number,2) end,
  m.role,m.is_suspended,m.created_at,count(*) over()
 from matched m order by m.created_at desc,m.id limit least(greatest(coalesce(p_limit,8),1),200);
$$;
revoke all on function public.admin_search_profiles(text,integer) from public,anon,authenticated;
grant execute on function public.admin_search_profiles(text,integer) to authenticated;
create policy own_pro on public.pro_profiles for select to authenticated using(id=(select auth.uid()));
create policy own_membership on public.admin_memberships for select to authenticated using(user_id=(select auth.uid()));
create policy public_settings on public.app_settings for select to authenticated using(true);
create policy own_wallet on public.wallet_accounts for select to authenticated using(pro_id=(select auth.uid()));
create policy own_services on public.pro_services for select to authenticated using(pro_id=(select auth.uid()));
create policy own_salon on public.salons for select to authenticated using(pro_id=(select auth.uid()) or exists(select 1 from public.orders o where o.salon_id=salons.id and o.client_id=(select auth.uid())));
drop policy admin_read on public.pro_documents;
create policy kyc_admin on public.pro_documents for select to authenticated using(public.admin_access() in ('super_admin','support'));
create policy own_documents on public.pro_documents for select to authenticated using(pro_id=(select auth.uid()));
create policy own_quote on public.order_quotes for select to authenticated using(client_id=(select auth.uid()));
create policy own_order on public.orders for select to authenticated using(client_id=(select auth.uid()) or pro_id=(select auth.uid()));
create policy own_order_location on public.order_locations for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=(select auth.uid()) or (o.pro_id=(select auth.uid()) and o.status in ('accepted','in_progress','completed')))));
create policy own_offers on public.dispatch_offers for select to authenticated using(pro_id=(select auth.uid()) and status<>'queued');
create policy own_events on public.order_events for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=(select auth.uid()) or o.pro_id=(select auth.uid()))));
create policy own_transactions on public.wallet_transactions for select to authenticated using(pro_id=(select auth.uid()));
create policy own_recharges on public.recharge_requests for select to authenticated using(pro_id=(select auth.uid()));
create policy visible_reviews on public.reviews for select to authenticated using(status='published' or client_id=(select auth.uid()) or pro_id=(select auth.uid()));
create policy own_disputes on public.disputes for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.client_id=(select auth.uid()) or o.pro_id=(select auth.uid()))));
create policy own_dispute_messages on public.dispute_messages for select to authenticated using(not is_internal and exists(select 1 from public.disputes d where d.id=dispute_id));
create policy own_notifications on public.notifications for select to authenticated using(user_id=(select auth.uid()));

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
grant execute on function public.check_phone_available(text) to anon, authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('avatars','avatars',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('salons','salons',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('kyc-documents','kyc-documents',false,10485760,array['image/jpeg','image/png','image/webp']),
 ('dispute-attachments','dispute-attachments',false,10485760,array['image/jpeg','image/png','image/webp'])
 on conflict(id) do update set public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
create policy erea_upload on storage.objects for insert to authenticated with check(bucket_id in ('avatars','salons','kyc-documents','dispute-attachments') and (storage.foldername(name))[1]=(select auth.uid())::text and exists(select 1 from public.profiles where id=(select auth.uid()) and not is_suspended and deleted_at is null));
create policy erea_own_files on storage.objects for select to authenticated using((storage.foldername(name))[1]=(select auth.uid())::text and bucket_id in ('avatars','salons','kyc-documents','dispute-attachments'));
-- Admin private document access is issued by an audited Edge Function with a 120s URL.
-- Immutable object paths: replacing a document uploads a new UUID, so an approved file cannot change silently.

do $$ declare t text; begin
 foreach t in array array['orders','order_locations','order_events','dispatch_offers','pro_profiles','wallet_accounts','recharge_requests','notifications','disputes'] loop
  execute format('alter publication supabase_realtime add table public.%I',t);
 end loop;
end $$;
notify pgrst,'reload schema';
