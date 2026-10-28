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
