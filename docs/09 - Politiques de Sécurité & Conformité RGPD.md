# 09 — Politiques de Sécurité & Conformité RGPD / RDC

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Cadre Juridique** : Loi n° 20/017 du 25 novembre 2020 relative aux TIC en République Démocratique du Congo & Standards Internationaux (RGPD)  
> **Délégué à la Protection des Données** : `privacy@erea-app.com`  
> **Dernière mise à jour** : Octobre 2026

---

## 1. Cadre Légal et Principes Directeurs en RDC

La plateforme eREA applique scrupuleusement les exigences de la législation congolaise en matière de protection des données et de télécommunications :

| Principe | Application Concrète sur eREA |
| :--- | :--- |
| **Licéité & Consentement** | Recueil explicite du consentement lors de l'inscription (case à cocher non précochée sur S-04). |
| **Minimisation des Données** | Seules les données indispensables à la mise en relation et à la sécurité des soins sont collectées. |
| **Limitation des Finalités** | Aucune exploitation commerciale, aucune cession ou revente de données personnelles à des tiers. |
| **Intégrité & Confidentialité** | Chiffrement en transit (TLS 1.3 / HTTPS) et au repos (AES-256 sur les bases de données et fichiers). |
| **Exactitude & Mise à jour** | Possibilité permanente pour l'utilisateur de rectifier ses coordonnées depuis son profil. |
| **Droit à l'Oubli (Suppression)** | Procédure automatisée de purge et anonymisation définitive sous 30 jours via `delete-account`. |

---

## 2. Sécurité de l'Architecture & Cloisonnement PostgreSQL (RLS)

### 2.1. Politiques Row Level Security (RLS)
Dans Supabase, toutes les tables du schéma `public` ont la directive `ROW LEVEL SECURITY` activée. Aucun accès implicite n'est autorisé.

```sql
-- Règle type pour les profils : un utilisateur ne peut modifier que son propre compte
CREATE POLICY profiles_user_policy ON public.profiles
  FOR ALL TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- Protection absolue du schéma technique app_private
REVOKE ALL ON SCHEMA app_private FROM public, anon, authenticated;
GRANT USAGE ON SCHEMA app_private TO service_role;

-- Messagerie in-app : seuls le client et le pro de la commande peuvent lire/écrire
-- (politique effective sur public.order_messages — migration 20261029120000)
-- SELECT : auth.uid() = sender_id OR auth.uid() IN (orders.client_id, orders.pro_id)
-- INSERT : auth.uid() = sender_id AND order appartient à l'utilisateur
```

### 2.2. Cloisonnement des Secrets
- **Interdiction absolue** : La clé Secrète d'administration Supabase (`service_role`) ne figure dans **aucun build d'application mobile APK/AAB**, ni dans aucun bundle web JavaScript.
- Les clients mobiles et web n'embarquent que l'URL publique du projet et la clé publique (`anon_key`).

### 2.3. Sécurité Console Admin : AAL2 TOTP & RBAC
- **Authentification forte** : Tout accès à `https://admin.erea-app.com` exige un mot de passe robuste couplé à un code TOTP temporaire (Google Authenticator, Microsoft Authenticator) au niveau **AAL2 (Authenticator Assurance Level 2)**.
- **Rôles RBAC stricts** :
  - `super_admin` : Accès intégral, gestion des invitations et des clés API.
  - `support` : Consultation des utilisateurs, gestion des tickets litiges, sans pouvoir modifier les taux de commission.
  - `finance` : Audit du grand livre `wallet_transactions`, réconciliation des recharges Flexpaie, sans pouvoir modifier les comptes admin.
  - `read_only` : Consultation d'audit sans droit d'écriture.

---

## 3. Dispositif de Protection Géographique : « Location Fuzzing »

Pour garantir la tranquillité et la sécurité physique des personnes à leur domicile à Kinshasa :

```mermaid
flowchart LR
    Client["Client à son domicile<br/>(Coordonnées réelles GPS)"] --> Fuzzing["Module de Floutage<br/>(Location Fuzzing)"]
    Fuzzing --> PublicRadar["Signal indicatif diffusé aux Pros :<br/>- Rayon flou de 300 à 500 m<br/>- Commune uniquement (ex. Gombe)<br/>- AUCUNE adresse précise ni nom de rue"]
    
    ProAccepte["Un artisan accepte l'offre (30s)"] --> Dechiffrement["Déverrouillage sécurisé"]
    Dechiffrement --> ProNav["Affichage de l'adresse exacte & des repères<br/>sur le GPS du Pro uniquement"]
```

---

## 4. Sécurisation des Pièces d'Identité KYC des Artisans

Les documents d'identité transmis par les artisans (cartes d'électeur CENI, passeports, selfies de cohérence faciale) font l'objet d'un traitement ultra-sécurisé :

1. **Bucket Privé Crypté** : Les fichiers sont versés dans le compartiment Supabase Storage privé `pro-documents`, inaccessible publiquement.
2. **Consultation par URL Signée Éphémère (120 secondes)** :
   - Lorsqu'un agent admin examine un dossier sur l'écran A-10, l'Edge Function `admin-document-url` génère une URL signée temporaire avec une durée de vie maximale de **120 secondes**.
   - Passé ce délai, le lien expire et l'image ne peut plus être téléchargée ni mise en cache.
3. **Journalisation d'Audit** : Chaque consultation de pièce d'identité génère une écriture automatique dans `public.admin_audit_log` associant l'identifiant de l'agent, l'horodatage et la justification de l'accès.

---

## 5. Procédure de Suppression de Compte & Droit à l'Oubli

Conformément à la réglementation sur la protection de la vie privée :

### 5.1. Déclenchement par l'Utilisateur
L'utilisateur peut à tout instant demander la suppression de son compte :
- Directement depuis l'application : `Profil ➔ Paramètres ➔ Supprimer mon compte`.
- Par email au DPO : `privacy@erea-app.com`.

### 5.2. Traitement Technique Automatisé (`delete-account`)
1. L'utilisateur confirme sa demande avec ré-authentification obligatoire.
2. L'Edge Function `delete-account` marque le compte comme `deleted_at = now()`.
3. Les données à caractère personnel (nom complet, numéro de téléphone, avatar, tokens FCM, adresses favorites) sont **immédiatement anonymisées ou purgées**.
4. Les coordonnées GPS stockées dans l'historique des courses sont effacées.
5. **Exceptions légales de conservation** : En stricte conformité avec le code de commerce et les exigences fiscales de la RDC, les écritures comptables du grand livre (`wallet_transactions`) et les traces de facturation sont archivées de manière chiffrée pendant la durée légale requise (5 à 10 ans), sans aucun lien direct avec l'identité publique de la personne.
