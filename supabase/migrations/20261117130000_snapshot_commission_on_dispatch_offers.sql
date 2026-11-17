alter table public.dispatch_offers
  add column commission_rate numeric(5,4),
  add column commission_amount numeric(12,2);

update public.dispatch_offers d
set commission_rate = o.commission_rate,
    commission_amount = o.commission_amount
from public.orders o
where o.id = d.order_id;

alter table public.dispatch_offers
  alter column commission_rate set not null,
  alter column commission_amount set not null,
  add constraint dispatch_offers_commission_rate_range
    check (commission_rate between 0 and 1),
  add constraint dispatch_offers_commission_amount_nonnegative
    check (commission_amount >= 0);

create or replace function public.confirm_order(p_quote uuid)
returns public.orders
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  u uuid := app_private.active_user();
  q order_quotes;
  o orders;
  c jsonb;
  n integer := 0;
begin
  perform 1 from profiles where id = u for update;
  select * into q from order_quotes where id = p_quote and client_id = u for update;
  if not found then raise exception 'Estimation introuvable.'; end if;

  select * into o from orders where quote_id = p_quote;
  if found then return o; end if;
  if q.expires_at <= now() then
    raise exception 'Votre estimation a expiré. Recalculez le prix avant de confirmer.';
  end if;

  insert into orders(
    quote_id,client_id,service_type,travel_option,currency,base_price,
    distance_km,travel_price,night_surcharge,estimated_price,commission_rate,
    commission_amount,settings_snapshot,salon_id,search_expires_at
  )
  values(
    q.id,u,q.service_type,q.travel_option,q.currency,q.base_price,q.distance_km,
    q.travel_price,q.night_surcharge,q.total,q.commission_rate,q.commission_amount,
    q.settings_snapshot,q.salon_id,
    now()+make_interval(secs=>(q.settings_snapshot->>'search_seconds')::int)
  )
  returning * into o;

  insert into order_locations(order_id,origin_lat,origin_lng,address,landmark)
  values(o.id,q.origin_lat,q.origin_lng,q.address,q.landmark);

  for c in select value from jsonb_array_elements(q.candidates) loop
    n := n + 1;
    insert into dispatch_offers(
      order_id,pro_id,rank,service_type,travel_option,currency,amount,
      commission_rate,commission_amount,distance_km,approximate_lat,approximate_lng
    )
    values(
      o.id,(c->>'id')::uuid,n,o.service_type,o.travel_option,o.currency,
      o.estimated_price,o.commission_rate,o.commission_amount,
      (c->>'distance_km')::numeric,round(q.origin_lat::numeric,2),
      round(q.origin_lng::numeric,2)
    );
  end loop;

  perform app_private.order_event(o.id,'pending');
  perform app_private.advance_dispatch(o.id);
  select * into o from orders where id = o.id;
  return o;
end;
$$;
