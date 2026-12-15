---
name: skill-erea-qa-recette
description: Auditeur d'Assurance Qualité, exécution des tests multi-stack (Flutter, Node.js, Vite, SQL) et protocoles de recette réelle pour l'écosystème eREA. Utilise cette compétence pour vérifier la non-régression, tester les flux de bout en bout (Client, Pro, Admin), auditer la conformité RLS et valider les livrables selon les cahiers de recette.
---

# Compétence Assurance Qualité, Tests Multi-Stack & Recette eREA

Cette compétence régit l'ensemble de la démarche d'assurance qualité (QA), la validation fonctionnelle croisée, l'automatisation des tests et l'exécution rigoureuse des plans de recette sur tout le monorepo eREA.

---

## Quand utiliser cette compétence

- Exécution systématique des tests de non-régression après toute modification de code.
- Validation des scénarios de recette utilisateur issus de `docs/RECETTE_REELLE_REA_DEV.md`, `docs/recette_mvp_kinshasa.md` et `docs/recette_mvp_pro_kinshasa.md`.
- Vérification de l'intégrité de compilation des 3 applications (`erea_client`, `erea_pro`, `erea_admin`).
- Audit de sécurité pré-déploiement : détection de clés secrètes exposées, contrôle RLS, politique AAL2 MFA.
- Détection et correction des erreurs d'encodage de caractères (mojibake UTF-8) sur l'ensemble du projet.
- Rédaction de nouveaux tests unitaires, d'intégration ou de résilience.

---

## Matrice des Suites de Tests par Application

| Composant | Répertoire | Commande de Test | Périmètre Validé |
| :--- | :--- | :--- | :--- |
| **eREA Client** | `apps/erea_client` | `flutter test` | Logique BLoC, masquage de coordonnées (privacy), règles de calcul tarifaire, flux de réservation |
| **eREA Pro** | `apps/erea_pro` | `flutter test` | Logique d'activation Live, solde minimal du wallet, upload KYC, acceptation de dispatch |
| **Packages Dart** | `packages/erea_*` | `flutter test` | Constantes Kinshasa, entités pures, formatage des montants CDF |
| **eREA Admin** | `apps/erea_admin` | `npm test` | Politiques d'accès AAL2/RBAC, formatters, résilience de rendu KYC, modales de décision |
| **Build Web Admin** | `apps/erea_admin` | `npx vite build --mode development` | Vérification de la compilation JSX/Tailwind, bundling sans erreur de syntaxe |
| **Backend Supabase** | `supabase/` | `supabase test db` (ou vérifications SQL) | Intégrité des clés étrangères, absence de récursion RLS, conformité RPC |

---

## Protocole de Recette Opérationnelle de Bout en Bout

Avant de valider une livraison ou une tâche majeure, dérouler ce cycle de recette :

```text
[1. Vérification Statique]
  ├── flutter analyze (apps/erea_client & apps/erea_pro)
  └── npm run lint / audit (apps/erea_admin)
         ↓
[2. Exécution des Tests Automatisés]
  ├── flutter test (sur les deux applications mobiles)
  └── npm test (sur la console admin)
         ↓
[3. Test du Build Web]
  └── npx vite build --mode development (erea_admin)
         ↓
[4. Validation du Scénario Métier]
  ├── 1. Pro : Soumission dossier KYC et pièces justificatives
  ├── 2. Admin : Examen sécurisé des pièces et validation avec audit log
  ├── 3. Pro : Passage en statut Live (vérification solde wallet >= S_min)
  ├── 4. Client : Recherche par commune Kinshasa, calcul prix nuit/jour
  ├── 5. Client & Pro : Acceptation de course et ouverture du chat WhatsApp
  └── 6. Pro : Fin de course, prélèvement de la commission (taux du devis) sur le wallet
```

---

## Check-list Qualité & Anti-Régression

- [ ] **Encodage UTF-8 irréprochable** : Aucun caractère corrompu (``, `Ã©`, etc.) dans les fichiers `.dart`, `.jsx`, `.md`.
- [ ] **Absence d'écran blanc (Blank Screen)** : Tous les composants React comportent des gardes `?.` sur les propriétés de données distantes.
- [ ] **Pas de clés de service dans le bundle** : La clé `service_role` de Supabase et le token secret Flexpaie ne se trouvent dans aucun fichier client.
- [ ] **Format international des numéros** : Tout numéro téléphonique en RDC commence par `+243` (ou `243` pour l'API Flexpaie).
- [ ] **Documentation et changelog** : Toute modification significative est documentée dans le fichier d'audit ou de recette correspondant (`docs/`).

---

## Commandes Rapides pour Contrôle de Santé Monorepo

```powershell
# 1. Tester la console Admin
cd apps/erea_admin
npm test
npx vite build --mode development
cd ../..

# 2. Analyser et tester les applications mobiles
cd apps/erea_client
flutter test
cd ../erea_pro
flutter test
cd ../..
```
