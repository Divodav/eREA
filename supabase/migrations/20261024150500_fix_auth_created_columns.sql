-- Migration: Sync auth_created trigger function with canonical public.profiles columns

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

notify pgrst, 'reload schema';
