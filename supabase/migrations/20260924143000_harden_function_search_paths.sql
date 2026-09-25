-- Pin function lookup paths to prevent objects from a caller-controlled schema
-- from being resolved by application functions.

ALTER FUNCTION public.update_updated_at() SET search_path = public;
ALTER FUNCTION public.update_provider_rating() SET search_path = public;
ALTER FUNCTION public.search_providers(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, UUID, DOUBLE PRECISION)
  SET search_path = public;
ALTER FUNCTION public.update_conversation_last_message() SET search_path = public;
