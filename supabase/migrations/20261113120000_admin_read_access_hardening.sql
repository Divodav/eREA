-- Limit direct Admin table reads to the role that needs each data class.
-- The read_only role receives aggregate dashboard data only; it must not be
-- able to query personal, location, KYC, dispute, or financial rows directly.
do $$
declare
  t record;
  allowed_roles text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('drop policy if exists admin_read on public.%I', t.tablename);

    allowed_roles := case
      when t.tablename in ('wallet_accounts', 'wallet_transactions', 'recharge_requests', 'payment_events')
        then '''super_admin'',''finance'''
      when t.tablename in ('admin_memberships', 'admin_audit_log', 'account_deletion_requests')
        then '''super_admin'''
      when t.tablename in ('app_settings', 'device_tokens')
        then null
      else '''super_admin'',''support'''
    end;

    if allowed_roles is not null then
      execute format(
        'create policy admin_read on public.%I for select to authenticated using (public.admin_access() in (%s))',
        t.tablename,
        allowed_roles
      );
    end if;
  end loop;
end;
$$;

-- Financial totals on the dashboard are restricted to Finance and Super Admin.
create or replace function public.admin_dashboard(p_days integer default 7)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  perform app_private.require_admin('read');
  return jsonb_build_object(
    'completed', (select count(*) from orders where status = 'completed' and completed_at > now() - make_interval(days => least(greatest(p_days, 1), 365))),
    'live', (select count(*) from pro_profiles where is_live and heartbeat_at > now() - interval '2 minutes'),
    'pros', (select count(*) from pro_profiles),
    'pending_kyc', (select count(*) from pro_profiles where verification_status = 'pending'),
    'open_disputes', (select count(*) from disputes where status in ('open', 'in_progress')),
    'finance', case
      when public.admin_access() in ('super_admin', 'finance') then coalesce(
        (select jsonb_agg(to_jsonb(t)) from (
          select currency,
            -coalesce(sum(amount) filter (where transaction_type = 'commission_deduction'), 0) as commissions,
            coalesce(sum(amount) filter (where transaction_type = 'recharge'), 0) as recharges,
            -coalesce(sum(amount) filter (where transaction_type = 'penalty'), 0) as penalties
          from wallet_transactions
          where created_at > now() - make_interval(days => least(greatest(p_days, 1), 365))
          group by currency
        ) t), '[]')
      else '[]'::jsonb
    end,
    'daily', coalesce(
      (select jsonb_agg(to_jsonb(t)) from (
        select (created_at at time zone 'Africa/Kinshasa')::date as day,
          count(*) as total,
          count(*) filter (where status = 'completed') as completed
        from orders
        where created_at > now() - make_interval(days => least(greatest(p_days, 1), 365))
        group by 1 order by 1
      ) t), '[]'),
    'services', coalesce(
      (select jsonb_agg(to_jsonb(t)) from (
        select service_type, count(*) as total
        from orders
        where created_at > now() - make_interval(days => least(greatest(p_days, 1), 365))
        group by 1
      ) t), '[]')
  );
end;
$$;
