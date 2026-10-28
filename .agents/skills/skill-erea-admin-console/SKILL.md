---
name: skill-erea-admin-console
description: Guide de développement et de maintenance de la console Web d'administration eREA Admin (React 18, Vite, Tailwind CSS, Supabase). Utilise cette compétence pour concevoir l'interface d'administration, gérer le pipeline de vérification KYC, auditer les flux financiers, appliquer le contrôle d'accès strict (RBAC et AAL2 MFA) et garantir l'absence de failles ou d'écrans blancs.
---

# Compétence Console Web eREA Admin (React & Sécurité Opérationnelle)

Cette compétence encadre le développement, la sécurité et la maintenance de l'application web de gestion **eREA Admin** (`apps/erea_admin`), construite avec **React 18**, **Vite**, **Tailwind CSS** et connectée à **Supabase**.

---

## Quand utiliser cette compétence

- Développement ou mise à jour de composants d'administration dans `apps/erea_admin/src/` (pages, layouts, modales, tables).
- Maintenance du pipeline de vérification d'identité des professionnels (**KYC** : pièces justificatives, motifs de refus, validation).
- Supervision des réservations en direct, gestion des litiges, remboursements et interventions support.
- Paramétrage de la marketplace (commissions, seuil minimal de wallet, frais kilométriques, majorations de nuit).
- Implémentation ou renforcement des règles d'authentification multifacteur (**MFA AAL2**) et de permissions d'opérateurs (**RBAC**).
- Résolution des erreurs de rendu (ex. écrans blancs, exceptions sur propriétés `undefined`, gestion des URLs signées de documents).
- Exécution et rédaction de tests unitaires avec le runner natif Node.js (`npm test`).

---

## Architecture du Projet eREA Admin

```text
apps/erea_admin/
  ├── vite.config.js         # Configuration Vite avec barrière stricte anti-clé secrète en production
  ├── tailwind.config.js     # Tokens de thème sombre eREA (zinc-900, accents ambre #FFC400)
  ├── src/
  │     ├── components/      # Composants réutilisables (Button, Card, Table, Modal, Badge, Spinner)
  │     ├── context/         # AuthContext (gestion de session, état AAL1/AAL2, profil opérateur)
  │     ├── pages/           # Pages métiers
  │     │     ├── dashboard/ # KPI en temps réel (volumes, commissions, pros actifs)
  │     │     ├── kyc/       # KycListPage & KycDetailPage (examen pièces d'identité)
  │     │     ├── bookings/  # Supervision des courses en direct
  │     │     ├── finance/   # Mouvements de wallet, réconciliation Flexpaie
  │     │     └── settings/  # Configuration des commissions et barèmes kilométriques
  │     ├── services/        # Couche d'accès Supabase (kycService, bookingService, financeService)
  │     └── utils/           # Formatters (devises USD/CDF, téléphone RDC, date, taille fichier)
  └── test/                  # Tests unitaires automatisés (node:test)
```

---

## Règles de Sécurité et de Fiabilité

### 1. Zéro Clé Secrète dans le Client Web
- Le build Vite (`vite.config.js`) vérifie impérativement qu'aucune clé `service_role` (`sb_secret_` ou JWT de rôle non-anon) n'est injectée dans le code source distribué au navigateur.
- Toutes les actions privilégiées (accès aux documents privés, changement de statut KYC) s'exécutent par le biais de politiques RLS restrictives ou d'Edge Functions sécurisées avec journalisation d'audit.

### 2. Exigence du Niveau d'Assurance AAL2 (MFA Obligatoire)
- Les opérateurs d'administration accèdent aux modules sensibles uniquement après avoir validé leur second facteur d'authentification (AAL2).
- Le composant de garde de route vérifie `canAccessAdminCapability(user, 'kyc_review')` ou la capacité requise avant tout affichage de données confidentielles.

### 3. Programmation Défensive & Résilience du Rendu
- **Toujours utiliser le chaînage optionnel (`?.`)** et des valeurs de repli sur les propriétés imbriquées issues de Supabase :
  ```javascript
  // BON :
  const fileName = doc?.original_filename || (doc?.object_path ? doc.object_path.split('/').pop() : 'Document');
  
  // MAUVAIS (provoque un écran blanc si object_path est manquant) :
  const fileName = doc.object_path.split('/').pop();
  ```
- Vérifier systématiquement la présence des identifiants avant de déclencher des modales ou des requêtes réseau.
- Fournir des bandeaux d'erreur clairs avec possibilité de rechargement (`ErrorBanner` avec `onRetry`).

### 4. Visualisation Éphémère des Justificatifs KYC
- Les pièces d'identité ne sont jamais publiques. Elles résident dans le bucket privé `kyc-documents`.
- La consultation s'effectue via une URL signée temporaire (validité 120 secondes).
- En local/dev, si l'Edge Function d'audit n'est pas déployée, un repli automatique vers `supabase.storage.from('kyc-documents').createSignedUrl(...)` assure la continuité d'examen par l'administrateur.

---

## Anti-Modèles à Bannir

- ❌ **Suppression d'historique d'audit** : Ne jamais proposer d'action destructive sur la table `admin_audit_log` ou `kyc_review_audit`.
- ❌ **Validation KYC sans motif de refus** : Un refus de dossier KYC requiert obligatoirement un motif textuel explicite pour guider le professionnel dans sa nouvelle soumission.
- ❌ **Styles Tailwind hors charte** : Éviter les couleurs vives arbitraires. Rester fidèle à la charte eREA (fond sombre `#111111`, zinc border `#27272A`, ambre `#FFC400`).

---

## Commandes Utiles de Référence

```bash
# Lancement du serveur de développement sur le port 3000
npm run dev

# Lancement des tests unitaires
npm test

# Compilation pour développement ou test
npx vite build --mode development

# Linter et vérification du code
npm run lint
```
