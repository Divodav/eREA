-- Security hardening: anonymous phone enumeration and Admin profile PII.
-- This migration preserves the existing authentication and Admin workflows.

create or replace function public.check_phone_available(p_phone text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select case
    when (select auth.uid()) is null then true
    else not exists (
      select 1
      from public.profiles p
      where p.phone_number = trim(p_phone)
        and p.id <> (select auth.uid())
    )
  end;
$$
;
revoke all on function public.check_phone_available(text) from public
;
grant execute on function public.check_phone_available(text) to anon, authenticated
;
-- Do not expose the fact that a phone number is already registered through
-- the public signup endpoint. The unique constraint remains authoritative.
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
  p text := nullif(trim(coalesce(new.raw_user_meta_data->>'phone_number', new.phone, '')), '');
  n text := left(trim(coalesce(
    nullif(new.raw_user_meta_data->>'full_name', ''),
    nullif(new.raw_user_meta_data->>'name', ''),
    nullif(new.raw_user_meta_data->>'user_name', ''),
    split_part(coalesce(new.email, 'Utilisateur eREA'), '@', 1),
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
$$
;
alter function public.get_active_pros() set search_path = public, pg_temp
;
-- Support and Finance need profile context, but only Super administrators
-- may read the underlying personal data directly.
drop policy if exists admin_read on public.profiles
;
create policy admin_read on public.profiles
  for select to authenticated
  using ((select public.admin_access()) = 'super_admin')
;
create or replace view public.admin_profiles
with (security_barrier = true)
as
select
  p.id,
  case
    when (select public.admin_access()) = 'super_admin' then p.full_name
    else (
      select string_agg(
        left(part, 1) || repeat('•', least(greatest(char_length(part) - 1, 2), 8)),
        ' ' order by ord
      )
      from unnest(regexp_split_to_array(trim(p.full_name), '\s+')) with ordinality as words(part, ord)
    )
  end as full_name,
  case
    when (select public.admin_access()) = 'super_admin' then p.phone_number
    when p.phone_number is null then null
    else '••••••••' || right(p.phone_number, 2)
  end as phone_number,
  case when (select public.admin_access()) = 'super_admin' then p.avatar_path else null end as avatar_path,
  p.role,
  p.is_suspended,
  case when (select public.admin_access()) = 'super_admin' then p.suspension_reason else 'Confidentiel' end as suspension_reason,
  p.deleted_at,
  p.created_at
from public.profiles p
where (select public.admin_access()) in ('super_admin', 'support', 'finance', 'read_only')
;
revoke all on public.admin_profiles from public, anon
;
grant select on public.admin_profiles to authenticated
;
create or replace function public.admin_search_profiles(p_query text, p_limit integer default 8)
returns table(
  id uuid,
  full_name text,
  phone_number text,
  role public.user_role,
  is_suspended boolean,
  created_at timestamptz,
  total_count bigint
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  with actor as (
    select public.admin_access() as admin_role
  ), query_text as (
    select nullif(trim(p_query), '') as value
  ), matched as (
    select p.*
    from public.profiles p
    cross join query_text q
    cross join actor a
    where a.admin_role in ('super_admin', 'support', 'finance', 'read_only')
      and length(q.value) >= 2
      and (
        p.id::text = q.value
        or position(lower(q.value) in lower(coalesce(p.full_name, ''))) > 0
        or position(lower(q.value) in lower(coalesce(p.phone_number, ''))) > 0
      )
  )
  select
    m.id,
    case
      when (select admin_role from actor) = 'super_admin' then m.full_name
      else (
        select string_agg(
          left(part, 1) || repeat('•', least(greatest(char_length(part) - 1, 2), 8)),
          ' ' order by ord
        )
        from unnest(regexp_split_to_array(trim(m.full_name), '\s+')) with ordinality as words(part, ord)
      )
    end,
    case
      when (select admin_role from actor) = 'super_admin' then m.phone_number
      when m.phone_number is null then null
      else '••••••••' || right(m.phone_number, 2)
    end,
    m.role,
    m.is_suspended,
    m.created_at,
    count(*) over ()
  from matched m
  order by m.created_at desc, m.id
  limit least(greatest(coalesce(p_limit, 8), 1), 200);
$$
;
revoke all on function public.admin_search_profiles(text, integer) from public, anon, authenticated
;
grant execute on function public.admin_search_profiles(text, integer) to authenticated
;
notify pgrst, 'reload schema';
