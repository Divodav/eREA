create function public.save_avatar(p_avatar text) returns public.profiles language plpgsql security definer set search_path=public,pg_temp as $$
declare u uuid:=app_private.active_user(); p public.profiles;
begin
 if p_avatar is null or length(trim(p_avatar))<3 or split_part(trim(p_avatar),'/',1)<>u::text then
  raise exception 'Photo invalide.' using errcode='22023';
 end if;
 update public.profiles set avatar_path=trim(p_avatar) where id=u returning * into p;
 return p;
end $$;
revoke all on function public.save_avatar(text) from public;
grant execute on function public.save_avatar(text) to authenticated;
