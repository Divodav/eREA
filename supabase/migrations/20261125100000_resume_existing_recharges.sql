-- Reuse an unresolved recharge intent so a second tap opens its status instead
-- of failing with the generic unique-constraint error. Never start a second
-- provider debit while the first one is pending or cannot yet be reconciled.
create or replace function public.begin_recharge(
  p_pro uuid,
  p_amount numeric,
  p_currency currency_code,
  p_phone text,
  p_operator text,
  p_key uuid
) returns public.recharge_requests
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  r public.recharge_requests;
begin
  perform 1
  from public.pro_profiles p
  join public.profiles a on a.id = p.id
  where p.id = p_pro
    and not a.is_suspended
    and a.deleted_at is null
  for update of p;
  if not found then
    raise exception 'Compte professionnel indisponible.';
  end if;

  select * into r
  from public.recharge_requests
  where idempotency_key = p_key;
  if found then
    if r.pro_id <> p_pro
      or r.amount <> p_amount
      or r.currency <> p_currency
      or r.phone <> p_phone
      or r.operator <> p_operator then
      raise exception 'Référence de recharge déjà utilisée.';
    end if;
    return r;
  end if;

  select * into r
  from public.recharge_requests
  where pro_id = p_pro
    and status in ('pending', 'unknown')
  order by created_at desc
  limit 1
  for update;
  if found then
    return r;
  end if;

  insert into public.recharge_requests (
    pro_id, idempotency_key, amount, currency, phone, operator, reference
  ) values (
    p_pro,
    p_key,
    p_amount,
    p_currency,
    p_phone,
    p_operator,
    'EREA_' || replace(p_key::text, '-', '')
  )
  returning * into r;
  return r;
end;
$$;

notify pgrst, 'reload schema';
