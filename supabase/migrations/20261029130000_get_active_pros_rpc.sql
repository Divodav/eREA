-- =====================================================================
-- Migration: get_active_pros RPC
-- Retourne la liste des prestataires actuellement en ligne (is_live=true)
-- pour affichage dans la home page client.
-- Colonnes disponibles réelles dans pro_profiles + profiles.
-- =====================================================================

create or replace function public.get_active_pros()
returns table(
  id            uuid,
  display_name  text,
  commune       text,
  avatar_url    text,
  avg_rating    numeric,
  service_type  text
)
language sql
security definer
stable
set search_path = public
as $$
  select distinct on (p.id)
    p.id,
    coalesce(nullif(trim(pr.full_name), ''), 'Artisan') as display_name,
    -- La commune n'est pas stockée séparément, on renvoie 'Kinshasa'
    'Kinshasa'::text                                    as commune,
    -- avatar_path est un path relatif, l'app le résout via storage
    coalesce(pr.avatar_path, '')                        as avatar_url,
    coalesce(
      round((select avg(r.rating)::numeric from public.reviews r where r.pro_id = p.id), 1),
      0::numeric
    )                                                   as avg_rating,
    coalesce(ps.service_type::text, '')                 as service_type
  from public.pro_profiles p
  join public.profiles pr on pr.id = p.id
  left join public.pro_services ps on ps.pro_id = p.id and ps.is_active = true
  where
    p.is_live = true
    and p.verification_status = 'approved'
    and pr.is_suspended = false
    and pr.deleted_at is null
  order by p.id, ps.service_type
  limit 20;
$$;

-- Accès aux clients et visiteurs non authentifiés
grant execute on function public.get_active_pros() to authenticated, anon;
