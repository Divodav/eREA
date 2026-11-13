# 10 — Roadmap Produit & Plan de Déploiement Unique (12 Semaines)

> **Projet** : eREA Marketplace — Beauté & Soins à la demande  
> **Objectif** : Lancement public progressif à Kinshasa en fin de semaine 12  
> **Plateforme officielle** : `https://erea-app.com`  
> **Console d'administration** : `https://admin.erea-app.com`  
> **Environnements Supabase réels** :  
> - **eREA DEV** : `uxqrnhyvynjsrggkaldl` (`https://uxqrnhyvynjsrggkaldl.supabase.co`)  
> - **eREA PROD** : `jlhxekawyooctjoigbbe` (`https://jlhxekawyooctjoigbbe.supabase.co`)  
> **Principe directeur d'exécution** : Développement et consolidation Core (Backend & Frontend) validés en premier, intégrations externes (Flexpaie, Google Cloud Maps & Routes, Firebase FCM, SMTP) branchées à la fin du projet.  
> **Dernière mise à jour** : Octobre 2026 — *Feuille de route unique et officielle de l'écosystème eREA*

---

## 1. Principes de Coordination & Structure des Pistes

Le projet avance selon **trois pistes coordonnées** qui convergent à chaque étape :

| Piste | Périmètre d'action | Modules & Composants |
| :--- | :--- | :--- |
| 🟦 **FRONTEND MOBILE & WEB** | Applications mobiles Flutter (Client & Pro), Console Web Admin React 18, accessibilité, ergonomie, builds Android/iOS | [`apps/erea_client`](file:///c:/Users/kango/Documents/Mes/REA/apps/erea_client), [`apps/erea_pro`](file:///c:/Users/kango/Documents/Mes/REA/apps/erea_pro), [`apps/erea_admin`](file:///c:/Users/kango/Documents/Mes/REA/apps/erea_admin), [`packages/erea_mobile`](file:///c:/Users/kango/Documents/Mes/REA/packages/erea_mobile), [`packages/erea_ui`](file:///c:/Users/kango/Documents/Mes/REA/packages/erea_ui) |
| 🟧 **BACKEND & INFRASTRUCTURE** | Base Supabase (PostgreSQL, PostGIS, RLS, RPCs, Storage, Triggers, Jobs `pg_cron`), 8 Edge Functions Deno, sécurité | [`supabase/`](file:///c:/Users/kango/Documents/Mes/REA/supabase), [`packages/erea_supabase`](file:///c:/Users/kango/Documents/Mes/REA/packages/erea_supabase), [`packages/erea_payments`](file:///c:/Users/kango/Documents/Mes/REA/packages/erea_payments) |
| 🟩 **BUSINESS, JURIDIQUE & OPS** | Comptes tiers marchands, textes légaux (CGU, RGPD), grilles tarifaires en CDF, canal WhatsApp support, pilotes artisans | [`docs/`](file:///c:/Users/kango/Documents/Mes/REA/docs) |

### Règles d'Or de Synchronisation

1. **Priorité Core sans dépendance externe bloquante** : Le backend PostgreSQL et les applications mobiles sont développés, compilés et éprouvés sur le projet DEV avant toute dépendance tierce payante.
2. **Contrat d'abord** : Toute table, RPC ou Edge Function consommée par le mobile ou l'admin est strictement typée et validée par les tests de non-régression.
3. **Sécurité étanche & zéro fuite** : Aucune clé secrète `service_role` ni clé tierce privée n'est embarquée dans un APK/AAB ou un bundle web frontend.
4. **Zéro Fake Data** : Travail exclusif sur les schémas réels et environnements officiels identifiés.

---

## 2. Frise Globale du Déploiement

```text
┌────────────────────────────────────────────────────────────────────────┐
│                        ENCHAÎNEMENT SÉQUENTIEL eREA                     │
├────────────────────┬────────────────────┬──────────────────────────────┤
│ 1. SOCLE & BDD     │ 2. APPS MOBILES    │ 3. CONSOLE ADMIN             │
│ PostGIS, 23 tables │ Écrans Client & Pro│ React 18, KYC, Litiges,      │
│ RLS & RPCs propres │ BLoC/Cubit, Flow   │ Finances, RBAC AAL2          │
│ ✅ Gate 1 Validée  │ ✅ Gate 2 Validée  │ ✅ Gate 3 Validée            │
├────────────────────┴────────────────────┴──────────────────────────────┤
│ 4. INTÉGRATIONS EXTERNES (Fin de projet)                               │
│ Flexpaie live, Google Maps/Routes live, Firebase FCM, SMTP transactionnel│
│ ⏳ Prochaine étape (Phase 4)                                            │
├────────────────────────────────────────────────────────────────────────┤
│ 5. RECETTE TERRAIN & LANCEMENT PUBLIC KINSHASA                         │
└────────────────────────────────────────────────────────────────────────┘
```

```mermaid
flowchart LR
    P0["Phase 0<br/>S1-S2<br/>Cadrage, Nouveaux Projets<br/>& Zéro Fake Data<br/><b>✅ Gate 0 Validée</b>"] --> P1["Phase 1<br/>S3-S4<br/>Backend Core &<br/>BDD Native<br/><b>✅ Gate 1 Validée</b>"]
    P1 --> P2["Phase 2<br/>S5-S6<br/>Frontend Mobile<br/>Client & Pro<br/><b>✅ Gate 2 Validée</b>"]
    P2 --> P3["Phase 3<br/>S7-S8<br/>Console Web Admin<br/>React 18<br/><b>✅ Gate 3 Validée</b>"]
    P3 --> P4["Phase 4<br/>S9-S10<br/>Intégrations Externes<br/>Flexpaie, Maps, FCM<br/><b>⏳ En cours</b>"]
    P4 --> P5["Phase 5<br/>S11-S12<br/>Recette Terrain &<br/>Lancement Kinshasa<br/><b>📅 À venir</b>"]
```

---

## 3. Découpage Détaillé des Phases (S1 à S12)

### Phase 0 — Cadrage, Nouveaux Projets Supabase & Nettoyage (S1–S2)
**But** : Mettre en place les environnements réels, assainir le code et figer les bases métier.

- [x] **Comptes Développeurs** : Compte Google Play Console et compte Apple Developer opérationnels.
- [x] **Nouveaux Projets Supabase** : Création et liaison des projets officiels **eREA DEV (`uxqrnhyvynjsrggkaldl`)** et **eREA PROD (`jlhxekawyooctjoigbbe`)**.
- [x] **Purge Totale des Données Fictives** : Suppression des comptes de test (`recette.*`), scripts d'injection mock et secrets de recette obsolètes.
- [x] **Nom de Domaine & Portails** : Réservation de `erea-app.com` et affectation de `https://admin.erea-app.com`.
- [x] **Tarifs Commerciaux en CDF** : Validation de la grille officielle (Coupe 10k-15k, Nails 15k-45k, Makeup 30k-120k, Km 2 000 CDF, Seuil Live 15 000 CDF, Commission 20 %, Pénalité 4 000 CDF).
- [x] **Textes Juridiques & Support** : CGU, confidentialité, location fuzzing, mentions, canal WhatsApp (+243 890 000 000) et SLA de validation KYC (24-48h).

> **✅ Gate 0 (Validée)** : Nouveaux projets créés, données fictives éradiquées, cadre juridique et économique fixé.

---

### Phase 1 — Backend Core & Base de Données Native (S3–S4)
**But** : Déployer et valider la logique métier serveur sur le nouveau projet eREA DEV sans dépendance externe bloquante.

- [x] **Schéma PostgreSQL & PostGIS** : Déploiement des 23 tables (`00_domain.sql` à `50_jobs.sql`) sur `uxqrnhyvynjsrggkaldl`.
- [x] **Buckets Supabase Storage** : Configuration des buckets `avatars`, `salons`, `kyc-documents` (privé) et `dispute-attachments` (privé).
- [x] **Sécurité RLS Étanche** : Politiques strictes de contrôle d'accès utilisateur et isolement du schéma `app_private`.
- [x] **Edge Functions Déployées** : Déploiement des 8 fonctions Deno sur eREA DEV (`quote-order`, `dispatch-worker`, `admin-document-url`, `admin-invite`, `delete-account`, `process-recharge`, `flexpaie-webhook`, `reconcile-recharge`).
- [x] **Mécanisme de Repli Estimatif** : Dans `quote-order`, repli automatique par calcul de distance géodésique / Haversine PostGIS avec facteur de sinuosité kinois ($1{,}3\times$) tant que la clé Google Routes n'est pas activée.
- [x] **Tâche de Dispatching `pg_cron`** : Vérification de la bonne exécution périodique de `dispatch_tick()` toutes les 10 secondes (job `erea-dispatch-tick` actif).

> **✅ Gate 1 (Validée)** : Base de données vierge, 23 tables et RPCs opérationnelles, repli géodésique déployé, zéro erreur serveur.

---

### Phase 2 — Frontend Mobile eREA Client & eREA Pro (S5–S6)
**But** : Finaliser l'ensemble des parcours UI/UX, formulaires et états réactifs des deux applications Flutter.

- [x] **Finalisation des Écrans Partiels eREA Client** :
  - `C-03` / `C-04` : Saisie d'adresse, géolocalisation et saisie obligatoire du repère visuel kinois.
  - `C-05` : Affichage du devis décomposé avec arrondi pratique en espèces CDF et compte à rebours 120s.
  - `C-06` : Écran plein-écran `SearchProMapPage` — 3 états (searching / notFound / found), carte + bottom sheets riches style Yango, stepper 3 étapes.
  - `C-09` / `C-10` : Fiche artisan, carte d'approche et bouton WhatsApp direct.
  - `C-12` / `C-13` : Récapitulatif de règlement en espèces et formulaire d'avis étoiles.
  - `RequestPage` : Redesign plein-écran carte + bottom sheet (choix modalité domicile/salon, badges réassurance, bouton "Voir l'estimation →").
  - `ServiceDetailPage` : Nouvelle page service (photo plein écran, rating, features, CTA "Réserver ce service").
  - `MessagesPage` + `OrderChatPage` : Messagerie temps réel client ↔ pro via `order_messages` (Supabase Realtime, bulles de chat, 4ème onglet de navigation).
  - Navigation Client : **4 onglets** — Accueil / Réservations / Messages / Profil.
- [x] **Finalisation des Écrans Partiels eREA Pro** :
  - `P-01` → `P-05` : Parcours complet de téléversement KYC (recto, verso, selfie) avec état d'attente 24-48h.
  - `P-06` : Bascule Live avec contrôle bloquant du solde minimum ($\ge 15\,000\text{ CDF}$) et redirection recharge.
  - `P-09` : Pop-up plein écran d'alerte avec compte à rebours 30 secondes et acceptation/refus.
  - `P-10` → `P-13` : Progression séquentielle de la course (*Arrivé*, *Démarrer*, *Terminer* avec déduction de commission 20 %).
  - `P-15` → `P-18` : Écran Wallet Pro avec historique de transactions et interface de recharge.
- [x] **Gestion des États Résilients & Tests** : Analyse statique 100 % vierge (`flutter analyze` : 0 issue sur les 6 modules), tests unitaires et accessibilité 100 % passants.

- [x] **Backend Phase 2 complémentaire** :
  - Table `order_messages` + RLS + Realtime (migration `20261029120000`).
  - RPC `get_active_pros` — artisans actifs pour l'accueil client (migration `20261029130000`).

> **✅ Gate 2 (Validée)** : Applications mobiles Client et Pro navigables, compilables et testables de bout en bout.

---

### Phase 3 — Console Web d'Administration React (S7–S8)
**But** : Finaliser l'outil de supervision pour les équipes opérations et conformité.

- [x] **Authentification Renforcée AAL2** : Vérification TOTP MFA opérationnelle sur le projet eREA DEV.
- [x] **File d'Attente de Validation KYC (`A-09` / `A-10`)** : Affichage des pièces d'identité avec zoom haute définition et URLs signées 120s via `admin-document-url`, validation ou rejet motivé obligatoire.
- [x] **Module de Traitement des Litiges (`A-12` / `A-13`)** : Instruction contradictoire, consultation des horodatages réels et leviers de résolution (ajustement de solde, pénalité).
- [x] **Grand Livre & Trésorerie (`A-14` → `A-17`)** : Audit comptable des recharges et des commissions prélevées.
- [x] **Contrôle d'Accès RBAC 4 Rôles** : Cloisonnement strict entre Super Admin, Support, Finance et Lecture Seule (tests unitaires validés).
- [x] **Compilation Vite Staging/Production** : Build de production réussi (`vite build` : 0 erreur, exclusion stricte des clés secrètes).

> **✅ Gate 3 (Validée)** : Console Admin 100 % opérationnelle pour superviser l'ensemble des opérations.

---

### Phase 4 — Intégrations Externes Réelles (S9–S10)
**But** : Raccorder tous les services tiers externes réels à la plateforme stabilisée.

- [ ] **Passerelle FinTech Flexpaie Live** :
  - Raccordement du token de production marchand SCOPA.
  - Test réel des push USSD Mobile Money (Vodacom M-Pesa, Orange Money, Airtel Money, Afrimoney).
  - Validation du traitement webhook asynchrone et de la réconciliation.
- [ ] **Google Cloud Platform (Maps & Routes)** :
  - Clé serveur `GOOGLE_ROUTES_API_KEY` injectée dans `quote-order` pour la matrice de trafic en temps réel.
  - Clé mobile `EREA_GOOGLE_MAPS_ANDROID_KEY` intégrée avec restriction d'empreinte SHA-1.
- [ ] **Firebase Cloud Messaging (Push Notifications)** :
  - Clé de compte de service déployée dans Supabase.
  - Réveil instantané des téléphones Android hors session pour l'alerte 30s.
- [ ] **OAuth & Emails Transactionnels** :
  - Activation Google & Apple Sign-In sur les projets clients.
  - Configuration du serveur SMTP transactionnel pour le domaine `erea-app.com` (SPF/DKIM/DMARC).

> **⏳ Gate 4** : Push réel reçu sur mobile Android en veille, paiement Flexpaie crédité en 10 secondes sur Wallet Pro, Google Routes actif.

---

### Phase 5 — Recette Terrain, Bêta Kinshasa & Lancement Public (S11–S12)
**But** : Éprouver le système sur le terrain à Kinshasa et ouvrir progressivement au public.

- [ ] **Bêta Fermée Pilote (3 à 5 communes de Kinshasa)** :
  - Test en conditions réelles avec 10 professionnels et 30 clients pilotes (Gombe, Ngaliema, Kintambo).
  - Suivi des KPI clés : temps d'acceptation (< 30s), taux de complétion (> 85 %), satisfaction client.
- [ ] **Audit Final & Bascule PROD** :
  - Migration du schéma validé sur le projet Supabase PROD (`jlhxekawyooctjoigbbe`).
  - Déploiement de la console web d'administration sur `https://admin.erea-app.com`.
  - Signature et publication des bundles Android (AAB) sur Google Play Console et iOS sur TestFlight.
- [ ] **Hypercare 14 Jours Post-Lancement** :
  - Surveillance active des files de litiges, des erreurs 5xx et de la réconciliation comptable.
  - Équipe support opérationnelle sur le canal WhatsApp officiel.

> **🏁 Gate 5 (Clôture)** : Marketplace eREA active à Kinshasa, applications disponibles sur les stores officiels, exploitation opérationnelle autonome.

---

## 4. Matrice des Risques Spécifiques RDC & Parades

| Risque identifié | Impact potentiel | Stratégie de parade eREA intégrée |
| :--- | :--- | :--- |
| **Instabilité réseau 3G/4G à Kinshasa** | Déconnexions en cours de commande | Cache local `shared_preferences`, reconnexion automatique BLoC, persistance de l'état de commande |
| **Téléphones d'entrée de gamme (Tecno, Infinix, Itel)** | Ralentissements, saturation mémoire | Interface optimisée sans animations lourdes, taille d'APK allégée, pagination des historiques |
| **Absence d'adresses postales formelles** | Artisan incapable de localiser le client | **Champ repère visuel kinois obligatoire** (`request_page.dart`), lien direct itinéraire Google Maps |
| **Monnaie divisionnaire inexistante en CDF** | Conflits lors du rendu de monnaie | **Arrondi recommandé aux coupures de 500 CDF** calculé sur l'écran devis (`C-05`) |
| **Solde artisan insuffisant pour prélever les 20 %** | Manque à gagner pour la plateforme | **Contrôle bloquant du solde minimum ($\ge 15\,000\text{ CDF}$)** avant autorisation du mode Live |
| **Fraude ou contestation de prestation** | Litige sur le paiement espèces | Horodatages serveur immuables, géolocalisation à l'arrivée, module d'instruction contradictoire AAL2 |

---

## 5. Checklist Finale « Go Live »

- [x] Schéma BDD 23 tables déployé sans mock data (`00_domain.sql` à `50_jobs.sql`).
- [x] Edge Function `quote-order` avec repli géodésique kinois ($1{,}3\times$) opérationnelle.
- [x] Applications Flutter Client et Pro compilables avec 0 erreur et tests 100 % passants.
- [x] Console Web Admin React compilable (`vite build`) avec cloisonnement RBAC 4 rôles.
- [ ] Clés de production Flexpaie validées avec les 4 opérateurs (M-Pesa, Orange, Airtel, Afrimoney).
- [ ] Clé Google Routes serveur et clé Google Maps Android restreinte par SHA-1.
- [ ] Compte de service Firebase FCM configuré pour les notifications push en arrière-plan.
- [ ] Console d'administration hébergée en HTTPS sous `https://admin.erea-app.com`.
- [ ] Fiches de magasin Google Play Console et Apple Developer prêtes pour la soumission.
