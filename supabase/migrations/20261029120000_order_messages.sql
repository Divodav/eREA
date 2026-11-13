-- =====================================================================
-- Migration: order_messages
-- Table de messagerie temps réel entre client et prestataire
-- pour les commandes actives.
-- =====================================================================

create table if not exists public.order_messages (
  id          uuid        primary key default gen_random_uuid(),
  order_id    uuid        not null references public.orders(id) on delete cascade,
  sender_id   uuid        not null references auth.users(id) on delete cascade,
  body        text        not null check (char_length(body) between 1 and 1000),
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);

-- Index pour requêtes par ordre chronologique
create index if not exists order_messages_order_idx
  on public.order_messages (order_id, created_at asc);

-- RLS : seuls le client et le pro de la commande peuvent lire/écrire
alter table public.order_messages enable row level security;

create policy "order_messages_rw" on public.order_messages
  for all
  to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.client_id = auth.uid() or o.pro_id = auth.uid())
    )
  )
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.client_id = auth.uid() or o.pro_id = auth.uid())
    )
  );

-- Activer Realtime pour les nouveaux messages
alter publication supabase_realtime add table public.order_messages;
