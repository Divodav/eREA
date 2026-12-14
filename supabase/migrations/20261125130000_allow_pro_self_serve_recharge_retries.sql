-- A professional may start a fresh, independently traceable attempt even when
-- an earlier Mobile Money request is still unresolved. Explicit app confirmation
-- warns that the earlier request could still settle. Limit accidental push spam.
drop index if exists public.one_pending_recharge
;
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

  if (
    select count(*)
    from public.recharge_requests
    where pro_id = p_pro
      and created_at > now() - interval '1 minute'
  ) >= 3 then
    raise exception 'Trop de tentatives rapprochées. Attendez une minute avant de réessayer.';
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
$$
;
notify pgrst, 'reload schema';
