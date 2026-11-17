-- Fix: Créer les rows pro_profiles et wallet_accounts manquantes pour tous
-- les utilisateurs ayant le rôle 'pro' dans profiles mais sans row pro_profiles.
-- Concerne les comptes créés avant la migration 20261024150000 (trigger v2).

insert into public.pro_profiles (id)
select p.id
from public.profiles p
where p.role = 'pro'
  and not exists (select 1 from public.pro_profiles pp where pp.id = p.id)
on conflict (id) do nothing;

-- Créer aussi les wallet_accounts manquants pour ces pros.
insert into public.wallet_accounts (pro_id, currency)
select p.id, c.currency::currency_code
from public.profiles p
cross join (values ('USD'::text), ('CDF'::text)) as c(currency)
where p.role = 'pro'
  and not exists (
    select 1 from public.wallet_accounts wa
    where wa.pro_id = p.id and wa.currency = c.currency::currency_code
  )
on conflict (pro_id, currency) do nothing;
