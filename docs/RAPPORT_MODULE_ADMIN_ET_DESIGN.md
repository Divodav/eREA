# Rapport d’exécution — Module admin & refonte design eREA

**Date :** 12 novembre 2026  
**Périmètre :** `apps/erea_admin`, `apps/erea_web`, documentation d’exploitation.  
**Référence :** `docs/PLAN_OPERATIONNALISATION_ADMIN.md`.

---

## 1. Résumé

Le module d’administration a été remis en état opérationnel côté interface : matrice de droits unique, coquille de navigation complète, files d’attente avec délais cibles, dossier KYC, litiges, rapprochement Flexpaie, paramètres avec aperçu avant/après, journal d’audit et recherche transversale. Les listes ne lisent plus `select('*')`, les exports portent sur le résultat filtré complet, les actions sensibles sont confirmées, justifiées et protégées contre le double envoi.

Les pages publiques (`apps/erea_web`) ont été entièrement redessinées : landing, CGU, politique de confidentialité, mentions légales, contact. Le nouveau système visuel s’appuie sur Montserrat + Inter, la palette onyx / ambre eREA, une grille 8 pt, des filets fins et une hiérarchie typographique éditoriale.

**Vérifications :** `npm test` (10/10) et `vite build` passent sur les deux applications. Captures : `.local/shots/final-*.png`, `.local/shots/admin-dashboard-final.png`, `.local/shots/admin-login.png`.

---

## 2. Refonte des pages web

### 2.1. Principes appliqués

- **60/30/10** : fond papier chaud `#FBFBF8`, surfaces blanches, accent ambre `#FFCC00` réservé aux actions et aux repères.
- **Typographie** : Montserrat 800/900 pour les titres (`-0.035em`), Inter pour le corps ; maximum 4 tailles par écran, chiffres en `tabular-nums`.
- **Moins de pastilles, plus de structure** : remplacement des badges arrondis systématiques par des étiquettes à filet, des numéros de section et des séparateurs.
- **Grille** : conteneur 1240 px, gouttières 20/32 px, rayons 20 px, ombres réservées aux éléments flottants.
- **Accessibilité** : lien d’évitement, focus visibles, contrastes WCAG AA, `aria-expanded` sur les accordéons, cibles tactiles ≥ 44 px, respect de `prefers-reduced-motion`.

### 2.2. Landing page

La page a été volontairement ramenée à **quatre sections** pour rester lisible et rapide.

| Section | Traitement |
|---|---|
| Navigation | Logo, trois liens (Prestations, Fonctionnement, Devenir artisan) et un CTA « Découvrir ». Menu mobile plein écran, fond solide au défilement. |
| Hero | Titre « Votre beauté, sans détour. », une phrase de positioning, deux actions, trois preuves courtes (artisans vérifiés, prix confirmé, paiement à la fin) et une seule photo de prestation. |
| Prestations | Les **trois seuls services de l’application** (coiffure homme, manucure, maquillage), avec leur tarif de départ réel et une description d’une ligne. |
| Fonctionnement | Trois étapes en liste éditoriale : choix, prix ferme, paiement en espèces à la fin. |
| Devenir artisan | Bandeau onyx : commission de 20 %, wallet Mobile Money, dossier KYC en trois pièces, ouverture des candidatures au lancement. |
| Footer | Deux colonnes, coordonnées de la société et mention « site vitrine en préparation ». Aucun faux lien de contact, d’application ou de document légal. |

Les sections couverture, téléchargement, FAQ, CTA intermédiaire et le faux téléphone ont été supprimés, ainsi que leurs données associées. Les images de prestation proviennent directement de l’application mobile.

### 2.3. Exactitude des informations

La landing ne reprend que des faits présents dans l’application et le modèle de données :

- trois services : `coiffure_homme`, `nails`, `makeup` ;
- tarifs de départ affichés par l’application : 10 000, 15 000 et 30 000 FC ;
- prix et déplacement confirmés avant la commande, majoration de nuit possible ;
- paiement du client **en espèces** à la fin ; le Mobile Money sert à recharger le wallet du professionnel ;
- commission eREA de 20 % prélevée sur le wallet du professionnel ;
- vérification KYC en trois pièces ;
- 24 communes et intervention à domicile ou en salon.

Ont été retirés car non vérifiés ou absents de l’application : note 4,9/5 et volume d’avis inventés, nombre de pros actifs par commune, ETA médiane, gains hebdomadaires du professionnel, tarifs de prestation figés, téléchargement APK/iOS, numéro WhatsApp de secours, pages légales non validées. Le site est explicitement présenté comme une vitrine en préparation, sans promesse de réservation ou de contact tant que ces canaux ne sont pas vérifiés.

### 2.4. Pages légales et contact

- Nouveau composant `LegalLayout` : en-tête onyx, métadonnées (date, version, temps de lecture), bouton d’impression, **sommaire collant avec section active**, barre de progression de lecture, contenu en 70 caractères par ligne, ancres et navigation entre documents.
- CGU : 8 articles conservés à l’identique + encart « L’essentiel en trois points ».
- Confidentialité : 6 sections + encart de floutage GPS et droits des personnes.
- Mentions légales : identité de la société en tableau clé/valeur, hébergement, propriété intellectuelle.
- Contact : en-tête éditorial, formulaire validé (consentement, longueur du message), coordonnées, WhatsApp prioritaire, référence de suivi après envoi.

Ces pages restent dans le dépôt mais **ne sont pas exposées dans la navigation** tant que les informations légales et les coordonnées publiques ne sont pas validées : les routes publiques affichent un écran de préparation, et la landing ne contient aucun lien vers elles. Les liens WhatsApp et téléphone de l’ancienne version ont été retirés de la landing pour la même raison.

---

## 3. Module d’administration

### 3.1. Architecture

```text
apps/erea_admin/src/
  capabilities.js          → matrice unique sections / actions / rôles
  catalog.js               → colonnes autorisées, filtres, détail, recherche
  queues.js                → définition des files, requêtes, délais cibles
  format.js                → monnaie, dates, SLA, masquage PII, CSV
  backend.js               → client Supabase, RPC, Edge, export paginé complet
  auth.jsx                 → connexion, AAL2, récupération, contexte
  App.jsx                  → porte d’accès + routes protégées
  components/
    AppShell.jsx           → sidebar groupée, barre supérieure, palette ⌘K
    ui.jsx                 → boutons, badges, cartes, KPI, tableaux, modales, toasts
    Charts.jsx             → activité, mix services, finance par devise
    ActionDialog.jsx       → confirmation + justification + états d’erreur
    useRemote.js           → polling borné, refresh global, realtime opt-in
  pages/
    DashboardPage.jsx      → poste de pilotage
    QueuesPage.jsx         → files prioritaires et SLA
    LivePage.jsx           → carte de couverture + journal des positions
    DataPage.jsx           → listes filtrables, pagination, export complet
    DetailPage.jsx         → KYC, clients, pros, commandes, litiges, recharges, avis, admins
    FinancePage.jsx        → rapprochement, clôture par devise, opérateurs
    SettingsPage.jsx       → paramètres, diff, historique, publication
    AuditPage.jsx          → journal immuable, filtres, détail JSON
    SearchPage.jsx         → recherche transversale par rôle
```

### 3.2. Droits (matrice unique)

| Section | super_admin | support | finance | read_only |
|---|:--:|:--:|:--:|:--:|
| Dashboard, files, live, recherche | ✓ | ✓ | ✓ | ✓ |
| Clients, pros, commandes, avis, paramètres (lecture) | ✓ | ✓ | ✓ | ✓ |
| KYC, litiges | ✓ | ✓ | — | ✓ |
| Finance, wallet, recharges, dettes | ✓ | — | ✓ | ✓ |
| Administrateurs, audit | ✓ | — | — | ✓ |
| Documents KYC | ✓ | ✓ | — | — |

Les écritures sont attribuées à **une seule capacité par rôle** : Support (KYC, suspension, litiges, avis), Finance (wallet, rapprochement), Super admin (paramètres, rôles, invitations). `read_only` n’a aucune écriture. L’interface ne fait que refléter les RLS et RPC : un appel direct reste refusé côté serveur.

### 3.3. Fonctions livrées

- **Poste de pilotage** : 4 KPI cliquables, histogramme activité (demandes/terminées), files prioritaires avec ancienneté et état SLA, mix services, finance séparée par devise, horodatage d’actualisation.
- **Files prioritaires** : 7 files (KYC, commandes sans pro, litiges, recharges, avis signalés, comptes suspendus, positions interrompues), délais cibles, filtres « à surveiller / en retard », accès direct au dossier.
- **Carte live** : carte SVG des positions approximatives, fraîcheur (< 2 min / ancienne), statut live/prestation, recherche, coordonnées arrondies et masquées pour la lecture seule.
- **Listes** : colonnes explicites (pas de `select('*')`), recherche nom/téléphone/UUID/référence, filtres statut/date/devise/opérateur/rôle/note, pagination serveur 25, export du **résultat filtré complet** (pagination interne par 500), états vide/erreur/chargement.
- **KYC** : checklist des 3 pièces, progression, validation bloquée si incomplet, refus structuré + justification, documents via URL signée 120 s avec compte à rebours, historique des décisions.
- **Litiges** : motif, statut, assignation, fil de discussion, notes internes, pièces jointes signées, clôture avec décision structurée, notifications implicites côté RPC.
- **Commandes** : montants détaillés, commission, adresse floutée, fil d’événements, liens client/pro/litige. Aucune écriture directe : l’écran explique l’absence de RPC métier dédiée.
- **Finance** : totaux par devise, file de rapprochement par statut, volumes par opérateur, clôture par devise (commissions, recharges ledger, confirmées Flexpaie, en attente, à vérifier), export CSV de clôture, avertissement sur les retraits pro non modélisés.
- **Paramètres** : 4 groupes, bornes et unités, validation, aperçu avant/après, publication avec justification, historique issu du journal d’audit, restauration des valeurs publiées.
- **Admin** : liste des opérateurs, invitation nominative avec rôle et justification, modification de rôle/accès, rappel du périmètre par rôle.
- **Audit** : filtres action/période, acteurs résolus en noms, détail JSON, export complet, mention d’immuabilité.
- **Recherche** : comptes, commandes (UUID), recharges (référence), litiges (motif), audit (action/justification), limitée aux sections autorisées ; palette de commandes ⌘K pour la navigation et l’actualisation.

### 3.4. Sécurité et fiabilité

- Aucune clé `service_role` : le build Vite refuse toujours un secret ou un projet hors PROD (`validateProductionEnvironment`).
- AAL2 affiché dans la barre supérieure ; l’accès aux données reste conditionné par `admin_access()`.
- Masquage des noms, téléphones et coordonnées pour `read_only`, à l’écran **et** dans les exports.
- Documents KYC et pièces de litige : URL signée 120 s, expiration visuelle, jamais conservée hors de l’état React.
- Ajustement de wallet : montant signé, devise, référence de dossier, justification, clé d’idempotence, confirmation.
- Exports CSV neutralisés contre les formules (`= + - @` en début de cellule).
- Journal d’audit non modifiable (trigger d’immuabilité en base).
- Abonnements Realtime limités à `pro_profiles` sur la carte live ; ailleurs, polling borné 30–60 s + rafraîchissement au retour d’onglet.
- Erreurs réessayables, états vides utiles, boutons désactivés pendant l’envoi, focus piégé dans les modales.

---

## 4. Écarts restants (dépendances backend / métier)

Ces points sont volontairement **non simulés** dans l’interface pour ne pas donner une fausse impression d’action réalisée.

1. **Actions administratives sur une commande** : aucune RPC atomique (`admin_order_action`) n’existe dans le schéma. L’écran de commande reste en consultation et l’explique. À couvrir par une migration + tests d’états.
2. **Approbation à deux personnes** pour les paramètres à fort impact financier : à définir avec le métier, puis implémenter côté RPC.
3. **Rapport de clôture source Flexpaie** : les totaux affichés viennent du ledger eREA ; l’écart nécessite l’import d’un relevé opérateur.
4. **Traçabilité des exports** : l’export est complet et filtré, mais son journal d’audit nécessiterait une RPC serveur dédiée.
5. **Recherche par email** : `profiles` ne contient pas l’email (réservé à `auth.users`) ; la recherche couvre nom, téléphone, UUID et référence.
6. **Commune dans la carte live** : `pro_profiles` ne stocke pas la commune ; le filtre se limite au statut et à la fraîcheur.
7. **Retraits/paiements des gains pro** : modèle non défini ; l’interface ne présente aucun solde comme « payable ».
8. **Alertes et procédures d’incident** (Phase 7) : à outiller côté Supabase/Vercel et à rédiger avec les responsables.
9. **Durées de conservation et politique `read_only`** : décisions métier à signer (plan §8).
10. **Invitation administrateur** : l’Edge Function `admin-invite` enchaîne invitation, mise à jour du profil, création de l’adhésion et audit en appels séparés. Une erreur intermédiaire peut laisser un compte sans adhésion. La rendre transactionnelle/idempotente demande une RPC de recherche d’utilisateur par email (absente de `profiles`), à ajouter puis tester en recette. L’interface affiche un message de récupération et renvoie vers la fiche de l’opérateur.
11. **Mise en PROD de la correction paramètres** : la migration `20261112210000_fix_admin_settings_update.sql` est vérifiée en DEV ; elle doit être incluse dans la sauvegarde et la fenêtre de déploiement PROD (phase 8).

---

## 5. Vérifications

### 5.1. Builds et tests unitaires

```text
apps/erea_admin : npm test  → 10 tests, 10 succès
apps/erea_admin : vite build → OK (162,5 kB app + vendor/supabase/icons)
apps/erea_web   : vite build → OK (36,8 kB CSS + 276,9 kB JS)
```

Tests ajoutés (`test/capabilities.test.js`) : matrice de lecture et d’écriture par rôle, navigation filtrée, masquage PII, calcul SLA, formats de durée, intégrité du catalogue (colonnes explicites, filtres, cibles de détail). Le contrat SQL de reconstruction inclut désormais une publication de paramètres, qui échoue si la clause `WHERE` venait à disparaître. Le test existant sur les credentials et le CSV reste vert.

### 5.2. Recette authentifiée sur le projet DEV

La console a été exécutée sur le projet Supabase **DEV** (`eREA - Dev`), avec quatre comptes nominatifs créés pour la recette, MFA TOTP réel et données de test (clients, pros, KYC complet/incomplet, commandes, litiges, recharges, avis, wallets). Aucun accès PROD n’a été utilisé pour les actions.

**Parcours d’interface vérifiés** : connexion, enrôlement TOTP, élévation AAL2, tableau de bord, 7 files, carte live, clients, pros, KYC, commandes, litiges, finance, transactions, recharges, dettes, avis, paramètres, administrateurs, audit, recherche et 6 fiches de détail.

**Actions métier exécutées avec succès (12/12)** :

| # | Action | Résultat vérifié en base |
|---|---|---|
| 1 | Validation KYC d’un dossier complet | `approved` |
| 2 | Refus motivé d’un dossier incomplet | `rejected` |
| 3 | Note interne sur un litige | message interne ajouté |
| 4 | Assignation puis clôture d’un litige | `resolved` + résolution |
| 5 | Suspension puis réactivation d’un client | `is_suspended` vrai puis faux |
| 6 | Ajustement wallet signé + référence + idempotence | 47 → 52 USD |
| 7 | Publication puis restauration d’un paramètre | 0,20 → 0,18 → 0,20 |
| 8 | Modération d’un avis signalé | `hidden` |
| 9 | Consultation d’une pièce KYC | URL signée + audit `view_kyc_document` |
| 10 | Ouverture du formulaire d’invitation | aucune écriture envoyée |
| 11 | Support : navigation filtrée, `/finance` refusé, `/kyc` autorisé | conforme |
| 12 | Lecture seule : noms masqués, aucune action visible | conforme |

**Anomalies trouvées et corrigées pendant la recette** :

1. **Publication des paramètres impossible** : `admin_action('settings', …)` renvoyait `UPDATE requires a WHERE clause` (pg_safeupdate, code 21000). La mise à jour de `app_settings` n’avait pas de clause `WHERE`. Corrigé dans le schéma canonique et par la migration `20261112210000_fix_admin_settings_update.sql`, appliquée et vérifiée en DEV.
2. **Listes vides avec `k.order is not a function`** : le constructeur de requête était retourné par une fonction `async`, donc exécuté par l’await et remplacé par son résultat. La préparation de requête renvoie désormais `{ query }` et les écrans Clients, Pros, KYC, Commandes, Litiges, Finance, Administrateurs et Audit fonctionnent.
3. **Écran « Accès refusé » transitoire** au rechargement ou après le MFA : l’état « adhésion en cours de vérification » était confondu avec « aucune adhésion ». La coquille n’est plus démontée pendant un rafraîchissement de jeton.
4. **Sélecteur de documents** : URL signée affichée avec compte à rebours, expiration et journalisation confirmées.
5. **Mise en page de la carte live** : filtres sur deux colonnes, recherche pleine largeur, montants et dates non coupés.

Les captures de recette sont dans `.local/shots/recette/` (`01-dashboard.png`, `queues.png`, `live.png`, `kyc-detail.png`, `finance.png`, `settings.png`, `document-viewer.png`, `invite-dialog.png`, etc.), et les résultats détaillés dans `.local/shots/recette/action-results.json` (12/12, 0 erreur navigateur). Les scripts de recette et les secrets DEV restent dans `.local/`, exclu de Git.

**Périmètre des écritures** : toutes les actions de recette ont été exécutées sur le projet **DEV**. Aucune migration, aucune donnée et aucune action n’a été appliquée à la PROD. La CLI Supabase a été reliée de nouveau à `eREA Prod` à la fin de la recette, et le bundle de production final a été recompilé puis vérifié : l’URL DEV est absente du bundle, l’hôte PROD est présent.

La correction `20261112210000_fix_admin_settings_update.sql` a été appliquée et testée en DEV. Elle doit être incluse dans la sauvegarde et la fenêtre de déploiement PROD (phase 8) : sans elle, la publication des paramètres reste bloquée en production.

---

## 6. Mise en service (rappels)

1. Appliquer les migrations / Edge Functions en environnement de test, puis exécuter la suite SQL.
2. Vérifier le projet Supabase PROD, le domaine `admin.erea-app.com`, la réécriture SPA et les variables publiques Vercel.
3. Créer des comptes nominatifs par rôle, faire enrôler le TOTP, tester un compte AAL1 et un compte suspendu.
4. Recetter : KYC complet/incomplet, suspension/réactivation, litige + note + clôture, recharge inconnue + rapprochement, paramètre + restauration, export filtré, audit.
5. Sauvegarder la base et la configuration avant ouverture ; garder une procédure de retour arrière testée.

---

## 7. Fichiers principaux

**Ajoutés** — `capabilities.js`, `queues.js`, `components/AppShell.jsx`, `components/ui.jsx`, `components/Charts.jsx`, `pages/QueuesPage.jsx`, `pages/AuditPage.jsx`, `pages/SearchPage.jsx`, `test/capabilities.test.js`, `apps/erea_web/src/components/{ui,LegalLayout}.jsx`, `apps/erea_web/public/services/*.jpg`, `supabase/migrations/20261112210000_fix_admin_settings_update.sql`.

**Réécrits** — `auth.jsx`, `App.jsx`, `index.css`, `format.js`, `backend.js`, `catalog.js`, toutes les pages admin, `Navbar`, `HeroSection`, `ServicesSection`, `HowItWorksSection`, `ProBannerSection`, `Footer`, `data/servicesData.js`, `CguPage`, `PrivacyPage`, `LegalPage`, `ContactPage`, `App.jsx` et `index.html` web.

**Retirés de la landing** — `KinshasaCoverageSection.jsx`, `DownloadSection.jsx`, `FaqSection.jsx`, `ClosingCtaSection.jsx`, `data/communesData.js`, `data/faqData.js`.
