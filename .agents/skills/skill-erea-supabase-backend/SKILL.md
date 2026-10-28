---
name: skill-erea-supabase-backend
description: Architecte et administrateur du backend Supabase de l'écosystème eREA (PostgreSQL, PostGIS, RLS, RPCs, Triggers, Storage et Edge Functions Deno/TypeScript). Utilise cette compétence pour concevoir des migrations SQL, sécuriser les accès via RLS et AAL2, optimiser les requêtes spatiales de Kinshasa et développer des Edge Functions fiables.
---

# Compétence Backend Supabase, PostgreSQL & Sécurité eREA

Cette compétence encadre toutes les opérations sur le backend BaaS Supabase du projet eREA : migrations PostgreSQL (`supabase/migrations/`), fonctions stockées sécurisées (RPCs), politiques de contrôle d'accès en ligne (RLS), indexation spatiale PostGIS et Edge Functions Deno (`supabase/functions/`).

---

## Quand utiliser cette compétence

- Rédaction ou modification de scripts de migration PostgreSQL dans `supabase/migrations/`.
- Création ou renforcement des politiques de sécurité `Row Level Security` (RLS).
- Écriture de fonctions stockées transactionnelles (`SECURITY DEFINER`, RPCs) pour les paiements, le dispatch ou les décisions KYC.
- Optimisation des index et requêtes géographiques PostGIS (communes de Kinshasa, rayon kilométrique de recherche).
- Configuration des buckets de stockage Supabase Storage (`kyc-documents`, `avatars`, `portfolio`) et gestion des URLs signées éphémères.
- Développement et maintenance des Edge Functions Deno/TypeScript (`flexpaie-pay`, `flexpaie-webhook`, `admin-kyc-document-url`).
- Audit de sécurité : détection de récursion RLS, protection contre l'escalade de privilèges et conformité AAL2 MFA.

---

## Architecture de la Base de Données eREA

```text
supabase/
  ├── config.toml            # Configuration de l'environnement Supabase CLI
  ├── migrations/            # Historique des migrations SQL ordonnées par horodatage (YYYYMMDDHHMMSS)
  │     ├── ..._marketplace_phase2.sql
  │     ├── ..._professional_app_backend.sql
  │     ├── ..._admin_console_backend.sql
  │     └── ..._flexpaie_status_reconciliation.sql
  └── functions/             # Deno Edge Functions
        ├── admin-kyc-document-url/  # Génération d'URL signée KYC avec audit log immuable
        ├── flexpaie-pay/            # Déclenchement push USSD Mobile Money
        └── flexpaie-webhook/        # Traitement asynchrone sécurisé du callback Flexpaie
```

---

## Règles d'Or et Normes de Sécurité

### 1. RLS (Row Level Security) Universel
- **Toute table doit avoir `ALTER TABLE ... ENABLE ROW LEVEL SECURITY;` activé**.
- Ne jamais laisser de table accessible sans politique explicite. Par défaut, `REVOKE ALL ON ... FROM PUBLIC, anon, authenticated;` puis octroyer uniquement les verbes nécessaires (`SELECT`, `INSERT`, `UPDATE`).
- Ne jamais exposer la clé `service_role` aux clients Flutter ou au navigateur Admin.

### 2. Fonctions `SECURITY DEFINER` et Contrôle de Rôle
- Toute fonction modifiant le statut d'un compte, le solde d'un portefeuille ou une décision administrative doit être définie avec `SECURITY DEFINER` et fixer explicitement son `search_path` :
  ```sql
  CREATE OR REPLACE FUNCTION public.ma_fonction()
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = public, pg_temp
  AS $$ ... $$;
  ```
- Vérifier systématiquement les autorisations internes via `app_private.has_role(auth.uid(), '...')` ou `app_private.has_admin_capability('...')`.

### 3. Assurance AAL2 (Multi-Factor Authentication) pour les Opérations Sensibles
- La console Admin eREA exige le niveau d'assurance `aal2` (TOTP / authentification multifacteur) pour consulter les pièces d'identité privées ou approuver des retraits.
- Les Edge Functions d'administration doivent vérifier `admin_has_aal2()` avant d'émettre des URLs signées ou de modifier des états critiques.

### 4. Indexation Spatiale PostGIS pour Kinshasa
- Utiliser le système de coordonnées WGS 84 (`SRID 4326`) converti en type `geography` pour les calculs de distance en mètres :
  ```sql
  ST_DWithin(
    location,
    ST_SetSRID(ST_MakePoint(search_lng, search_lat), 4326)::geography,
    radius_in_meters
  )
  ```
- Créer systématiquement un index spatial GiST sur les colonnes géographiques :
  ```sql
  CREATE INDEX IF NOT EXISTS idx_providers_location ON public.providers USING GIST (location);
  ```

### 5. Edge Functions Deno & Résilience Webhook
- **Idempotence stricte** : Tout événement reçu via webhook (ex. Flexpaie) doit enregistrer l'identifiant de notification pour bloquer les attaques par rejeu.
- **Vérification de taille** : Limiter la taille du corps de requête JSON (`MAX_BODY_BYTES = 16 * 1024`).
- **Gestion des en-têtes CORS** : Limiter `Access-Control-Allow-Origin` aux domaines autorisés (localhost en dev, domaine de production en prod).

---

## Anti-Modèles à Éviter

- ❌ **Récursion RLS** : Ne jamais écrire de sous-requête dans une politique RLS qui interroge la même table sans passer par une fonction helper indexée ou `SECURITY DEFINER`, sous peine de provoquer une boucle infinie PostgreSQL.
- ❌ **Suppression de données financières** : Ne JAMAIS exécuter de `DELETE` sur `wallet_transactions` ou `admin_audit_log`. Le grand livre comptable doit être strictly append-only.
- ❌ **Calculs financiers en virgule flottante (`FLOAT`)** : Utiliser impérativement `NUMERIC(10,2)` ou des entiers en centimes pour éviter les erreurs d'arrondi sur les montants USD et CDF.

---

## Commandes Utiles de Référence

```bash
# Vérification du statut Supabase local
supabase status

# Création d'une nouvelle migration
supabase migration new nom_de_la_migration

# Lancement des Edge Functions en local pour test
supabase functions serve --env-file supabase/.env.local

# Application des migrations locales
supabase db reset
```
