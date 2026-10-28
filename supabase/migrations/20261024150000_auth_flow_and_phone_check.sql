-- Migration: Auth Flow Perfection, OAuth Name Extraction & Pre-Signup Phone Availability Check

create or replace function app_private.auth_created() returns trigger language plpgsql security definer set search_path=public,pg_temp as $$
declare
 r user_role:=case when coalesce(new.raw_user_meta_data->>'app_role',new.raw_user_meta_data->>'requested_role',new.raw_user_meta_data->>'role')='pro' then 'pro'::user_role else 'client'::user_role end;
 p text:=nullif(trim(coalesce(new.raw_user_meta_data->>'phone_number',new.phone,'')),'');
 n text:=left(trim(coalesce(nullif(new.raw_user_meta_data->>'full_name',''),nullif(new.raw_user_meta_data->>'name',''),nullif(new.raw_user_meta_data->>'user_name',''),split_part(coalesce(new.email,'Utilisateur eREA'),'@',1),'Utilisateur eREA')),120);
begin
 if length(n) < 2 then n := 'Utilisateur eREA'; end if;
 if p is not null and p !~ '^\+243[0-9]{9}$' then
  p := null;
 end if;
 if p is not null and exists(select 1 from public.profiles where phone_number=p and id<>new.id) then
  raise exception 'phone_already_exists: Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.' using errcode='23505';
 end if;
 insert into public.profiles(id,role,full_name,phone_number) values(new.id,r,n,p)
 on conflict(id) do update set full_name=coalesce(nullif(excluded.full_name,''),public.profiles.full_name),phone_number=coalesce(excluded.phone_number,public.profiles.phone_number);
 if r='pro' then
  insert into public.pro_profiles(id) values(new.id) on conflict(id) do nothing;
  insert into public.wallet_accounts(pro_id,currency) values(new.id,'USD'),(new.id,'CDF') on conflict(pro_id,currency) do nothing;
 end if;
 return new;
end $$;

create or replace function public.check_phone_available(p_phone text) returns boolean language sql stable security definer set search_path=public,pg_temp as $$
 select not exists(select 1 from public.profiles where phone_number=trim(p_phone) and (auth.uid() is null or id<>auth.uid()));
$$;

create or replace function public.save_profile(p_name text,p_phone text,p_avatar text default null,p_role text default null) returns public.profiles language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); p profiles; changed boolean;
begin
 if length(trim(p_name)) not between 2 and 120 or p_phone !~ '^\+243[0-9]{9}$' then raise exception 'Vérifiez votre nom et votre numéro +243.'; end if;
 if exists(select 1 from profiles where phone_number=p_phone and id<>u) then raise exception 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA.'; end if;
 select * into p from profiles where id=u for update;
 changed:=p.full_name<>trim(p_name) or (p_avatar is not null and p_avatar is distinct from p.avatar_path);
 if p_role='pro' and p.role='client' then
  if exists(select 1 from orders where client_id=u) then raise exception 'Ce compte possède déjà une activité client.'; end if;
  update profiles set role='pro' where id=u;
  insert into pro_profiles(id) values(u) on conflict do nothing;
  insert into wallet_accounts(pro_id,currency) values(u,'USD'),(u,'CDF') on conflict do nothing;
 end if;
 if p_avatar is not null and split_part(p_avatar,'/',1)<>u::text then raise exception 'Photo invalide.'; end if;
 update profiles set full_name=trim(p_name),phone_number=p_phone,avatar_path=coalesce(p_avatar,avatar_path) where id=u returning * into p;
 if changed then update pro_profiles set verification_status=case when verification_status='approved' then 'pending' else verification_status end,is_live=false where id=u; end if;
 return p;
end $$;

grant execute on function public.check_phone_available(text) to anon, authenticated;

notify pgrst, 'reload schema';
