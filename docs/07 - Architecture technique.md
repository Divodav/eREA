# 07 — Architecture Technique & Infrastructure

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Composants** : Applications Flutter, Frontend React, Backend Supabase BaaS, Services Tiers  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Schéma d'Architecture Globale

```mermaid
flowchart TB
    subgraph Clients["Applications Utilisateurs (Frontends)"]
        ClientApp["eREA Client<br/>(Flutter Android/iOS)"]
        ProApp["eREA Pro<br/>(Flutter Android/iOS)"]
        AdminApp["eREA Admin<br/>(React 18 / Vite / Tailwind)<br/>admin.erea-app.com"]
        WebApp["eREA Web Vitrine<br/>(React / Vite)<br/>erea-app.com"]
    end

    subgraph Gateway["Réseau & Sécurité"]
        TLS["Chiffrement TLS 1.3 / HTTPS"]
        CORS["Contrôle d'accès CORS (ALLOWED_ORIGINS)"]
    end

    subgraph SupabaseCloud["Plateforme Backend (Supabase Managed Cloud)"]
        Auth["Supabase Auth (GoTrue)<br/>AAL2 MFA / TOTP / OAuth"]
        PostgreSQL[("PostgreSQL 15+ & PostGIS<br/>Row Level Security (RLS)<br/>24 Tables / Triggers / RPCs")]
        Storage["Supabase Storage<br/>Buckets privés (pro-documents, disputes)"]
        Realtime["Supabase Realtime (WebSocket)<br/>Mises à jour statuts & GPS<br/>Table order_messages (chat temps réel)"]
    end

    subgraph EdgeFunctions["Serveurs d'Exécution (Supabase Edge Functions - Deno)"]
        EF_Quote["quote-order<br/>(Calcul devis Google Routes)"]
        EF_Dispatch["dispatch-worker<br/>(Cascade d'offres)"]
        EF_Flexpay["process-recharge & webhook<br/>(Passerelle Mobile Money)"]
        EF_Admin["admin-invite & document-url<br/>(URLs signées 120s & invitations)"]
        EF_Delete["delete-account<br/>(Suppression légale)"]
    end

    subgraph ThirdParty["Services Tiers & Intégrations"]
        GoogleMaps["Google Maps SDK<br/>(Cartographie mobile & web)"]
        GoogleRoutes["Google Routes API v2<br/>(Distance Matrix & trafic)"]
        FCM["Firebase Cloud Messaging (FCM)<br/>(Push prioritaire 30s)"]
        FlexpaieGateway["Flexpaie API (SCOPA SARL)<br/>(M-Pesa, Orange, Airtel, Afrimoney)"]
        SMTPService["SMTP Transactionnel<br/>(no-reply@erea-app.com)"]
    end

    ClientApp --> TLS
    ProApp --> TLS
    AdminApp --> TLS
    WebApp --> TLS

    TLS --> CORS
    CORS --> Auth
    CORS --> PostgreSQL
    CORS --> Storage
    CORS --> Realtime
    CORS --> EdgeFunctions

    EF_Quote --> GoogleRoutes
    EF_Dispatch --> FCM
    EF_Flexpay --> FlexpaieGateway
    EF_Admin --> SMTPService
    ClientApp --> GoogleMaps
    ProApp --> GoogleMaps
```

---

## 2. Stack Technique Détaillée

### 2.1. Applications Mobiles (Client & Pro)
- **Framework** : **Flutter 3.x** / **Dart 3.x**
- **Architecture d'état** : **BLoC / Cubit** (séparation stricte Domain / Data / Presentation).
- **Packages Internes Partagés** :
  - `packages/erea_ui` : Bibliothèque des composants graphiques (thèmes jaune/noir, typographies Montserrat/Inter, boutons, badges, fiches de prestataires).
  - `packages/erea_mobile` : Helpers communs (gestion de session, client Supabase, gestion des permissions GPS et notifications).
- **Dépendances Clés** :
  - `google_maps_flutter` : Affichage de la carte dynamique, des marqueurs d'artisans et du tracé d'itinéraire.
  - `firebase_messaging` : Réception des notifications push de réveil d'application en veille.
  - `url_launcher` : Ouverture fluide de WhatsApp (`whatsapp://send?phone=...`) et des appels téléphoniques.
- **Mécanisme de Fallback Cartographique** : Le flag de compilation `GOOGLE_MAPS_ENABLED` (`bool.fromEnvironment`) permet de basculer entre Google Maps SDK et un fond de carte Kinshasa stylisé (`CustomPainter`) sans clé API. Activé en phase de développement ou hors connexion.

### 2.2. Console d'Administration Web (`apps/erea_admin`)
- **Framework** : **React 18** avec bundler **Vite** (Single Page Application).
- **Styling** : **Tailwind CSS** (charte sombre professionnelle avec accents de sécurité et statuts colorés).
- **Icônes** : `lucide-react`.
- **Sécurité Navigateur** :
  - Aucun secret ou clé `service_role` dans le bundle compilé.
  - Authentification renforcée obligatoire : **AAL2 (TOTP Authenticator)**.
  - Rôles RBAC stricts (`super_admin`, `support`, `finance`, `read_only`).

### 2.3. Portail Web Public (`apps/erea_web`)
- **Hébergement** : Domaine officiel **`https://erea-app.com`**.
- **Rôle** : Vitrine grand public, liens vers les stores, formulaire de contact et mentions légales.

---

## 3. Inventaire des Edge Functions Supabase (Deno / TypeScript)

Les 8 fonctions serverless s'exécutent dans un runtime Deno sécurisé au plus proche de la base de données :

| Fonction | Fichier source | Déclencheur / Endpoint | Rôle & Intégrations tierces |
| :--- | :--- | :--- | :--- |
| **`quote-order`** | `supabase/functions/quote-order/index.ts` | Appel RPC Client (POST) | Contacte **Google Routes API v2** (`computeRouteMatrix`), valide que la position se trouve à Kinshasa, verrouille le devis ferme dans `order_quotes`. |
| **`dispatch-worker`** | `supabase/functions/dispatch-worker/index.ts` | Événement BDD ou Cron | Pilote la cascade des offres de 30s. Si un pro refuse ou expire, bascule immédiatement au candidat suivant. |
| **`process-recharge`** | `supabase/functions/process-recharge/index.ts` | Appel RPC Pro (POST) | Appelle l'API Flexpaie (`/paymentService`) avec le token secret pour envoyer le push USSD Mobile Money. |
| **`flexpaie-webhook`** | `supabase/functions/flexpaie-webhook/index.ts` | Callback HTTP Flexpaie (POST) | Endpoint public sans JWT (`verify_jwt=false`). Vérifie la signature et l'idempotence, puis crédite le Wallet Pro. |
| **`reconcile-recharge`**| `supabase/functions/reconcile-recharge/index.ts` | Cron périodique | Interroge `apicheck.flexpaie.com` pour résoudre les transactions en attente ou inconnues. |
| **`admin-invite`** | `supabase/functions/admin-invite/index.ts` | Action Super Admin (POST) | Génère le jeton d'invitation et transmet l'email avec le lien `https://admin.erea-app.com`. |
| **`admin-document-url`**| `supabase/functions/admin-document-url/index.ts`| Action Admin AAL2 (POST) | Génère une URL signée temporaire de **120 secondes** pour afficher les pièces d'identité KYC et pièces de litige. |
| **`delete-account`** | `supabase/functions/delete-account/index.ts` | Action Utilisateur (POST) | Anonymise et supprime irréversiblement les données personnelles conformément à la loi. |

> [!NOTE]
> **RPCs PostgreSQL complémentaires** (appelées directement depuis Flutter via `supabase.rpc()`, sans passer par une Edge Function) : `get_active_pros` (artisans actifs pour l'accueil client), `quote_candidates`, `store_quote`, `confirm_order`, `respond_offer`, `progress_order`, `cancel_order`, `post_wallet`.

---

## 4. Gestion des Secrets & Variables d'Environnement

Les clés d'accès sensibles sont cloisonnées hors du code source et déclarées dans les coffres de secrets Supabase :

```bash
# Secrets déclarés sur le projet Supabase Cloud
npx supabase secrets set GOOGLE_ROUTES_API_KEY="AIzaSy..."
npx supabase secrets set FIREBASE_SERVICE_ACCOUNT='{"type":"service_account",...}'
npx supabase secrets set FLEXPAIE_TOKEN="flx_live_sec_..."
npx supabase secrets set FLEXPAIE_MERCHANT="SCOPA"
npx supabase secrets set ADMIN_URL="https://admin.erea-app.com"
npx supabase secrets set ALLOWED_ORIGINS="https://admin.erea-app.com,https://erea-app.com"
```
