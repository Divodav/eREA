-- RLS is automatically enabled for new public tables on this project.
-- Add the explicit read policies required for service discovery.

CREATE POLICY "categories_public_read" ON public.categories
  FOR SELECT USING (is_active = true);

CREATE POLICY "provider_categories_public_read" ON public.provider_categories
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.providers p
      WHERE p.id = provider_id AND p.is_active = true
    )
  );
