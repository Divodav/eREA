-- Runs inside rebuild-dev.ps1 -Verify: entire database change is rolled back.
create function pg_temp.assert_that(condition boolean,label text) returns void language plpgsql as $$ begin if condition is not true then raise exception 'CONTRACT FAILED: %',label; end if; end $$;
select pg_temp.assert_that(
  (select count(*) = 1 and min(e.enumlabel) = 'CDF'
   from pg_enum e join pg_type t on t.oid=e.enumtypid
   where t.typname='currency_code'),
  'currency_code exposes only CDF'
);
insert into auth.users(id,email,raw_user_meta_data) values
 ('10000000-0000-0000-0000-000000000001','client1@erea.invalid','{"full_name":"Client recette","phone_number":"+243811000001","app_role":"client"}'),
 ('10000000-0000-0000-0000-000000000002','pro1@erea.invalid','{"full_name":"Pro recette","phone_number":"+243811000002","app_role":"pro"}'),
 ('10000000-0000-0000-0000-000000000003','admin@erea.invalid','{"full_name":"Admin recette","phone_number":"+243811000003"}'),
 ('10000000-0000-0000-0000-000000000004','client2@erea.invalid','{"full_name":"Autre client","phone_number":"+243811000004"}');
update profiles set role='admin' where id='10000000-0000-0000-0000-000000000003';
insert into admin_memberships(user_id,admin_role) values('10000000-0000-0000-0000-000000000003','super_admin');
select pg_temp.assert_that((select count(*) from wallet_accounts where pro_id='10000000-0000-0000-0000-000000000002')=1,'one CDF wallet is created');
update app_settings set minimum_cdf=5,km_cdf=.5,penalty_cdf=1;
select app_private.post_wallet('10000000-0000-0000-0000-000000000002','CDF',10,'admin_adjustment','test:fund',null,'Fixture');
select app_private.post_wallet('10000000-0000-0000-0000-000000000002','CDF',10,'admin_adjustment','test:fund',null,'Fixture');
select pg_temp.assert_that((select balance from wallet_accounts where currency='CDF' and pro_id='10000000-0000-0000-0000-000000000002')=10,'wallet replay does not credit twice');
update pro_profiles set verification_status='approved',is_live=true,current_lat=-4.32,current_lng=15.31,location=extensions.st_setsrid(extensions.st_makepoint(15.31,-4.32),4326)::extensions.geography,heartbeat_at=now() where id='10000000-0000-0000-0000-000000000002';
insert into pro_services(pro_id,service_type,currency,base_price) values('10000000-0000-0000-0000-000000000002','coiffure_homme','CDF',10);
create temporary table test_ids(k text primary key,id uuid);
insert into test_ids select 'quote',q.id from public.store_quote('10000000-0000-0000-0000-000000000001','coiffure_homme','pro_moves','CDF',-4.33,15.32,'Adresse privée','Porte privée','[{"id":"10000000-0000-0000-0000-000000000002","base_price":10,"distance_km":0}]',null) q;
grant select,insert,update on test_ids to authenticated;
select pg_temp.assert_that((select total=10 and commission_amount=2 from order_quotes where id=(select id from test_ids where k='quote')),'price formula and 20 percent commission');
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
insert into test_ids select 'order',o.id from confirm_order((select id from test_ids where k='quote')) o;
select pg_temp.assert_that((select count(*) from orders)=1,'client sees own order');
select pg_temp.assert_that((select id from confirm_order((select id from test_ids where k='quote')))=(select id from test_ids where k='order'),'confirmation replay returns same order');
do $$ begin
 begin update profiles set role='admin' where id=auth.uid(); raise exception 'Unexpected role write'; exception when insufficient_privilege then null; end;
 begin perform quote_candidates(auth.uid(),'coiffure_homme','pro_moves','CDF',-4.3,15.3); raise exception 'Unexpected server RPC access'; exception when insufficient_privilege then null; end;
 begin perform order_contact((select id from test_ids where k='order')); raise exception 'Unexpected contact access'; exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000004","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((select count(*) from orders)=0,'unrelated client sees no orders');
select pg_temp.assert_that((select count(*) from order_locations)=0,'unrelated client sees no exact locations');
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((select count(*) from orders)=0,'pro cannot see order before acceptance');
select pg_temp.assert_that((select count(*) from order_locations)=0,'pro cannot see exact client position before acceptance');
select pg_temp.assert_that((select count(*) from dispatch_offers where status='offered')=1,'one sequential offer visible');
select pg_temp.assert_that(respond_offer((select id from dispatch_offers where status='offered'),true)=(select id from test_ids where k='order'),'pro accepts assigned offer');
select pg_temp.assert_that((select is_in_service and not is_live from pro_profiles where id=auth.uid()),'accepted pro becomes busy');
select pg_temp.assert_that((select count(*) from order_locations)=1,'accepted pro sees exact location');
select pg_temp.assert_that(order_contact((select id from test_ids where k='order'))->>'phone_number'='+243811000001','contact unlocked after acceptance');
select progress_order((select id from test_ids where k='order'),'start');
select progress_order((select id from test_ids where k='order'),'complete');
select progress_order((select id from test_ids where k='order'),'complete');
select pg_temp.assert_that((select balance from wallet_accounts where pro_id=auth.uid() and currency='CDF')=8,'completion replay debits commission once');
select pg_temp.assert_that((select count(*) from wallet_transactions where transaction_type='commission_deduction')=1,'one commission ledger entry');
select pg_temp.assert_that((select is_live and not is_in_service from pro_profiles where id=auth.uid()),'qualified pro returns live');
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
select submit_review((select id from test_ids where k='order'),5,'Excellent',array['Ponctuel']);
do $$ begin
 begin perform submit_review((select id from test_ids where k='order'),4,'Second avis'); raise exception 'Unexpected duplicate review'; exception when unique_violation then null; end;
end $$;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000003","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that(admin_access() is null,'AAL1 admin has no admin access');
do $$ begin
 begin perform admin_dashboard(); raise exception 'Unexpected AAL1 admin read'; exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000003","role":"authenticated","aal":"aal2"}',true);
select pg_temp.assert_that(admin_access()='super_admin','AAL2 administrator admitted');
select pg_temp.assert_that((admin_dashboard()->>'completed')::int=1,'dashboard includes completed order');
select admin_action('adjust_wallet','10000000-0000-0000-0000-000000000002','{"amount":-4,"currency":"CDF","idempotency_key":"test-adjustment"}','Ajustement de recette');
select pg_temp.assert_that((select not is_live from pro_profiles where id='10000000-0000-0000-0000-000000000002'),'insufficient wallet is forced offline');
select admin_action('settings',null,'{"commission_rate":0.2}','Recette de publication des paramètres');
select pg_temp.assert_that((select commission_rate from app_settings)=0.2,'settings publication succeeds with a WHERE clause');
select pg_temp.assert_that(not exists(select 1 from pg_policies where schemaname='public' and policyname='admin_read' and qual ilike '%read_only%'),'raw Admin table policies exclude read-only operators');
reset role;
update admin_memberships set admin_role='support' where user_id='10000000-0000-0000-0000-000000000003';
set local role authenticated;
select pg_temp.assert_that((select count(*) from wallet_transactions)=0,'support cannot read financial ledger');
select pg_temp.assert_that(jsonb_array_length(admin_dashboard()->'finance')=0,'support dashboard has no financial data');
do $$ begin
 begin perform admin_action('adjust_wallet','10000000-0000-0000-0000-000000000002','{"amount":1,"currency":"CDF","idempotency_key":"blocked"}','Tentative support'); raise exception 'Unexpected support financial write'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
 begin update wallet_transactions set amount=999; raise exception 'Unexpected ledger modification'; exception when raise_exception then if sqlerrm='Unexpected ledger modification' then raise; end if; end;
end $$;
select pg_temp.assert_that(not exists(select 1 from pg_tables t join pg_class c on c.relname=t.tablename join pg_namespace n on n.oid=c.relnamespace and n.nspname=t.schemaname where t.schemaname='public' and not c.relrowsecurity),'all domain tables have RLS');
-- Payment fixtures only exercise SQL settlement; no external payment is initiated.
insert into test_ids select 'recharge',r.id from begin_recharge('10000000-0000-0000-0000-000000000002',3,'CDF','243811000002','mpesa','20000000-0000-0000-0000-000000000001') r;
select pg_temp.assert_that(claim_recharge((select id from test_ids where k='recharge')),'payment initiation claimed once');
select pg_temp.assert_that(not claim_recharge((select id from test_ids where k='recharge')),'payment initiation replay is blocked');
do $$ declare r recharge_requests; begin
 select * into r from recharge_requests where id=(select id from test_ids where k='recharge');
 begin perform settle_recharge(r.id,r.reference,999,r.currency,'FIXTURE_ORDER','success','fixture:bad','{}'); raise exception 'Unexpected mismatched payment';
 exception when raise_exception then if sqlerrm='Unexpected mismatched payment' then raise; end if; end;
 perform settle_recharge(r.id,r.reference,r.amount,r.currency,'FIXTURE_ORDER','success','fixture:success','{}');
 perform settle_recharge(r.id,r.reference,r.amount,r.currency,'FIXTURE_ORDER','success','fixture:success','{}');
 perform settle_recharge(r.id,r.reference,r.amount,r.currency,'FIXTURE_ORDER','failed','fixture:late-failure','{}');
end $$;
select pg_temp.assert_that((select balance from wallet_accounts where pro_id='10000000-0000-0000-0000-000000000002' and currency='CDF')=7,'payment retry credits exactly once');
select pg_temp.assert_that((select status='success' from recharge_requests where id=(select id from test_ids where k='recharge')),'late failure cannot reverse verified successful payment');

set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
select set_live(false,'CDF');
select set_live(false);
select pg_temp.assert_that((select active_currency='CDF' from pro_profiles where id=auth.uid()),'going offline preserves selected currency');
select set_live(true,'CDF',-4.32,15.31);
reset role;
insert into test_ids select 'cancel_quote',q.id from store_quote('10000000-0000-0000-0000-000000000001','coiffure_homme','pro_moves','CDF',-4.33,15.32,'Adresse privée','Porte privée','[{"id":"10000000-0000-0000-0000-000000000002","base_price":10,"distance_km":0}]',null) q;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
insert into test_ids select 'cancel_order',o.id from confirm_order((select id from test_ids where k='cancel_quote')) o;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
select respond_offer((select id from dispatch_offers where status='offered'),true);
reset role;
update orders set accepted_at=now()-interval '4 minutes' where id=(select id from test_ids where k='cancel_order');
set local role authenticated;
select cancel_order((select id from test_ids where k='cancel_order'),'Annulation après grâce');
select cancel_order((select id from test_ids where k='cancel_order'),'Annulation après grâce');
select pg_temp.assert_that((select balance=6 from wallet_accounts where pro_id=auth.uid() and currency='CDF'),'late Pro cancellation penalty is applied once');
select pg_temp.assert_that((select system_score=95 from pro_profiles where id=auth.uid()),'system score is distinct from customer rating');
reset role;
insert into test_ids select 'expiry_quote',q.id from store_quote('10000000-0000-0000-0000-000000000001','coiffure_homme','pro_moves','CDF',-4.33,15.32,'Adresse privée','Porte privée','[{"id":"10000000-0000-0000-0000-000000000002","base_price":10,"distance_km":0}]',null) q;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
insert into test_ids select 'expiry_order',o.id from confirm_order((select id from test_ids where k='expiry_quote')) o;
reset role;
update dispatch_offers set expires_at=now()-interval '1 second' where order_id=(select id from test_ids where k='expiry_order');
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
do $$ begin
 begin perform respond_offer((select id from dispatch_offers where status='offered'),true); raise exception 'Unexpected expired acceptance';
 exception when raise_exception then if sqlerrm='Unexpected expired acceptance' then raise; end if; end;
end $$;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((refresh_order((select id from test_ids where k='expiry_order'))).status='cancelled','search with expired last candidate terminates');
reset role;
update app_settings set night_start=extract(hour from now() at time zone 'Africa/Kinshasa'),night_end=(extract(hour from now() at time zone 'Africa/Kinshasa')::int+1)%24;
insert into test_ids select 'night_quote',q.id from store_quote('10000000-0000-0000-0000-000000000001','coiffure_homme','pro_moves','CDF',-4.33,15.32,'Adresse privée','Porte privée','[{"id":"10000000-0000-0000-0000-000000000002","base_price":10,"distance_km":4}]',null) q;
select pg_temp.assert_that((select total=12.5 and travel_price=2 and night_surcharge=.5 from order_quotes where id=(select id from test_ids where k='night_quote')),'night surcharge affects travel only');
update app_settings set commission_rate=.33,km_cdf=4;
select pg_temp.assert_that((select total=12.5 and commission_rate=.20 from order_quotes where id=(select id from test_ids where k='night_quote')),'settings do not change existing locked quote');
insert into auth.users(id,email,raw_user_meta_data) values('10000000-0000-0000-0000-000000000005','pro2@erea.invalid','{"full_name":"Deuxième Pro recette","phone_number":"+243811000005","app_role":"pro"}');
select app_private.post_wallet('10000000-0000-0000-0000-000000000005','CDF',10,'admin_adjustment','test:pro2',null,'Fixture');
update pro_profiles set verification_status='approved',is_live=true,current_lat=-4.32,current_lng=15.31,location=extensions.st_setsrid(extensions.st_makepoint(15.31,-4.32),4326)::extensions.geography,heartbeat_at=now() where id='10000000-0000-0000-0000-000000000005';
insert into pro_services(pro_id,service_type,currency,base_price) values('10000000-0000-0000-0000-000000000005','coiffure_homme','CDF',10);
insert into test_ids select 'sequential_quote',q.id from store_quote('10000000-0000-0000-0000-000000000001','coiffure_homme','pro_moves','CDF',-4.33,15.32,'Adresse privée','Porte privée','[{"id":"10000000-0000-0000-0000-000000000002","base_price":10,"distance_km":0},{"id":"10000000-0000-0000-0000-000000000005","base_price":10,"distance_km":0}]',null) q;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
insert into test_ids select 'sequential_order',o.id from confirm_order((select id from test_ids where k='sequential_quote')) o;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((select count(*) from dispatch_offers where status='offered')=1,'only first Pro sees an active sequential offer');
select respond_offer((select id from dispatch_offers where order_id=(select id from test_ids where k='sequential_order') and status='offered'),false);
select pg_temp.assert_that((select count(*) from dispatch_offers where status='offered')=0,'declining Pro cannot see successor offer');
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000005","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((select count(*) from dispatch_offers where order_id=(select id from test_ids where k='sequential_order') and status='offered')=1,'next Pro receives offer after refusal');
select pg_temp.assert_that(respond_offer((select id from dispatch_offers where order_id=(select id from test_ids where k='sequential_order') and status='offered'),true)=(select id from test_ids where k='sequential_order'),'second Pro can accept locked price');
select pg_temp.assert_that((select count(*) from order_locations)=1,'second Pro receives exact client location only after acceptance');
select progress_order((select id from test_ids where k='sequential_order'),'start');
select progress_order((select id from test_ids where k='sequential_order'),'complete');
reset role;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that((select count(*) from jsonb_array_elements(pro_transaction_history()) x where x->>'transaction_type'='recharge' and x->>'status'='success')=1,'recharge appears once with final status in Pro history');
select pg_temp.assert_that((select count(*) from jsonb_array_elements(pro_transaction_history('commission_deduction')) x)=1,'Pro history filters commission');
select pg_temp.assert_that(jsonb_array_length(pro_transaction_history(null,null,0,1))=1,'Pro history pagination');
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated","aal":"aal1"}',true);
select pg_temp.assert_that(jsonb_array_length(pro_transaction_history())=0,'client cannot read Pro financial history');
reset role;
select 'Backend contracts passed: privacy, order flow, payment replay, penalties, expiry, pricing, MFA, RBAC, immutable ledger' as result;
