# 08 — Modèle de Données & Schéma PostgreSQL (BDD)

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **SGBD** : PostgreSQL 15+ avec extension PostGIS  
> **Structure** : 24 tables réparties dans les schémas `public` et `app_private`  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Diagramme Entité-Association (Mermaid ERD)

```mermaid
erDiagram
    PROFILES ||--o| PRO_PROFILES : "étend (artisan)"
    PROFILES ||--o| ADMIN_MEMBERSHIPS : "rôle admin"
    PRO_PROFILES ||--o{ PRO_SERVICES : "propose"
    PRO_PROFILES ||--o| SALONS : "possède salon"
    PRO_PROFILES ||--o{ PRO_DOCUMENTS : "téléverse KYC"
    PRO_PROFILES ||--o{ WALLET_ACCOUNTS : "détient"
    PRO_PROFILES ||--o{ WALLET_TRANSACTIONS : "historique ledger"
    PRO_PROFILES ||--o{ RECHARGE_REQUESTS : "recharge Flexpaie"

    PROFILES ||--o{ ORDER_QUOTES : "demande devis"
    ORDER_QUOTES ||--|| ORDERS : "se transforme en"
    ORDERS ||--|| ORDER_LOCATIONS : "coordonnées & repères"
    ORDERS ||--o{ DISPATCH_OFFERS : "cascade d'offres"
    ORDERS ||--o{ ORDER_EVENTS : "traçabilité états"
    ORDERS ||--o| REVIEWS : "reçoit évaluation"
    ORDERS ||--o{ DISPUTES : "peut faire l'objet de"
    ORDERS ||--o{ ORDER_MESSAGES : "messagerie temps réel"
    DISPUTES ||--o{ DISPUTE_MESSAGES : "échanges contradictoires"

    PROFILES ||--o{ NOTIFICATIONS : "reçoit"
    PROFILES ||--o{ DEVICE_TOKENS : "enregistre tokens FCM"
```

---

## 2. Types Énumérés (ENUM) & Extensions

```sql
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;

CREATE TYPE public.user_role AS ENUM ('client', 'pro', 'admin');
CREATE TYPE public.order_status AS ENUM ('pending', 'accepted', 'in_progress', 'completed', 'cancelled');
CREATE TYPE public.service_type AS ENUM ('coiffure_homme', 'nails', 'makeup');
CREATE TYPE public.travel_option AS ENUM ('pro_moves', 'client_moves');
CREATE TYPE public.currency_code AS ENUM ('USD', 'CDF');
```

---

## 3. Dictionnaire des Tables Principales

### 3.1. Gestion de l'Identité & Profils

#### Table `public.profiles`
Étire la table interne `auth.users` de Supabase.
- `id` (UUID, PK) : Référence `auth.users(id) ON DELETE CASCADE`.
- `role` (`user_role`) : Rôle applicatif (`client`, `pro`, `admin`).
- `full_name` (TEXT) : Nom et prénom de l'utilisateur (max 120 caractères).
- `phone_number` (TEXT, UNIQUE) : Format international strict `+243[0-9]{9}`.
- `avatar_path` (TEXT) : Chemin dans Supabase Storage.
- `is_suspended` (BOOLEAN) : Indicateur de blocage sécurité (défaut `false`).
- `suspension_reason` (TEXT) : Motif de la sanction.
- `deleted_at` (TIMESTAMPTZ) : Horodatage d'anonymisation / suppression.

#### Table `public.pro_profiles`
Spécifique aux artisans prestataires de beauté.
- `id` (UUID, PK) : Référence `public.profiles(id)`.
- `verification_status` (TEXT) : Statut KYC (`draft`, `pending`, `approved`, `rejected`).
- `verification_reason` (TEXT) : Motif motivé en cas de rejet par l'admin.
- `document_type` (TEXT) : Type de document (`ceni`, `passport`, `driving_license`).
- `is_live` (BOOLEAN) : Disponibilité active pour recevoir des offres.
- `is_in_service` (BOOLEAN) : Actuellement en trajet ou en soin.
- `active_currency` (`currency_code`) : Devise de travail (`CDF` ou `USD`).
- `current_lat` / `current_lng` (FLOAT8) : Coordonnées GPS temps réel.
- `location` (GEOGRAPHY) : Point spatial PostGIS indexé pour la recherche de proximité.
- `heartbeat_at` (TIMESTAMPTZ) : Horodatage du dernier signal de vie GPS.
- `system_score` (INTEGER) : Score algorithmique de confiance (0 à 100, défaut 100).
- *Index spatial* : `CREATE INDEX pro_location_idx ON public.pro_profiles USING gist(location);`

#### Table `public.salons`
Informations sur les établissements physiques partenaires.
- `id` (UUID, PK) : Identifiant unique.
- `pro_id` (UUID, UNIQUE) : Référence `public.pro_profiles(id)`.
- `name` (TEXT) : Nom commercial de l'établissement.
- `address` (TEXT) : Adresse physique complète.
- `lat` / `lng` (FLOAT8) : Position GPS fixe du salon.
- `photos` (TEXT[]) : Tableau d'URLs des photos du salon (max 5 photos).
- `hours` (JSONB) : Plages horaires d'ouverture hebdomadaires.
- `is_active` (BOOLEAN) : Salon ouvert aux réservations.

---

### 3.2. Moteur de Devis & Commandes

#### Table `public.order_quotes`
Stocke l'estimation tarifaire calculée avant confirmation.
- `id` (UUID, PK) : Identifiant unique du devis.
- `client_id` (UUID) : Référence `public.profiles(id)`.
- `service_type` (`service_type`) : Service choisi (`coiffure_homme`, `nails`, `makeup`).
- `travel_option` (`travel_option`) : `pro_moves` (domicile) ou `client_moves` (salon).
- `currency` (`currency_code`) : Devise du devis (`CDF` ou `USD`).
- `base_price` (NUMERIC) : Prix de base de la prestation.
- `distance_km` (NUMERIC) : Distance routière calculée par Google Routes.
- `travel_price` (NUMERIC) : Frais kilométriques de déplacement.
- `night_surcharge` (NUMERIC) : Majoration de nuit (22h-06h).
- `total` (NUMERIC) : Montant total ferme ($P_{base} + \text{Travel} + \text{Night}$).
- `commission_rate` (NUMERIC) : Taux de commission (0.20 = 20 %).
- `commission_amount` (NUMERIC) : Montant prélevé sur le pro.
- `candidates` (JSONB) : Liste ordonnée des artisans éligibles.
- `expires_at` (TIMESTAMPTZ) : Date d'expiration du devis (création + 2 minutes).

#### Table `public.orders`
La table centrale matérialisant la commande.
- `id` (UUID, PK) : Identifiant unique de commande.
- `quote_id` (UUID, UNIQUE) : Référence `public.order_quotes(id)`.
- `client_id` (UUID) : Référence `public.profiles(id)`.
- `pro_id` (UUID) : Référence `public.pro_profiles(id)` (assigné dès acceptation).
- `status` (`order_status`) : `pending`, `accepted`, `in_progress`, `completed`, `cancelled`.
- `estimated_price` (NUMERIC) : Montant total à régler en espèces.
- `penalty_amount` (NUMERIC) : Montant de la pénalité débitée en cas d'annulation abusive.
- `accepted_at`, `arrived_at`, `started_at`, `completed_at`, `cancelled_at` : Horodatages de suivi.
- `search_expires_at` (TIMESTAMPTZ) : Expiration de la phase de recherche (180 s).

#### Table `public.order_locations`
Gestion stricte des coordonnées pour préserver la vie privée.
- `order_id` (UUID, PK) : Référence `public.orders(id)`.
- `origin_lat` / `origin_lng` (FLOAT8) : Coordonnées réelles du client.
- `address` (TEXT) : Adresse textuelle déclarée.
- `landmark` (TEXT) : Repère visuel local à Kinshasa (obligatoire).
- `pro_lat` / `pro_lng` (FLOAT8) : Position GPS de l'artisan mise à jour en direct.

#### Table `public.order_messages` *(ajoutée — migration 20261029120000)*
Messagerie temps réel entre le client et l'artisan sur une commande active.
- `id` (UUID, PK) : Identifiant unique du message.
- `order_id` (UUID) : Référence `public.orders(id) ON DELETE CASCADE`.
- `sender_id` (UUID) : Référence `auth.users(id)` — auteur du message (client ou pro).
- `body` (TEXT) : Contenu textuel du message (max 2 000 caractères).
- `created_at` (TIMESTAMPTZ) : Horodatage d'envoi (défaut `now()`).
- *RLS* : Le client et le pro de la commande peuvent lire et insérer. Aucun tiers ne peut accéder aux messages.
- *Realtime* : Table activée dans Supabase Realtime pour synchronisation instantanée des bulles de chat.

---

### 3.3. Portefeuille & Grand Livre Financier

#### Table `public.wallet_accounts`
Solde courant par professionnel et par devise.
- `pro_id` (UUID, PK) : Référence `public.pro_profiles(id)`.
- `currency` (`currency_code`, PK) : `CDF` ou `USD`.
- `balance` (NUMERIC) : Solde disponible en temps réel.
- `updated_at` (TIMESTAMPTZ) : Date de dernière modification.

#### Table `public.wallet_transactions`
Grand livre comptable immuable (Append-only).
- `id` (UUID, PK) : Identifiant unique de transaction.
- `pro_id` (UUID) : Référence `public.pro_profiles(id)`.
- `currency` (`currency_code`) : Devise.
- `amount` (NUMERIC) : Montant positif (crédit) ou négatif (débit).
- `transaction_type` (TEXT) : `recharge`, `commission_deduction`, `penalty`, `admin_adjustment`.
- `order_id` (UUID) : Référence optionnelle `public.orders(id)`.
- `idempotency_key` (TEXT, UNIQUE) : Clé unique anti-rejeu.
- `balance_after` (NUMERIC) : Solde du compte après exécution de l'écriture.

---

## 4. Principales Fonctions Stockées (RPCs)

| Nom de la Fonction RPC | Schéma / Sécurité | Rôle & Traitement Transactionnel |
| :--- | :--- | :--- |
| **`quote_candidates`** | `public` (SECURITY DEFINER) | Filtre les artisans Live dans un rayon de 8 km disposant d'un solde $\ge 15\,000\text{ CDF}$. |
| **`store_quote`** | `public` (SECURITY DEFINER) | Verrouille le prix, calcule la majoration nocturne et insère dans `order_quotes`. |
| **`confirm_order`** | `public` (SECURITY DEFINER) | Instancie la commande en `pending` et déclenche le premier dispatch. |
| **`respond_offer`** | `public` (SECURITY DEFINER) | Traite la réponse d'un artisan (acceptation sous 30s ou passage au suivant). |
| **`progress_order`** | `public` (SECURITY DEFINER) | Fait transiter la course : `arrive` ➔ `start` ➔ `complete` (avec débit commission 20 %). |
| **`cancel_order`** | `public` (SECURITY DEFINER) | Gère l'annulation avec vérification du délai de grâce de 3 min et pénalité de $4\,000\text{ CDF}$. |
| **`post_wallet`** | `app_private` (SECURITY DEFINER) | Exécute les écritures de débit/crédit atomiques avec verrou `SELECT ... FOR UPDATE`. |
| **`get_active_pros`** | `public` (SECURITY DEFINER) | Retourne les artisans actifs (`is_live=true`, `heartbeat_at` récent) avec leur position et le service proposé, via jointure `pro_profiles ⋈ pro_services`. Utilisée par l'écran d'accueil client (section "Artisans actifs autour de vous"). |
