-- Suppression de compte : effacer réellement les données personnelles.
--
-- Avant : le compte était seulement bloqué ; l'e-mail de connexion, les
-- adresses, les messages, les avis écrits et les pièces d'identité restaient.
-- Apple (règle 5.1.1(v)) exige une suppression, pas une désactivation.
--
-- Après : seules les lignes comptables (commandes, commissions, recharges,
-- litiges) restent, sans nom, téléphone, e-mail, adresse ni position exacte.
-- L'e-mail et les identités Google/Apple sont effacés par la fonction
-- `delete-account` (suppression « soft » de Supabase Auth), et les fichiers par
-- l'API Storage.
create or replace function public.request_account_deletion()
returns void
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  u uuid := app_private.active_user();
begin
  if exists (
    select 1 from orders
    where (client_id = u or pro_id = u)
      and status in ('pending', 'accepted', 'in_progress')
  ) then
    raise exception 'Terminez ou annulez votre commande avant de supprimer votre compte.';
  end if;
  if exists (select 1 from wallet_accounts where pro_id = u and balance <> 0) then
    raise exception 'Réglez votre compte de facturation avant de supprimer votre compte.';
  end if;

  insert into account_deletion_requests(user_id) values (u) on conflict do nothing;

  update profiles
     set deleted_at = now(),
         full_name = 'Compte supprimé',
         phone_number = null,
         phone_verified_at = null,
         avatar_path = null
   where id = u;

  delete from device_tokens where user_id = u;
  delete from notifications where user_id = u;
  delete from order_messages where sender_id = u;

  -- La note reste dans la moyenne du professionnel, sans texte ni auteur lisible.
  update reviews set comment = '', tags = '{}' where client_id = u;

  -- Adresses et positions du client : arrondies à environ 1 km.
  update order_quotes
     set address = '', landmark = '',
         origin_lat = round(origin_lat::numeric, 2),
         origin_lng = round(origin_lng::numeric, 2)
   where client_id = u;
  update order_locations l
     set address = '', landmark = '',
         origin_lat = round(l.origin_lat::numeric, 2),
         origin_lng = round(l.origin_lng::numeric, 2),
         client_lat = null, client_lng = null,
         client_updated_at = null, client_sharing = false
    from orders o
   where o.id = l.order_id and o.client_id = u;

  -- Professionnel : position, pièces d'identité, prestations et salon.
  update order_locations l
     set pro_lat = null, pro_lng = null, pro_updated_at = null
    from orders o
   where o.id = l.order_id and o.pro_id = u;
  update pro_profiles
     set is_live = false,
         verification_status = 'draft',
         verification_reason = null,
         document_type = null,
         current_lat = null, current_lng = null, location = null,
         heartbeat_at = null,
         updated_at = now()
   where id = u;
  delete from pro_documents where pro_id = u;
  update pro_services set is_active = false where pro_id = u;
  update salons
     set is_active = false, name = 'Salon supprimé', address = '',
         photos = '{}', hours = '{}'::jsonb,
         lat = round(lat::numeric, 2), lng = round(lng::numeric, 2)
   where pro_id = u;
end;
$function$;

revoke all on function public.request_account_deletion() from public, anon;
grant execute on function public.request_account_deletion() to authenticated;
