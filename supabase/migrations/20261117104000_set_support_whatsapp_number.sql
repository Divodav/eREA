alter table public.app_settings
  alter column support_phone set default '+243817947605';

update public.app_settings
set support_phone = '+243817947605', updated_at = now()
where id = true;
