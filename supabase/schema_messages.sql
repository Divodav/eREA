-- ============================================================
-- REA App — Tables Messagerie (Phase 12)
-- Ajouter dans Supabase Dashboard → SQL Editor → Run
-- ============================================================

-- ── CONVERSATIONS ─────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS conversations (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id     UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  provider_id   UUID NOT NULL REFERENCES providers(id) ON DELETE CASCADE,
  booking_id    UUID REFERENCES bookings(id),
  last_message  TEXT,
  last_sender   UUID,
  unread_client INT DEFAULT 0,
  unread_provider INT DEFAULT 0,
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  updated_at    TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(client_id, provider_id)
);

CREATE TRIGGER conversations_updated_at
  BEFORE UPDATE ON conversations
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ── MESSAGES ──────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS messages (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id   UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id         UUID NOT NULL,
  content           TEXT NOT NULL,
  is_read           BOOLEAN DEFAULT false,
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

-- Index pour la pagination des messages
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id, created_at);

-- ── TRIGGER : mise à jour last_message dans conversations ─────────────────────

CREATE OR REPLACE FUNCTION update_conversation_last_message()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE conversations SET
    last_message = NEW.content,
    last_sender = NEW.sender_id,
    updated_at = NOW()
  WHERE id = NEW.conversation_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

ALTER FUNCTION public.update_conversation_last_message() SET search_path = public;

CREATE TRIGGER messages_update_conversation
  AFTER INSERT ON messages
  FOR EACH ROW EXECUTE FUNCTION update_conversation_last_message();

-- ── RLS ───────────────────────────────────────────────────────────────────────

ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Conversations : visible par le client ou le prestataire concerné
CREATE POLICY "conversations_participants" ON conversations
  FOR ALL USING (
    auth.uid() = client_id OR auth.uid() = provider_id
  );

-- Messages : visible par les participants de la conversation
CREATE POLICY "messages_participants" ON messages
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id = conversation_id
        AND (c.client_id = auth.uid() OR c.provider_id = auth.uid())
    )
  );

-- ── REALTIME ──────────────────────────────────────────────────────────────────
-- Activer Realtime sur la table messages dans :
-- Supabase Dashboard → Database → Replication → Tables → messages → Enable

-- Pour activer via SQL (si disponible) :
-- ALTER PUBLICATION supabase_realtime ADD TABLE messages;
