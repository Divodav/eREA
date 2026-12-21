-- Connexion et vérification du numéro par code WhatsApp (Supabase Auth + Kapso).
--
-- Supabase Auth génère, fait expirer et valide les codes (signInWithOtp,
-- updateUser({phone}) puis verifyOtp). La fonction Edge `send-whatsapp-otp`
-- (Send SMS Hook) ne fait que transmettre le code à Kapso. Cette migration :
--   * ajoute profiles.phone_verified_at : le numéro WhatsApp du profil a été
--     prouvé par un code reçu sur WhatsApp ;
--   * ne reprend plus auth.users.phone à la création du compte (le numéro
--     n'est pas encore prouvé : on ne laisse pas un code non saisi bloquer
--     le numéro d'une autre personne) ;
--   * recopie le numéro dans le profil dès que Supabase Auth le confirme
--     (inscription par WhatsApp ou vérification depuis le profil). Si un
--     autre compte occupait ce numéro sans l'avoir prouvé, il le perd et est
--     prévenu ;
--   * remet phone_verified_at à zéro quand le numéro du profil change ;
--   * journalise les envois et limite les demandes abusives par numéro
--     (fonctions réservées au service_role, appelées par le hook).

begin;

alter table public.profiles
  add column if not exists phone_verified_at timestamptz;

comment on column public.profiles.phone_verified_at is
  'Date à laquelle le numéro WhatsApp du profil a été prouvé par un code (Supabase Auth). Null : numéro déclaré mais non vérifié.';

-- Comptes dont le numéro est déjà confirmé dans Supabase Auth.
update public.profiles p
   set phone_verified_at = u.phone_confirmed_at
  from auth.users u
 where u.id = p.id
   and u.phone_confirmed_at is not null
   and p.phone_number = '+' || ltrim(u.phone, '+')
   and p.phone_verified_at is null;

-- Création de compte : seul le numéro saisi à l'inscription par email
-- (métadonnées) est repris, jamais auth.users.phone, qui n'est pas prouvé.
create or replace function app_private.auth_created()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  r public.user_role := case
    when coalesce(new.raw_user_meta_data->>'app_role', new.raw_user_meta_data->>'requested_role', new.raw_user_meta_data->>'role') = 'pro'
      then 'pro'::public.user_role
    else 'client'::public.user_role
  end;
  p text := nullif(trim(coalesce(new.raw_user_meta_data->>'phone_number', '')), '');
  n text := left(trim(coalesce(
    nullif(new.raw_user_meta_data->>'full_name', ''),
    nullif(new.raw_user_meta_data->>'name', ''),
    nullif(new.raw_user_meta_data->>'user_name', ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Utilisateur eREA'
  )), 120);
begin
  if length(n) < 2 then n := 'Utilisateur eREA'; end if;
  if p is not null and p !~ '^\+243[0-9]{9}$' then p := null; end if;
  if p is not null and exists (
    select 1 from public.profiles where phone_number = p and id <> new.id
  ) then
    raise exception 'Unable to create account.' using errcode = '23505';
  end if;

  insert into public.profiles(id, role, full_name, phone_number)
  values(new.id, r, n, p)
  on conflict(id) do update
    set full_name = coalesce(nullif(excluded.full_name, ''), public.profiles.full_name),
        phone_number = coalesce(excluded.phone_number, public.profiles.phone_number);

  if r = 'pro' then
    insert into public.pro_profiles(id) values(new.id) on conflict(id) do nothing;
    insert into public.wallet_accounts(pro_id, currency)
    values(new.id, 'CDF') on conflict(pro_id, currency) do nothing;
  end if;
  return new;
end;
$$;

-- Numéro confirmé par Supabase Auth (verifyOtp de type sms ou phone_change).
create or replace function app_private.auth_phone_confirmed()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v text;
  other uuid;
begin
  if new.phone is null or new.phone = '' or new.phone_confirmed_at is null then
    return new;
  end if;
  if old.phone is not distinct from new.phone
     and old.phone_confirmed_at is not distinct from new.phone_confirmed_at then
    return new;
  end if;
  v := '+' || ltrim(new.phone, '+');
  if v !~ '^\+243[0-9]{9}$' then
    return new;
  end if;

  -- Un autre compte avait saisi ce numéro sans jamais le prouver : il le perd.
  for other in
    select id from public.profiles
     where phone_number = v and id <> new.id and phone_verified_at is null
     for update
  loop
    update public.profiles set phone_number = null where id = other;
    perform app_private.notify(
      other,
      'Numéro WhatsApp à mettre à jour',
      'Le numéro WhatsApp de votre profil a été vérifié par son titulaire sur un autre compte. Ajoutez votre propre numéro dans votre profil.',
      'profile', null
    );
  end loop;

  -- Un numéro déjà prouvé par un autre compte n'est jamais déplacé.
  if exists (
    select 1 from public.profiles where phone_number = v and id <> new.id
  ) then
    return new;
  end if;

  update public.profiles
     set phone_number = v,
         phone_verified_at = new.phone_confirmed_at
   where id = new.id;
  return new;
end;
$$;

revoke all on function app_private.auth_phone_confirmed() from public, anon, authenticated;

drop trigger if exists erea_auth_phone_confirmed on auth.users;
create trigger erea_auth_phone_confirmed
  after update of phone, phone_confirmed_at on auth.users
  for each row execute function app_private.auth_phone_confirmed();

-- public.save_profile : un nouveau numéro n'est plus considéré comme vérifié.
CREATE OR REPLACE FUNCTION public.save_profile(p_name text, p_phone text, p_avatar text DEFAULT NULL::text, p_role text DEFAULT NULL::text)
 RETURNS profiles
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  u uuid := app_private.active_user();
  p profiles;
  changed boolean;
  verified_phone text;
begin
  -- Numéro WhatsApp obligatoire pour tous (un numéro vide ne passe plus).
  if length(trim(coalesce(p_name, ''))) not between 2 and 120
     or coalesce(p_phone, '') !~ '^\+243[0-9]{9}$' then
    raise exception 'Vérifiez votre nom et votre numéro WhatsApp +243.';
  end if;
  if exists(select 1 from profiles where phone_number=p_phone and id<>u) then
    raise exception 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.';
  end if;
  select * into p from profiles where id=u for update;
  -- Numéro déjà prouvé dans Supabase Auth pour ce compte.
  select case when phone_confirmed_at is not null and coalesce(phone, '') <> ''
              then '+' || ltrim(phone, '+') end
    into verified_phone
    from auth.users where id = u;
  -- Seul un changement de nom relance la vérification d'identité.
  changed := p.full_name <> trim(p_name);
  if p_role='pro' and p.role='client' then
    update profiles set role='pro' where id=u;
    insert into pro_profiles(id) values(u) on conflict do nothing;
    insert into wallet_accounts(pro_id,currency) values(u,'CDF') on conflict do nothing;
  end if;
  if p_avatar is not null and split_part(p_avatar,'/',1)<>u::text then raise exception 'Photo invalide.'; end if;
  update profiles
     set full_name=trim(p_name),
         phone_number=p_phone,
         avatar_path=coalesce(p_avatar,avatar_path),
         phone_verified_at=case
           when p_phone = verified_phone then coalesce(p.phone_verified_at, now())
           when p_phone = p.phone_number then p.phone_verified_at
           else null
         end
   where id=u returning * into p;
  if changed then
    update pro_profiles
    set verification_status=case when verification_status='approved' then 'pending' else verification_status end,
        is_live=false
    where id=u;
  end if;
  return p;
end;
$function$;

-- Journal des envois WhatsApp (hook Send SMS). Lecture et écriture
-- uniquement par le service_role, à travers les deux fonctions ci-dessous.
create table if not exists app_private.whatsapp_otp_sends (
  id bigint generated always as identity primary key,
  phone text not null,
  user_id uuid,
  status text not null default 'pending'
    check (status in ('pending', 'sent', 'failed', 'blocked')),
  provider_message_id text,
  error_code text,
  created_at timestamptz not null default now()
);
create index if not exists whatsapp_otp_sends_phone_created_idx
  on app_private.whatsapp_otp_sends(phone, created_at desc);
alter table app_private.whatsapp_otp_sends enable row level security;
revoke all on app_private.whatsapp_otp_sends from public, anon, authenticated;

-- Réserve un envoi pour ce numéro, ou le refuse si les limites sont dépassées
-- (5 codes par heure et 10 par jour pour un même numéro). Supabase Auth limite
-- déjà un code par minute et par numéro, et le nombre total par heure.
create or replace function public.whatsapp_otp_reserve(p_phone text, p_user uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  last_hour int;
  last_day int;
  new_id bigint;
begin
  if coalesce(p_phone, '') !~ '^\+[1-9][0-9]{7,14}$' then
    raise exception 'Numéro invalide.';
  end if;
  perform pg_advisory_xact_lock(hashtext('whatsapp_otp:' || p_phone));
  select count(*) filter (where created_at > now() - interval '1 hour'),
         count(*)
    into last_hour, last_day
    from app_private.whatsapp_otp_sends
   where phone = p_phone
     and status in ('pending', 'sent')
     and created_at > now() - interval '24 hours';
  if last_hour >= 5 or last_day >= 10 then
    insert into app_private.whatsapp_otp_sends(phone, user_id, status, error_code)
    values (p_phone, p_user, 'blocked', 'too_many_requests');
    return jsonb_build_object('allowed', false);
  end if;
  insert into app_private.whatsapp_otp_sends(phone, user_id)
  values (p_phone, p_user) returning id into new_id;
  -- Conservation limitée : 30 jours.
  delete from app_private.whatsapp_otp_sends
   where phone = p_phone and created_at < now() - interval '30 days';
  return jsonb_build_object('allowed', true, 'id', new_id);
end;
$$;

create or replace function public.whatsapp_otp_result(p_id bigint, p_status text, p_message_id text default null, p_error text default null)
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
  update app_private.whatsapp_otp_sends
     set status = case when p_status in ('sent', 'failed') then p_status else status end,
         provider_message_id = left(p_message_id, 200),
         error_code = left(p_error, 120)
   where id = p_id;
$$;

revoke all on function public.whatsapp_otp_reserve(text, uuid) from public, anon, authenticated;
revoke all on function public.whatsapp_otp_result(bigint, text, text, text) from public, anon, authenticated;
grant execute on function public.whatsapp_otp_reserve(text, uuid) to service_role;
grant execute on function public.whatsapp_otp_result(bigint, text, text, text) to service_role;

commit;
