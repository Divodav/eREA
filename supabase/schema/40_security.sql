-- No client can directly mutate business tables. All state changes go through checked RPCs.
do $$ declare t record; begin
 for t in select tablename from pg_tables where schemaname='public' loop
  execute format('alter table public.%I enable row level security',t.tablename);
  execute format('revoke all on public.%I from public,anon,authenticated',t.tablename);
  execute format('grant all on public.%I to service_role',t.tablename);
  if t.tablename in ('wallet_accounts','wallet_transactions','recharge_requests','payment_events') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''finance''))',t.tablename);
  elsif t.tablename in ('admin_memberships','admin_audit_log','account_deletion_requests') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() = ''super_admin'')',t.tablename);
  elsif t.tablename in ('disputes','dispute_messages') then
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''support''))',t.tablename);
  elsif t.tablename in ('app_settings','device_tokens') then
   null;
  else
   execute format('create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (''super_admin'',''support''))',t.tablename);
  end if;
 end loop;
end $$;
grant usage,select on all sequences in schema public to service_role;
grant select,delete on public.device_tokens to service_role;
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
grant execute on function public.check_phone_available(text) to anon, authenticated;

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
