-- Prevent the optional FCM push dispatcher from aborting core writes (for
-- example, an administrator approving a professional's KYC dossier).
-- pg_net may be installed in one schema while its functions are registered
-- in another, so resolve the actual extension-owned http_post routine.
CREATE OR REPLACE FUNCTION app_private.dispatch_notification_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, app_private, vault, pg_catalog, pg_temp
AS $$
DECLARE
  push_url text;
  push_secret text;
  http_schema text;
  request_id bigint;
  payload jsonb;
BEGIN
  BEGIN
    SELECT decrypted_secret INTO push_url
    FROM vault.decrypted_secrets
    WHERE name = 'erea_fcm_push_url'
    LIMIT 1;

    SELECT decrypted_secret INTO push_secret
    FROM vault.decrypted_secrets
    WHERE name = 'erea_fcm_push_secret'
    LIMIT 1;

    IF push_url IS NULL OR push_secret IS NULL THEN
      RETURN NEW;
    END IF;

    SELECT n.nspname INTO http_schema
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    JOIN pg_depend d
      ON d.classid = 'pg_proc'::regclass::oid
     AND d.objid = p.oid
     AND d.refclassid = 'pg_extension'::regclass::oid
     AND d.deptype = 'e'
    JOIN pg_extension e ON e.oid = d.refobjid AND e.extname = 'pg_net'
    WHERE p.proname = 'http_post'
      AND p.pronargs = 5
      AND p.proargtypes[0] = 'text'::regtype::oid
      AND p.proargtypes[1] = 'jsonb'::regtype::oid
      AND p.proargtypes[2] = 'jsonb'::regtype::oid
      AND p.proargtypes[3] = 'jsonb'::regtype::oid
      AND p.proargtypes[4] = 'integer'::regtype::oid
    ORDER BY n.nspname
    LIMIT 1;

    IF http_schema IS NULL THEN
      RETURN NEW;
    END IF;

    payload := jsonb_build_object(
      'type', 'INSERT',
      'table', 'notifications',
      'schema', 'public',
      'record', jsonb_build_object(
        'id', NEW.id,
        'user_id', NEW.user_id,
        'title', NEW.title,
        'body', NEW.body,
        'target', NEW.target,
        'target_id', NEW.target_id,
        'created_at', NEW.created_at
      )
    );

    EXECUTE format(
      'SELECT %I.http_post($1, $2, ''{}''::jsonb, $3, $4)',
      http_schema
    ) INTO request_id USING
      push_url,
      payload,
      jsonb_build_object(
        'Content-Type', 'application/json',
        'x-erea-push-secret', push_secret
      ),
      5000;
  EXCEPTION WHEN OTHERS THEN
    -- Push delivery is best effort; keep the in-app notification and the
    -- business transaction (KYC decision, suspension, etc.) intact.
    RAISE WARNING 'FCM push enqueue failed (SQLSTATE %): %', SQLSTATE, SQLERRM;
  END;

  RETURN NEW;
END;
$$;
