-- The app_settings table is a singleton (id = true). Safe-update protections
-- reject an UPDATE without a predicate, so scope the promo write explicitly.
-- Patch only the promo_live statement in the currently deployed admin_action
-- definition, preserving every other branch of that security-sensitive RPC.
DO $migration$
DECLARE
  function_ddl text;
  patched_ddl text;
BEGIN
  SELECT pg_get_functiondef(
    'public.admin_action(text,uuid,jsonb,text)'::regprocedure
  ) INTO function_ddl;

  IF position('promo_live_enabled' IN function_ddl) = 0 THEN
    RAISE EXCEPTION 'admin_action does not contain the expected promo setting';
  END IF;

  patched_ddl := regexp_replace(
    function_ddl,
    $pattern$UPDATE[[:space:]]+app_settings[[:space:]]+SET[[:space:]]+promo_live_enabled[[:space:]]*=[[:space:]]*coalesce\(\(p_data->>'enabled'\)::boolean,[[:space:]]*false\),[[:space:]]*updated_at[[:space:]]*=[[:space:]]*now\(\);$pattern$,
    $replacement$UPDATE app_settings SET promo_live_enabled = coalesce((p_data->>'enabled')::boolean, false), updated_at = now() WHERE id = true;$replacement$,
    'gi'
  );

  IF patched_ddl = function_ddl THEN
    RAISE EXCEPTION 'Expected unfiltered promo update was not found in admin_action';
  END IF;

  EXECUTE patched_ddl;
END;
$migration$;
