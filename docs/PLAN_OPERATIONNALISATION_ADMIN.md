# Plan d’implémentation — eREA Admin opérationnel en production

**Date :** 12 novembre 2026  
**Périmètre :** console `apps/erea_admin`, backend Supabase PROD, procédures d’exploitation eREA.  
**But :** permettre à une équipe réelle de traiter les utilisateurs, les commandes, les dossiers KYC, les litiges et les opérations financières avec des droits contrôlés, des traces vérifiables et un parcours de secours.

## 1. Résultat attendu

À la fin du plan, l’équipe eREA peut se connecter à `https://admin.erea-app.com`, voir des données PROD à jour, traiter les dossiers sans modifier directement la base, retrouver qui a fait chaque action, et diagnostiquer les incidents sans dépendre d’un développeur pour les opérations courantes.

L’admin est considéré opérationnel lorsque :

- chaque rôle ne voit que les données nécessaires à son travail et ne peut exécuter que ses actions autorisées ;
- les opérations sensibles sont validées côté serveur, atomiques quand nécessaire, idempotentes et auditées ;
- les vues de travail ont recherche, filtres, pagination, états de chargement/erreur et confirmations adaptés ;
- les équipes peuvent terminer les parcours KYC, commande/litige et recharge Flexpaie de bout en bout ;
- la console PROD est déployée, testée avec des comptes distincts par rôle et dispose d’une procédure de retour arrière ;
- les procédures de support, finance, sécurité et incident sont documentées et attribuées à des responsables.

## 2. État observé dans le dépôt

La console n’est pas une page vide : elle contient déjà une connexion Supabase, une étape MFA TOTP/AAL2, quatre rôles (`super_admin`, `support`, `finance`, `read_only`), des pages de dashboard, clients, pros, KYC, commandes, litiges, finance, avis, paramètres, administrateurs et audit. Les écritures métier passent principalement par `admin_action` ou des Edge Functions. Les documents confidentiels sont servis par URL signée de 120 secondes. Le build Vite bloque certaines configurations PROD incorrectes et interdit une clé Supabase secrète dans le bundle.

Les principaux écarts visibles dans le code sont les suivants :

- Les listes reposent souvent sur `select('*')`. Les RLS limitent l’accès aux administrateurs AAL2, mais la lecture est assez large pour certains rôles ; les données personnelles et positions exigent une matrice de moindre privilège plus précise.
- Le dashboard est un résumé (commandes terminées, pros Live, KYC en attente, litiges, quelques totaux financiers), pas encore un poste de pilotage avec files prioritaires, délais de traitement et alertes.
- La page « Carte live » affiche une liste et des liens vers Maps ; elle n’est pas une carte opérationnelle avec filtres, actualité de la position, précision et règles de confidentialité.
- Les listes sont paginées par 25, mais l’export CSV exporte uniquement les lignes chargées sur la page actuelle. La recherche globale ne couvre pas uniformément les identifiants, téléphones, emails et références.
- Les pages existent pour de nombreuses opérations, mais la console ne propose pas encore de parcours complet pour toutes les étapes de traitement : par exemple, une commande est consultable, mais son traitement administratif contrôlé n’est pas défini dans l’interface.
- Les opérations KYC, suspension, résolution de litige, modération et ajustement de wallet existent côté interface/RPC. Le journal est immuable, mais plusieurs actions doivent enregistrer un état avant/après complet et une justification cohérente.
- `admin-invite` effectue invitation, mise à jour de profil, attribution de rôle et audit en appels séparés. Une erreur au milieu peut laisser un compte dans un état partiel ; il faut rendre ce parcours récupérable et idempotent.
- Le modèle financier contient wallets, transactions immuables, recharges Flexpaie et événements de paiement. Je n’ai pas trouvé de modèle de paiement/retrait des gains du pro : un solde wallet ne doit donc pas être présenté comme un paiement dû ou un retrait disponible.
- Les changements de paramètres sont possibles, mais il n’y a pas de workflow de revue, d’aperçu d’impact, de publication planifiée ni de procédure de restauration des valeurs précédentes.
- Le dépôt contient un test d’accès/formatage principal, mais la qualité de PROD nécessite des tests par rôle, par action et par scénario métier, ainsi qu’une recette opérateur.

Ces constats viennent de la lecture du dépôt ; ils ne prouvent pas à eux seuls l’état effectif du projet Supabase PROD ni les valeurs configurées dans Vercel. La première phase vérifie ces deux environnements avant toute action réelle.

## 3. Rôles opératoires à appliquer

| Rôle | Travail permis | Limites à imposer |
|---|---|---|
| `super_admin` | gérer les opérateurs, configurer la plateforme et accéder aux fonctions de supervision | MFA obligatoire ; confirmation et justification pour chaque action sensible ; compte de secours séparé et contrôlé |
| `support` | comptes clients/pros, KYC, commandes, litiges, avis et notes de support | aucune écriture de wallet, de paramètres financiers ou de rôles admin ; accès aux documents seulement pour un dossier autorisé |
| `finance` | wallets, transactions, recharges, vérification Flexpaie et rapprochement | aucun accès aux pièces KYC ou actions de modération ; pas de crédit manuel sans référence et justification |
| `read_only` | consultation des indicateurs et dossiers explicitement nécessaires à l’audit | aucune écriture ; masquer les données personnelles non nécessaires et décider précisément si ce rôle doit accéder aux finances et à l’audit complet |

Le navigateur masque des boutons pour l’expérience utilisateur, mais la sécurité réelle doit rester garantie par les politiques RLS, les RPC et les Edge Functions. Tout refus doit être testé avec des appels directs au backend.

## 4. Phases d’implémentation

### Phase 0 — Vérifier PROD et figer les règles métier

**Priorité : P0 · Effort : 1–2 jours**

**Actions :**

1. Confirmer que le projet Supabase visé est bien PROD et relever l’état des migrations appliquées, fonctions, politiques RLS, buckets et secrets requis, sans afficher les secrets dans un rapport.
2. Vérifier le projet Vercel Admin : Root Directory `apps/erea_admin`, commande `npm run build`, sortie `dist`, réécriture SPA, domaine `admin.erea-app.com` et variables PROD publiques.
3. Confirmer que `ADMIN_URL`, les URL de retour Auth et les origines autorisées Supabase couvrent le domaine Admin exact et les parcours invitation/récupération.
4. Faire une sauvegarde vérifiée de la base PROD et des configurations avant les migrations suivantes. Définir qui peut restaurer et dans quel délai.
5. Valider avec l’équipe les rôles du tableau ci-dessus, la politique de suspension, les délais KYC/litiges, le traitement des remboursements et la question des retraits pro.

**Validation :** une fiche de configuration PROD sans valeurs secrètes, une liste des migrations déployées, les comptes opérateurs nominatifs et les règles d’exploitation signées par le responsable métier.

### Phase 1 — Fermer et fiabiliser l’accès administrateur

**Priorité : P0 · Effort : 2–4 jours**

**Zones :** `apps/erea_admin/src/auth.jsx`, `App.jsx`, `backend.js`, `format.js`, `vite.config.js` ; `supabase/schema/10_identity.sql`, `40_security.sql` ; fonctions `admin-invite`.

**Actions :**

1. Établir une matrice action/role/ressource unique et l’aligner entre l’interface, `admin_access()`, RLS, RPC et Edge Functions.
2. Imposer AAL2 côté serveur pour toutes les lectures de données sensibles et toutes les écritures. Tester qu’une session AAL1, un compte suspendu et une adhésion désactivée sont refusés.
3. Réduire les sélections `*` en listes aux colonnes nécessaires ; appliquer le masquage des téléphones, emails, coordonnées et identifiants sensibles selon le rôle.
4. Ajouter une révocation de session/accès opérateur efficace après désactivation, rotation MFA et changement de rôle ; définir une procédure de perte du facteur TOTP.
5. Rendre l’invitation admin transactionnelle ou compensable : empêcher les doublons, vérifier le rôle avant et après l’invitation, garantir la création de l’adhésion et du journal, puis afficher un état récupérable si l’email échoue.
6. Protéger les routes et mutations avec des erreurs de session explicites, une limite de tentatives de connexion et des alertes pour les échecs répétés.

**Validation :** matrice de tests négatifs exécutés avec un compte pour chacun des quatre rôles et une session sans MFA ; aucun accès sensible ne dépend uniquement d’un bouton masqué dans React.

### Phase 2 — Faire du dashboard un poste de pilotage

**Priorité : P1 · Effort : 3–5 jours**

**Zones :** `DashboardPage.jsx`, `LivePage.jsx`, `components/useRemote.js`, RPC `admin_dashboard` et fonctions de lecture dédiées.

**Actions :**

1. Ajouter des files actionnables : KYC en attente, commandes sans pro, commandes bloquées, litiges ouverts, recharges `pending`/`unknown`, et comptes nécessitant une vérification.
2. Pour chaque file, afficher ancienneté, priorité, responsable, dernier événement et action suivante ; définir un seuil d’alerte avec le métier.
3. Remplacer la liste Live limitée aux 100 premiers résultats par une vue paginée ou une carte contrôlée : filtre de statut, fraîcheur de position, commune/zone, lien vers la commande et précision affichée.
4. Limiter les abonnements Realtime aux tables et écrans utiles ; afficher clairement l’heure de dernière actualisation et l’état de connexion. Préserver un polling de secours borné.
5. Ajouter les indicateurs séparés par devise et une définition documentée de chaque KPI afin d’éviter des totaux ambigus.

**Validation :** en utilisant des données de recette réalistes, un opérateur identifie en moins d’une minute les éléments en retard et peut ouvrir le dossier concerné ; les totaux correspondent aux requêtes SQL de référence.

### Phase 3 — Terminer les parcours Support, KYC et litiges

**Priorité : P0 · Effort : 4–7 jours**

**Zones :** `DataPage.jsx`, `DetailPage.jsx`, `ActionDialog.jsx`, `catalog.js`, RPC `admin_action`, RPC `add_dispute_message`, `admin-document-url`.

**Actions :**

1. Concevoir une fiche KYC avec checklist, trois documents attendus, état de chaque document, qualité/illisibilité, historique des décisions, motif structuré et notification au pro. Bloquer la validation tant que le dossier est incomplet.
2. Afficher les documents via la fonction signée de courte durée ; masquer l’URL après expiration, ne pas la conserver dans les logs navigateur et journaliser chaque consultation avec opérateur, cible, motif et horodatage.
3. Ajouter une file de litiges assignée avec filtres, historique complet, délai de réponse, pièces jointes, notes internes et décision finale structurée. Auditer également les notes internes.
4. Définir les actions admin autorisées sur une commande : consulter le fil d’événements, expliquer une annulation, débloquer uniquement les états prévus et envoyer les notifications correspondantes. Toute action doit appeler une RPC métier atomique, jamais modifier `orders` directement depuis l’interface.
5. Compléter les profils clients/pros avec recherche sûre, statut, historique, sanctions et réactivation ; imposer motif, confirmation et éventuellement durée pour les suspensions.
6. Ajouter pour chaque mutation un état de résultat non ambigu, une protection contre le double clic, une clé d’idempotence lorsqu’une répétition peut produire un effet, et la mise à jour immédiate de la vue.

**Validation :** jouer un dossier KYC complet et incomplet, une suspension/réactivation, un litige avec note et résolution, puis un incident de commande ; contrôler que les notifications et événements attendus sont produits et que le journal d’audit est complet.

### Phase 4 — Rendre la finance exploitable et sûre

**Priorité : P0 · Effort : 4–6 jours**

**Zones :** `FinancePage.jsx`, sections `transactions`, `recharges`, `debts` de `catalog.js`, `DetailPage.jsx`, `reconcile-recharge`, RPC wallet et rapprochement Flexpaie.

**Actions :**

1. Construire une file de rapprochement par statut (`pending`, `unknown`, `success`, `failed`) et par opérateur/devise/date ; montrer références eREA et Flexpaie, événements reçus, montant attendu, montant confirmé et décision prise.
2. Distinguer clairement solde du wallet, commissions, pénalités, recharges et fonds réellement payables. Ne pas créer une action « retrait/paiement pro » avant d’avoir défini son modèle de données, ses frais, sa preuve de paiement et son approbation.
3. Ajouter un rapprochement idempotent ; un paiement `unknown` doit être vérifié avec Flexpaie avant toute nouvelle tentative ou crédit manuel.
4. Pour tout ajustement manuel, demander montant signé, devise, référence de dossier, raison et confirmation renforcée ; enregistrer avant/après et la clé idempotente dans une transaction DB unique.
5. Ajouter un rapport de clôture journalier par devise et opérateur, avec totaux source, totaux ledger, écarts, éléments non résolus et export complet filtré.
6. Réserver l’accès aux relevés complets au rôle Finance et Super Admin, avec accès lecture seule explicitement décidé et testé.

**Validation :** rapprocher un scénario Flexpaie réussi, échoué, `unknown`, webhook dupliqué et correction manuelle ; les crédits du wallet apparaissent une seule fois et correspondent aux événements fournisseur.

### Phase 5 — Fiabiliser paramètres et catalogue opérationnels

**Priorité : P1 · Effort : 2–4 jours**

**Zones :** `SettingsPage.jsx`, RPC `admin_action`, `app_settings`, tables `pro_services` et `salons`.

**Actions :**

1. Ajouter des contrôles métier lisibles côté interface (bornes, unités, devise, formats horaires) en complément des contraintes SQL.
2. Présenter les valeurs actuelles et proposées avant confirmation, indiquer l’effet sur les nouvelles commandes et conserver un historique avant/après.
3. Prévoir une publication de paramètres avec seconde confirmation, auteur, date d’effet et bouton de restauration à la dernière valeur validée.
4. Gérer le catalogue de services, tarifs de référence, communes couvertes et messages de maintenance avec un workflow explicite ; séparer les réglages pouvant impacter des devis actifs.
5. Exiger une justification et appliquer une approbation à deux personnes pour les changements à impact financier élevé, selon les seuils décidés par l’équipe.

**Validation :** changement de tarif en recette, vérification que les devis/commandes déjà créés gardent leur instantané, restauration de la valeur, et présence des deux opérations dans l’audit.

### Phase 6 — Recherche, rapports et ergonomie de traitement

**Priorité : P1 · Effort : 3–5 jours**

**Zones :** `DataPage.jsx`, `catalog.js`, `DataTable.jsx`, `backend.js`, RPC de recherche/reporting.

**Actions :**

1. Uniformiser recherche par UUID, référence, téléphone normalisé, nom et email selon les droits ; ne pas révéler si un compte existe à un rôle qui n’a pas le droit de le consulter.
2. Ajouter filtres persistants (statut, période, rôle, commune, opérateur, assignation), tri serveur et pagination stable pour les volumes PROD.
3. Faire exporter l’ensemble du résultat filtré via une action serveur paginée, avec colonnes autorisées, horodatage, identité opérateur et journal d’audit ; ne pas se limiter aux 25 lignes actuellement affichées.
4. Ajouter des états vides utiles, erreurs réessayables, erreurs de permission explicites, confirmation avant navigation si un formulaire contient des changements et support clavier.
5. Ajouter des limites de débit et une durée de conservation pour les exports contenant des données personnelles.

**Validation :** comparer le nombre exporté au nombre total filtré ; vérifier les droits de colonnes et que les formules CSV ne s’exécutent pas dans Excel/LibreOffice.

### Phase 7 — Audit, alertes et procédures d’incident

**Priorité : P0 · Effort : 3–5 jours**

**Zones :** table `admin_audit_log`, fonction `app_private.audit`, RPC/Edge Functions sensibles, observabilité Supabase et Vercel.

**Actions :**

1. Normaliser les événements : acteur, action, cible, rôle, raison, états avant/après, identifiant de requête, source et horodatage serveur. Ne jamais consigner mots de passe, jetons, clés ou URL signées.
2. Garantir que chaque action métier réussie et chaque refus sensible est traçable ; vérifier que les erreurs d’audit font échouer l’action lorsque la traçabilité est obligatoire.
3. Ajouter des alertes pour échecs d’invitation, hausse des refus MFA, erreurs de fonctions, retards de recharges, croissance des litiges et absence de heartbeat.
4. Rédiger des procédures courtes : compte compromis, suspension urgente, document exposé, paiement indéterminé, panne Supabase/Flexpaie, retour arrière d’une migration.
5. Limiter l’accès et la durée de conservation des coordonnées GPS et documents KYC ; documenter le motif métier et le responsable de chaque accès.

**Validation :** simulation d’un incident ; l’équipe retrouve l’opérateur, le dossier, les actions prises et l’état final depuis les journaux sans accéder aux secrets.

### Phase 8 — Déploiement progressif et recette de production

**Priorité : P0 · Effort : 3–5 jours, hors attente des validations externes**

**Actions :**

1. Déployer d’abord migrations et Edge Functions en environnement de test ; exécuter la suite SQL/RPC et les parcours opérateur avant PROD.
2. Vérifier que Vercel pointe sur le Supabase PROD attendu, que seules des clés publiques sont intégrées au navigateur et que le domaine Admin n’est indexé ni accessible sans authentification.
3. Déployer en PROD pendant une fenêtre définie, sauvegarder les données, vérifier les migrations et garder une procédure de restauration testée.
4. Créer des comptes nominatifs pour chaque rôle ; interdire les comptes partagés ; vérifier l’enrôlement MFA et le retrait d’accès d’un opérateur.
5. Recetter les parcours de bout en bout avec données réelles contrôlées : invitation, KYC, commande, litige, avis, recharge, journal d’audit, paramètre et export.
6. Ouvrir l’accès à un petit groupe interne, surveiller erreurs et délais, corriger les blocages, puis élargir à l’équipe.

**Validation :** checklist de mise en service signée, aucune anomalie P0/P1 ouverte, restauration vérifiée, opérateurs formés et responsable de garde identifié.

## 5. Ordre recommandé et dépendances

```text
Phase 0 — PROD et règles métier
        ↓
Phase 1 — Accès, MFA et droits
        ↓
Phase 3 — Support/KYC/litiges ── Phase 4 — Finance
        ↓                              ↓
Phase 2 — Pilotage et files      Phase 5 — Paramètres
        └──────────────┬───────────────┘
                       ↓
         Phase 6 — Recherche et rapports
                       ↓
         Phase 7 — Audit et incidents
                       ↓
         Phase 8 — Recette et déploiement
```

Les phases 2 à 5 peuvent se développer en parallèle après la validation des droits de la phase 1, mais leur livraison PROD dépend des contrôles d’audit et de recette des phases 7 et 8.

## 6. Définition de terminé pour chaque action sensible

Une action sensible n’est terminée que si les points suivants sont vérifiés :

- l’interface demande les champs nécessaires, une raison lisible et une confirmation ;
- le backend revalide le rôle, AAL2, l’état courant et les invariants métier ;
- les répétitions réseau ne créent pas d’effet en double ;
- la mutation et son événement métier/audit sont cohérents même en cas d’échec ;
- une notification est émise si le parcours utilisateur l’exige ;
- l’écran montre le résultat et permet de retrouver l’action dans l’historique ;
- des tests prouvent le cas autorisé, les rôles interdits, l’état concurrent et le rejeu.

## 7. Critères de mise en service

- Aucun opérateur PROD n’utilise un compte partagé ; 100 % des comptes admin ont MFA vérifié.
- Chaque écran et mutation a des cas de test pour rôles autorisés et refusés.
- Aucune clé `service_role`, clé Flexpaie ou secret privé n’est présente dans le bundle web, les exports ou les logs.
- Les documents KYC et pièces de litige restent privés ; chaque accès génère une URL courte et un audit.
- Aucun crédit wallet n’est produit plus d’une fois pour une recharge ; les dossiers `unknown` sont visibles et assignables.
- Les exports sont complets, filtrés, limités aux colonnes autorisées et traçables.
- Les files prioritaires ont un responsable et un délai cible convenu.
- La restauration de base et le rollback de la dernière version ont été répétés en environnement de test.
- Les responsables métier ont signé les règles de suspension, KYC, litiges, finance, rétention et gestion des incidents.

## 8. Estimation et décisions à prendre

**Estimation indicative : 23 à 38 jours de travail d’un développeur full-stack**, incluant implémentation, migration, vérification et recette ; hors délais d’approbation métier, accès aux consoles et correction d’incidents découverts sur PROD. Les phases P0 peuvent former une première version utilisable ; les phases P1 complètent le pilotage et le confort de traitement.

Décisions métier à obtenir avant d’implémenter les fonctions correspondantes :

1. Quels délais cibles pour traiter un KYC et répondre à un litige ?
2. Le rôle `read_only` peut-il voir des noms/téléphones, les finances et les audits, ou seulement des données agrégées ?
3. Quels événements permettent à un administrateur d’annuler, réassigner ou débloquer une commande ?
4. Le produit doit-il payer les pros depuis le wallet ? Si oui, quel moyen, quelles preuves, quelles approbations et quels frais ?
5. À partir de quel montant un changement financier exige-t-il une seconde approbation ?
6. Quelle durée de conservation appliquer aux documents KYC, coordonnées GPS, exports et traces d’audit ?

## 9. Première action

Commencer par la **Phase 0** : vérifier l’environnement Supabase PROD et le projet Vercel Admin, sauvegarder l’état actuel, puis valider les six décisions métier ci-dessus. Ensuite, corriger les droits et la journalisation avant d’ajouter des actions supplémentaires à l’interface.

## 10. Suivi d’exécution — 12 novembre 2026

La couche interface des phases 1 à 7 est en place dans `apps/erea_admin` : matrice de droits unique, files prioritaires avec délais cibles, dossier KYC avec checklist et documents signés, litiges avec notes internes et clôture, rapprochement Flexpaie, paramètres avec aperçu avant/après, audit filtrable, recherche transversale, exports filtrés complets. La landing page et les pages légales de `apps/erea_web` ont été redessinées.

Une **recette authentifiée sur le projet DEV** a été exécutée avec quatre comptes nominatifs et MFA TOTP : 12 actions métier sur 12 réussies, sans erreur navigateur. Elle a révélé puis corrigé un blocage serveur sur la publication des paramètres (`UPDATE` sans `WHERE`, refusé par pg_safeupdate), livré dans la migration `supabase/migrations/20261112210000_fix_admin_settings_update.sql`. La migration est appliquée et vérifiée en DEV ; elle reste à appliquer en PROD lors de la fenêtre de déploiement.

Restent dépendants d’une décision ou d’un déploiement backend : les actions administratives sur commande (aucune RPC atomique), l’approbation à deux personnes sur les paramètres financiers, la traçabilité serveur des exports, le modèle de retrait des gains pro, les alertes d’incident et la recette PROD (phases 0 et 8). Le détail, les écarts et les vérifications figurent dans [`RAPPORT_MODULE_ADMIN_ET_DESIGN.md`](./RAPPORT_MODULE_ADMIN_ET_DESIGN.md).
