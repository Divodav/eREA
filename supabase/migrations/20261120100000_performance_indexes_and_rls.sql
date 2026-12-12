-- Reduce common account-history scans and avoid per-row JWT helper evaluation.
-- The policy predicates and role scopes remain unchanged.

CREATE INDEX IF NOT EXISTS orders_client_history_idx
  ON public.orders (client_id, created_at DESC)
;
CREATE INDEX IF NOT EXISTS orders_client_status_history_idx
  ON public.orders (client_id, status, created_at DESC)
;
CREATE INDEX IF NOT EXISTS orders_pro_status_history_idx
  ON public.orders (pro_id, status, created_at DESC)
;
CREATE INDEX IF NOT EXISTS profiles_suspended_clients_idx
  ON public.profiles (role, is_suspended, created_at DESC)
;
CREATE INDEX IF NOT EXISTS pro_verification_queue_idx
  ON public.pro_profiles (verification_status, updated_at ASC)
;
CREATE INDEX IF NOT EXISTS pro_stale_live_idx
  ON public.pro_profiles (heartbeat_at ASC) WHERE is_live
;
CREATE INDEX IF NOT EXISTS order_events_order_history_idx
  ON public.order_events (order_id, created_at ASC)
;
CREATE INDEX IF NOT EXISTS orders_pending_queue_idx
  ON public.orders (status, created_at ASC)
;
CREATE INDEX IF NOT EXISTS orders_salon_client_idx
  ON public.orders (salon_id, client_id)
;
CREATE INDEX IF NOT EXISTS dispatch_order_status_idx
  ON public.dispatch_offers (order_id, status)
;
CREATE INDEX IF NOT EXISTS recharge_pro_history_idx
  ON public.recharge_requests (pro_id, created_at DESC)
;
CREATE INDEX IF NOT EXISTS recharge_queue_idx
  ON public.recharge_requests (status, created_at ASC)
;
CREATE INDEX IF NOT EXISTS reviews_pro_history_idx
  ON public.reviews (pro_id, created_at DESC)
;
CREATE INDEX IF NOT EXISTS reviews_report_queue_idx
  ON public.reviews (status, created_at ASC)
;
CREATE INDEX IF NOT EXISTS dispute_messages_dispute_history_idx
  ON public.dispute_messages (dispute_id, created_at ASC)
;
CREATE INDEX IF NOT EXISTS payment_events_recharge_idx
  ON public.payment_events (recharge_id, created_at DESC)
;
CREATE INDEX IF NOT EXISTS disputes_order_idx
  ON public.disputes (order_id)
;
CREATE INDEX IF NOT EXISTS disputes_queue_idx
  ON public.disputes (status, created_at ASC)
;
-- The order detail view listens only to events attached to the open order.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1
       FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'order_events'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.order_events;
  END IF;
END;
$$
;
ALTER POLICY own_profile ON public.profiles
  USING (id = (SELECT auth.uid()))
;
ALTER POLICY own_pro ON public.pro_profiles
  USING (id = (SELECT auth.uid()))
;
ALTER POLICY own_membership ON public.admin_memberships
  USING (user_id = (SELECT auth.uid()))
;
ALTER POLICY own_wallet ON public.wallet_accounts
  USING (pro_id = (SELECT auth.uid()))
;
ALTER POLICY own_services ON public.pro_services
  USING (pro_id = (SELECT auth.uid()))
;
ALTER POLICY own_salon ON public.salons
  USING (
    pro_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.salon_id = salons.id
        AND o.client_id = (SELECT auth.uid())
    )
  )
;
ALTER POLICY own_documents ON public.pro_documents
  USING (pro_id = (SELECT auth.uid()))
;
ALTER POLICY own_quote ON public.order_quotes
  USING (client_id = (SELECT auth.uid()))
;
ALTER POLICY own_order ON public.orders
  USING (client_id = (SELECT auth.uid()) OR pro_id = (SELECT auth.uid()))
;
ALTER POLICY own_order_location ON public.order_locations
  USING (
    EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.id = order_id
        AND (
          o.client_id = (SELECT auth.uid())
          OR (
            o.pro_id = (SELECT auth.uid())
            AND o.status IN ('accepted', 'in_progress', 'completed')
          )
        )
    )
  )
;
ALTER POLICY own_offers ON public.dispatch_offers
  USING (pro_id = (SELECT auth.uid()) AND status <> 'queued')
;
ALTER POLICY own_events ON public.order_events
  USING (
    EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.id = order_id
        AND (o.client_id = (SELECT auth.uid()) OR o.pro_id = (SELECT auth.uid()))
    )
  )
;
ALTER POLICY own_transactions ON public.wallet_transactions
  USING (pro_id = (SELECT auth.uid()))
;
ALTER POLICY own_recharges ON public.recharge_requests
  USING (pro_id = (SELECT auth.uid()))
;
ALTER POLICY visible_reviews ON public.reviews
  USING (
    status = 'published'
    OR client_id = (SELECT auth.uid())
    OR pro_id = (SELECT auth.uid())
  )
;
ALTER POLICY own_disputes ON public.disputes
  USING (
    EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.id = order_id
        AND (o.client_id = (SELECT auth.uid()) OR o.pro_id = (SELECT auth.uid()))
    )
  )
;
ALTER POLICY own_notifications ON public.notifications
  USING (user_id = (SELECT auth.uid()))
;
ALTER POLICY erea_upload ON storage.objects
  WITH CHECK (
    bucket_id IN ('avatars', 'salons', 'kyc-documents', 'dispute-attachments')
    AND (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND EXISTS (
      SELECT 1
      FROM public.profiles
      WHERE id = (SELECT auth.uid())
        AND NOT is_suspended
        AND deleted_at IS NULL
    )
  )
;
ALTER POLICY erea_own_files ON storage.objects
  USING (
    (storage.foldername(name))[1] = (SELECT auth.uid())::text
    AND bucket_id IN ('avatars', 'salons', 'kyc-documents', 'dispute-attachments')
  )
;
-- Keep permission behavior exactly the same while evaluating the stable role
-- lookup once per statement rather than once for every candidate row.
DO $$
DECLARE
  p record;
BEGIN
  FOR p IN
    SELECT tablename, qual
    FROM pg_policies
    WHERE schemaname = 'public'
      AND policyname = 'admin_read'
      AND qual LIKE '%admin_access()%'
  LOOP
    EXECUTE format(
      'ALTER POLICY admin_read ON public.%I USING (%s)',
      p.tablename,
      CASE
        WHEN p.qual LIKE '%public.admin_access()%'
          THEN replace(p.qual, 'public.admin_access()', '(SELECT public.admin_access())')
        ELSE replace(p.qual, 'admin_access()', '(SELECT public.admin_access())')
      END
    );
  END LOOP;
END;
$$;
