-- Let finance authorize a fresh recharge after confirming the prior attempt did
-- not charge the professional. The old attempt stays in history; no wallet
-- balance or immutable ledger row is edited.
create or replace function public.authorize_recharge_retry(
  p_id uuid,
  p_confirmation text,
  p_reason text
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  r public.recharge_requests;
  before_state jsonb;
  retry_message text := 'Le support a vérifié le paiement précédent. Vous pouvez lancer une nouvelle recharge.';
begin
  perform app_private.require_admin('finance');

  if p_confirmation not in ('provider_failed', 'not_charged') then
    raise exception 'La vérification du paiement est obligatoire.';
  end if;
  if length(trim(coalesce(p_reason, ''))) < 12 then
    raise exception 'Précisez la vérification effectuée auprès de Flexpaie ou de l’opérateur.';
  end if;

  select * into r
  from public.recharge_requests
  where id = p_id
  for update;
  if not found then
    raise exception 'Recharge introuvable.';
  end if;
  if r.currency <> 'CDF' then
    raise exception 'Cette recharge antérieure doit être traitée par le support.';
  end if;
  if r.status not in ('pending', 'unknown') then
    raise exception 'Cette recharge n’est plus en attente; aucune reprise n’est nécessaire.';
  end if;

  before_state := jsonb_build_object(
    'status', r.status,
    'reference', r.reference,
    'flexpaie_reference', r.flexpaie_reference,
    'amount', r.amount,
    'currency', r.currency
  );

  update public.recharge_requests
  set status = 'failed', message = retry_message, updated_at = now()
  where id = p_id
  returning * into r;

  perform app_private.audit(
    'authorize_recharge_retry',
    p_id,
    trim(p_reason),
    jsonb_build_object(
      'confirmation', p_confirmation,
      'before', before_state,
      'after', jsonb_build_object('status', r.status, 'reference', r.reference)
    )
  );
  perform app_private.notify(
    r.pro_id,
    'Nouvelle tentative autorisée',
    'Après vérification de votre recharge précédente, vous pouvez en lancer une nouvelle.',
    'recharge',
    r.id
  );

  return jsonb_build_object('ok', true, 'status', r.status, 'recharge_id', r.id);
end;
$$
;
revoke all on function public.authorize_recharge_retry(uuid, text, text)
  from public, anon
;
grant execute on function public.authorize_recharge_retry(uuid, text, text)
  to authenticated, service_role
;
notify pgrst, 'reload schema';
