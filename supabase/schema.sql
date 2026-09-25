-- ============================================================
-- REA App — Schéma Supabase PostgreSQL
-- Coller dans : Supabase Dashboard → SQL Editor → Run
-- ============================================================

-- Extensions
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS postgis; -- pour géolocalisation

-- ──────────────────────────────────────────────────────────────
-- ENUMS
-- ──────────────────────────────────────────────────────────────

CREATE TYPE booking_status AS ENUM (
  'pending', 'accepted', 'confirmed', 'in_progress',
  'done', 'refused', 'cancelled_by_client',
  'cancelled_by_provider', 'expired', 'disputed', 'refunded'
);

CREATE TYPE booking_mode AS ENUM ('at_provider', 'at_home');

CREATE TYPE payment_status AS ENUM ('pending', 'completed', 'failed', 'refunded');

CREATE TYPE service_category AS ENUM ('coiffure_homme', 'coiffure_femme', 'onglerie');

-- ──────────────────────────────────────────────────────────────
-- PROFILES (clients)
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS profiles (
  id            UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  first_name    TEXT NOT NULL,
  last_name     TEXT NOT NULL,
  phone         TEXT,
  photo_url     TEXT,
  address       TEXT,
  latitude      DOUBLE PRECISION,
  longitude     DOUBLE PRECISION,
  is_active     BOOLEAN DEFAULT true,
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  updated_at    TIMESTAMPTZ DEFAULT NOW()
);

-- Trigger : updated_at auto
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

ALTER FUNCTION public.update_updated_at() SET search_path = public;

CREATE TRIGGER profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ──────────────────────────────────────────────────────────────
-- CATEGORIES
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS categories (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  icon_emoji  TEXT,
  sort_order  INT DEFAULT 0,
  is_active   BOOLEAN DEFAULT true
);

INSERT INTO categories (name, icon_emoji, sort_order) VALUES
  ('Coiffure homme', '👨', 1),
  ('Coiffure femme', '👩', 2),
  ('Onglerie',       '💅', 3);

-- ──────────────────────────────────────────────────────────────
-- PROVIDERS (prestataires)
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS providers (
  id                    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  first_name            TEXT NOT NULL,
  last_name             TEXT NOT NULL,
  phone                 TEXT,
  photo_url             TEXT,
  bio                   TEXT,
  address               TEXT,
  location              GEOGRAPHY(POINT, 4326),  -- PostGIS point
  is_verified           BOOLEAN DEFAULT false,
  is_active             BOOLEAN DEFAULT true,
  offers_home_service   BOOLEAN DEFAULT false,
  home_service_radius   DOUBLE PRECISION DEFAULT 5.0,  -- km
  rating                DOUBLE PRECISION DEFAULT 0.0,
  review_count          INT DEFAULT 0,
  wallet_balance        DECIMAL(10,2) DEFAULT 0.00,
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  updated_at            TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER providers_updated_at
  BEFORE UPDATE ON providers
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Table de liaison provider ↔ categories
CREATE TABLE IF NOT EXISTS provider_categories (
  provider_id   UUID REFERENCES providers(id) ON DELETE CASCADE,
  category_id   UUID REFERENCES categories(id) ON DELETE CASCADE,
  PRIMARY KEY (provider_id, category_id)
);

-- ──────────────────────────────────────────────────────────────
-- SERVICES
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS services (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  provider_id       UUID NOT NULL REFERENCES providers(id) ON DELETE CASCADE,
  category_id       UUID NOT NULL REFERENCES categories(id),
  name              TEXT NOT NULL,
  description       TEXT,
  price             DECIMAL(10,2) NOT NULL,
  duration_minutes  INT NOT NULL,
  available_at_home BOOLEAN DEFAULT false,
  is_active         BOOLEAN DEFAULT true,
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

-- ──────────────────────────────────────────────────────────────
-- BOOKINGS (réservations)
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS bookings (
  id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id               UUID NOT NULL REFERENCES profiles(id),
  provider_id             UUID NOT NULL REFERENCES providers(id),
  service_id              UUID NOT NULL REFERENCES services(id),
  status                  booking_status NOT NULL DEFAULT 'pending',
  mode                    booking_mode NOT NULL,
  scheduled_at            TIMESTAMPTZ NOT NULL,
  client_address          TEXT,
  client_location         GEOGRAPHY(POINT, 4326),
  service_price           DECIMAL(10,2) NOT NULL,
  travel_fee              DECIMAL(10,2) DEFAULT 0.00,
  total_amount            DECIMAL(10,2) NOT NULL,
  payment_status          payment_status DEFAULT 'pending',
  payment_transaction_id  TEXT,
  cancellation_reason     TEXT,
  notes                   TEXT,
  created_at              TIMESTAMPTZ DEFAULT NOW(),
  updated_at              TIMESTAMPTZ DEFAULT NOW()
);

CREATE TRIGGER bookings_updated_at
  BEFORE UPDATE ON bookings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Index performance
CREATE INDEX idx_bookings_client_id    ON bookings(client_id);
CREATE INDEX idx_bookings_provider_id  ON bookings(provider_id);
CREATE INDEX idx_bookings_status       ON bookings(status);
CREATE INDEX idx_bookings_scheduled_at ON bookings(scheduled_at);

-- ──────────────────────────────────────────────────────────────
-- TRANSACTIONS (paiements Flexpaie)
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS transactions (
  id            TEXT PRIMARY KEY,  -- ID fourni par Flexpaie
  booking_id    UUID NOT NULL REFERENCES bookings(id),
  amount        DECIMAL(10,2) NOT NULL,
  currency      TEXT DEFAULT 'USD',
  status        payment_status NOT NULL DEFAULT 'pending',
  payment_url   TEXT,
  provider      TEXT DEFAULT 'flexpaie',
  completed_at  TIMESTAMPTZ,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

-- ──────────────────────────────────────────────────────────────
-- REVIEWS (avis)
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS reviews (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id    UUID NOT NULL REFERENCES bookings(id),
  client_id     UUID NOT NULL REFERENCES profiles(id),
  provider_id   UUID NOT NULL REFERENCES providers(id),
  rating        DECIMAL(2,1) NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment       TEXT,
  is_visible    BOOLEAN DEFAULT true,
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(booking_id)  -- un avis par réservation
);

-- Trigger : mise à jour note moyenne prestataire
CREATE OR REPLACE FUNCTION update_provider_rating()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE providers SET
    rating = (SELECT COALESCE(AVG(rating), 0) FROM reviews
              WHERE provider_id = NEW.provider_id AND is_visible = true),
    review_count = (SELECT COUNT(*) FROM reviews
                    WHERE provider_id = NEW.provider_id AND is_visible = true)
  WHERE id = NEW.provider_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

ALTER FUNCTION public.update_provider_rating() SET search_path = public;

CREATE TRIGGER reviews_update_rating
  AFTER INSERT OR UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_provider_rating();

-- ──────────────────────────────────────────────────────────────
-- FAVORITES
-- ──────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS favorites (
  client_id    UUID REFERENCES profiles(id) ON DELETE CASCADE,
  provider_id  UUID REFERENCES providers(id) ON DELETE CASCADE,
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (client_id, provider_id)
);

-- ──────────────────────────────────────────────────────────────
-- ROW LEVEL SECURITY (RLS)
-- ──────────────────────────────────────────────────────────────

-- Activer RLS sur toutes les tables
ALTER TABLE profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories   ENABLE ROW LEVEL SECURITY;
ALTER TABLE providers    ENABLE ROW LEVEL SECURITY;
ALTER TABLE provider_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE services     ENABLE ROW LEVEL SECURITY;
ALTER TABLE bookings     ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews      ENABLE ROW LEVEL SECURITY;
ALTER TABLE favorites    ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

-- Profiles : chaque user voit/modifie uniquement son profil
CREATE POLICY "profiles_self" ON profiles
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Categories and their provider associations are needed to browse services.
CREATE POLICY "categories_public_read" ON categories
  FOR SELECT USING (is_active = true);
CREATE POLICY "provider_categories_public_read" ON provider_categories
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM providers p
      WHERE p.id = provider_id AND p.is_active = true
    )
  );

-- Providers : lecture publique, écriture par le prestataire lui-même
CREATE POLICY "providers_public_read" ON providers
  FOR SELECT USING (is_active = true);
CREATE POLICY "providers_self_write" ON providers
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Services : lecture publique, écriture par le prestataire
CREATE POLICY "services_public_read" ON services
  FOR SELECT USING (is_active = true);
CREATE POLICY "services_provider_write" ON services
  USING (auth.uid() = provider_id)
  WITH CHECK (auth.uid() = provider_id);

-- Bookings : client voit ses réservations, prestataire voit les siennes
CREATE POLICY "bookings_client_read" ON bookings
  FOR SELECT USING (auth.uid() = client_id);
CREATE POLICY "bookings_provider_read" ON bookings
  FOR SELECT USING (auth.uid() = provider_id);
CREATE POLICY "bookings_client_insert" ON bookings
  FOR INSERT WITH CHECK (auth.uid() = client_id);

-- Reviews : lecture publique, écriture par le client
CREATE POLICY "reviews_public_read" ON reviews
  FOR SELECT USING (is_visible = true);
CREATE POLICY "reviews_client_insert" ON reviews
  FOR INSERT WITH CHECK (auth.uid() = client_id);

-- Favorites : chaque client gère les siennes
CREATE POLICY "favorites_self" ON favorites
  USING (auth.uid() = client_id)
  WITH CHECK (auth.uid() = client_id);

-- ──────────────────────────────────────────────────────────────
-- FONCTION : recherche prestataires par géolocalisation
-- ──────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION search_providers(
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  radius_km DOUBLE PRECISION DEFAULT 5.0,
  category_id UUID DEFAULT NULL,
  min_rating DOUBLE PRECISION DEFAULT 0.0
)
RETURNS TABLE (
  id UUID, first_name TEXT, last_name TEXT,
  photo_url TEXT, rating DOUBLE PRECISION, review_count INT,
  is_verified BOOLEAN, offers_home_service BOOLEAN,
  distance_km DOUBLE PRECISION
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    p.id, p.first_name, p.last_name, p.photo_url,
    p.rating, p.review_count, p.is_verified, p.offers_home_service,
    ST_Distance(p.location, ST_MakePoint(lng, lat)::GEOGRAPHY) / 1000 AS distance_km
  FROM providers p
  LEFT JOIN provider_categories pc ON pc.provider_id = p.id
  WHERE
    p.is_active = true
    AND ST_DWithin(p.location, ST_MakePoint(lng, lat)::GEOGRAPHY, radius_km * 1000)
    AND (category_id IS NULL OR pc.category_id = category_id)
    AND p.rating >= min_rating
  ORDER BY distance_km ASC;
END;
$$ LANGUAGE plpgsql;

ALTER FUNCTION public.search_providers(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, UUID, DOUBLE PRECISION)
  SET search_path = public;
