# Audit complet eREA — 15 décembre 2026

Audit en lecture seule du monorepo et de la base de production `jlhxekawyooctjoigbbe` (requêtes `SELECT` uniquement, via `supabase db query --linked`). Aucun code n’a été modifié et rien n’a été commité.

**Périmètre** : `supabase/migrations` (35 migrations, synchronisées avec la prod), les 13 Edge Functions, les définitions SQL **réellement en production** (55 fonctions extraites par `pg_get_functiondef`), les politiques RLS, les droits, les buckets, les tâches cron, les apps Flutter (`erea_client`, `erea_pro`, `packages/erea_mobile`, `packages/erea_ui`) et les apps web (`erea_admin`, `erea_web`).

**Référence fichier:ligne** : pour le SQL, la référence pointe vers la **dernière migration qui définit l’objet** ; le comportement décrit a été vérifié sur la version déployée en production.

---

## 1. Synthèse

| Gravité | Nombre | Thèmes principaux |
|---|---|---|
| Critique | 1 | Dispatch limité à un seul pro par commande |
| Haute | 5 | Boucle realtime liée au battement de présence, dette wallet sans plafond, numéro WhatsApp non vérifié, erreurs du passage en ligne masquées sur Android, RPC anonyme exposant les pros en ligne |
| Moyenne | 12 | Pénalités, annulations, re-KYC sur changement de photo, cohérence des seuils de présence, messages d’erreur, formatage des montants… |
| Basse | 10 | Code mort, cohérence de libellés, durcissements mineurs |

**Points solides à conserver** : RLS active sur toutes les tables avec lecture seule côté `authenticated` (aucune écriture directe : tout passe par des RPC `SECURITY DEFINER` à `search_path` figé), journaux immuables (`wallet_transactions`, `admin_audit_log`, `payment_events`, `order_events`), recharges FlexPay idempotentes et vérifiées côté serveur (le webhook ne fait jamais confiance au code de succès reçu), contrôle AAL2 obligatoire pour l’admin, masquage des données personnelles pour les rôles non super-admin, garde anti-clé secrète dans le build Vite, `allowBackup=false` et trafic en clair interdit sur Android, cache de lecture mobile chiffré, tarif unique réellement appliqué côté serveur (le prix transmis par le client n’est jamais repris).

**Données de production qui illustrent les constats** (au 15/12/2026) :
- 58 devis sur 30 jours : **100 % n’avaient qu’un seul candidat** ; 27 commandes : **toutes une seule offre de dispatch**.
- 27 commandes au total : 19 terminées, 8 annulées, **toutes les 8 pour « aucun professionnel disponible »**.
- 19 comptes client : **12 sans numéro de téléphone** (ils ne peuvent plus commander tant qu’ils n’en ajoutent pas).
- Promo « Live sans minimum » active (`promo_live_enabled = true`) ; un wallet pro est à **−45 371 CDF**.

---

## 2. Constats détaillés

### 2.1 Critique

#### C1 — Le dispatch n’invite qu’un seul professionnel par commande
- **Fichier** : `supabase/migrations/20261215140000_admin_service_tariffs.sql:228` (`store_quote`), déjà présent dans `20261119214500_checkout_and_dispatch_reliability.sql:82`.
- **Constat** : `store_quote` calcule le prix sur la distance du **premier** candidat (le plus proche), puis ne garde que les candidats tels que `route_km <= km + 0.05`. Tous les pros situés à plus de 50 m de plus que le premier sont écartés. La cascade de `advance_dispatch` (offre de 30 s, puis le suivant) n’a donc jamais de suivant.
- **Scénario** : un client à Lemba commande une coiffure. Trois pros sont en ligne à 1,2 km, 2,5 km et 4 km. Seul le pro à 1,2 km reçoit l’offre. Il ne répond pas dans les 30 s (téléphone en poche, réseau coupé) : la commande est annulée avec « Aucun professionnel disponible », alors que deux autres pros étaient disponibles.
- **Preuve prod** : 58/58 devis à un seul candidat, 27/27 commandes à une seule offre, 8/8 annulations « aucun professionnel disponible ».
- **Correction proposée** : garder jusqu’à N candidats (par ex. 5) dans le rayon, et fixer le prix de déplacement de façon indépendante du pro qui accepte : soit sur la distance du **plus éloigné** des candidats retenus (plafonnée), soit sur un forfait de déplacement par tranche de distance, soit en n’invitant que les pros dont la distance reste dans une tolérance raisonnable (par ex. +2 km). À trancher côté métier (voir plan, lot 1).

### 2.2 Haute

#### H1 — Chaque battement de présence du pro relance un rafraîchissement complet de l’app Pro
- **Fichiers** : `packages/erea_mobile/lib/src/controller.dart:465` (abonnement realtime à `pro_profiles`) et `:445` (`refresh()` à chaque évènement) ; `supabase/migrations/20261024121144_erea_production_schema.sql:342` (`heartbeat` met à jour `pro_profiles.heartbeat_at` et `updated_at`) ; `pro_profiles` est dans la publication `supabase_realtime`.
- **Constat** : `heartbeat` modifie la ligne `pro_profiles` du pro, ce qui émet un évènement realtime vers ce même pro, qui déclenche `refresh()` : environ 6 à 7 requêtes (profil, profil pro, éligibilité wallet, paramètres, historique, notifications, offres). En présence, cela arrive toutes les 30 s. En prestation, les positions partent toutes les 2 à 3 s (`_schedulePositionFlush`, écart minimal 2 s, `controller.dart:743`).
- **Scénario** : un pro se rend chez une cliente pendant 20 minutes. L’app envoie environ 400 battements, donc environ 2 500 à 2 800 requêtes HTTP. Le forfait data et la batterie du pro s’épuisent, et le quota Supabase est consommé inutilement.
- **Correction** : ne pas relancer `refresh()` sur un évènement `pro_profiles` qui ne change que `heartbeat_at`, `current_lat`, `current_lng` ou `updated_at` (comparer `oldRecord`/`newRecord` sur `is_live`, `is_in_service`, `verification_status`), ou retirer `pro_profiles` de la publication et notifier les changements de statut par `notifications`.

#### H2 — La dette wallet des pros n’a aucun plafond tant que la promo est active
- **Fichiers** : `supabase/migrations/20261024121144_erea_production_schema.sql:538` et suivantes (`progress_order` débite la commission sans contrôle de solde) ; `20261212090000_restore_launch_promo_control.sql` (promo) ; paramètres prod `promo_live_enabled = true`.
- **Constat** : avec la promo active, le seuil de 5 000 CDF n’est contrôlé nulle part (`set_live`, `respond_offer`, `advance_dispatch`, `dispatch_tick`). La commission (20 % du total, déplacement compris) est débitée à chaque fin de prestation, et le solde peut descendre sans limite.
- **Scénario** : un pro enchaîne les prestations payées en espèces sans jamais recharger. Son wallet est déjà à −45 371 CDF en prod. À la fin de la promo, il est bloqué d’un coup avec une dette importante, ou quitte la plateforme sans la régler.
- **Correction** : définir un plafond de dette même en promo (par ex. −50 000 CDF : plus d’offres au-delà), et afficher la dette dans l’app Pro et dans l’admin (alerte « dette > X »).

#### H3 — Le numéro WhatsApp n’est pas vérifié et peut être « squatté »
- **Fichiers** : `supabase/migrations/20261215160000_whatsapp_contact.sql:159` (`save_profile`) ; `app_private.auth_created` ; `packages/erea_mobile/lib/src/features/common/auth_page.dart:79-93`.
- **Constat** : le numéro est obligatoire et unique, mais jamais vérifié (ni OTP SMS ni WhatsApp). Le pré-contrôle `check_phone_available` renvoie toujours `true` à un visiteur non connecté (c’est voulu, pour éviter l’énumération), donc il ne sert à rien au moment de l’inscription. Si le numéro est déjà pris, le trigger `auth_created` lève `23505` et l’utilisateur reçoit « Impossible de finaliser l’authentification », un message trompeur.
- **Scénarios** : (1) une personne inscrit le numéro d’une autre : le vrai titulaire ne peut plus s’inscrire et reçoit un message incompréhensible ; (2) un client saisit un numéro erroné : après acceptation, le pro appelle une personne étrangère et reçoit l’adresse exacte d’un client qu’il ne peut pas joindre.
- **Correction** : vérification du numéro (OTP SMS Supabase, ou code envoyé par WhatsApp Business) avant la première commande ou le premier passage en ligne ; message clair « numéro déjà utilisé » à l’inscription ; procédure support de récupération d’un numéro.

#### H4 — Sur Android, les erreurs du passage en ligne sont remplacées par un message générique
- **Fichiers** : `packages/erea_mobile/lib/src/features/pro/pages/pro_home_page.dart:339-345` ; `packages/erea_mobile/lib/src/controller.dart:352-354`.
- **Constat** : sur Android uniquement, toute erreur de `set_live` est transformée en `{'is_live': false, 'reason': 'unavailable'}`. Le message précis du serveur est perdu : « Votre identité doit être validée… », « Terminez votre commande client avant de passer en ligne », « Activez votre position dans la zone de Kinshasa ». De plus, sur Android, le contrôleur ne lit jamais l’éligibilité wallet ni ne crée le profil pro manquant (`hideWalletFeatures`).
- **Scénario** : un pro (compte unique) a une commande client en cours et touche « Passer en ligne » sur Android. Il voit un message vague de disponibilité, sans savoir qu’il doit d’abord terminer sa commande client. Le support reçoit l’appel.
- **Correction** : afficher `friendlyError(error)` quand le serveur renvoie un message métier (code `P0001`) et ne garder le repli générique que pour les erreurs réseau. Documenter et tester explicitement la divergence Android/iOS.

#### H5 — RPC `get_active_pros` exécutable sans authentification
- **Fichiers** : `supabase/migrations/20261029130000_get_active_pros_rpc.sql:47` (`grant … to authenticated, anon`) ; dernière définition `20261123120000_pro_presence_rating_dispatch.sql:379`.
- **Constat** : n’importe qui, avec la clé publique (présente dans les apps et le site), peut lister en temps réel les identifiants, noms complets, photos et services des pros en ligne. La fonction n’est plus utilisée par aucune app (aucun appel dans `apps/` ni `packages/`).
- **Scénario** : un tiers interroge l’API toutes les minutes et reconstitue les horaires de travail nominatifs de chaque pro.
- **Correction** : `revoke execute … from anon, authenticated` puis supprimer la fonction.

### 2.3 Moyenne

| # | Constat | Fichier:ligne | Scénario | Correction |
|---|---|---|---|---|
| M1 | La commission (20 %) s’applique au **total**, frais de déplacement et majoration de nuit compris. | `20261215140000_admin_service_tariffs.sql:255` | Maquillage à 30 000 CDF + 8 km × 2 000 = 46 000 CDF : 9 200 CDF de commission, dont 3 200 sur l’essence du pro. | Décision métier : commission sur `base_price` seul, ou validation explicite de la règle et mention dans les CGU Pro. |
| M2 | Pénalité pro (4 000 CDF) appliquée même si le motif est « Client injoignable par WhatsApp ». | `20261024121144_erea_production_schema.sql:554` ; `features/order/cancel_page.dart:35` | Le client a donné un faux numéro (voir H3) ; le pro annule après 3 min et paie la pénalité. | Exonérer ce motif après N tentatives tracées, ou laisser le support arbitrer via un litige. |
| M3 | Quand le pro annule une commande acceptée, elle est annulée pour le client : aucun re-dispatch. | `cancel_order` (prod) | Le pro accepte puis annule (panne de moto) : le client doit tout recommencer. | Remettre la commande en `pending` et relancer `advance_dispatch` sur les candidats restants (dépend de C1). |
| M4 | Le client peut annuler gratuitement jusqu’au démarrage, même après l’arrivée du pro. | `cancel_order` (prod) ; `help_page.dart:188` | Le pro traverse Kinshasa, arrive, et le client annule sans frais : déplacement perdu. | Frais d’annulation client après `arrived_at`, ou indemnité de déplacement. |
| M5 | Un changement de **photo** ou de nom repasse un pro validé en « en attente » et le met hors ligne. | `20261215160000_whatsapp_contact.sql:188` | Un pro change sa photo un samedi matin : il ne peut plus travailler jusqu’à la revalidation par l’admin. | Revalidation asynchrone (le pro reste en ligne, l’admin contrôle a posteriori), ou avertissement explicite avant l’enregistrement. |
| M6 | Seuils de présence incohérents : backend 180 s (`presence_seconds`), admin 120 s codés en dur. | `apps/erea_admin/src/pages/LivePage.jsx:59,146,158,195` ; `20261119120000_cdf_only_runtime.sql:414` (`admin_dashboard` : 2 min) | L’admin voit un pro « sans signal » qui reçoit pourtant encore des offres. | Lire `presence_seconds` depuis `app_settings` partout. |
| M7 | Montant de fin de prestation mal formaté dans la notification. | `20261024121144_erea_production_schema.sql:538` | Prod : « Réglez 12338.00 CDF en espèces au prestataire. » | `to_char(round(estimated_price), 'FM999G999G999')` avec espace insécable, et arrondi du total à 500 ou 100 CDF près. |
| M8 | Les totaux ne sont pas arrondis : le client doit payer en espèces des montants comme 12 338 CDF. | `store_quote`, `20261215140000_admin_service_tariffs.sql:240-250` | Rendu de monnaie impossible en espèces à Kinshasa. | Arrondir `fee`/`total` au multiple de 500 CDF supérieur. |
| M9 | `discover-providers` renvoie la photo de chaque pro et un « prix de base » par pro, alors que le tarif est unique. | `supabase/functions/discover-providers/index.ts:291-305` | La carte client affiche une « fourchette de prix » qui n’a plus de sens, et expose l’avatar avant toute commande. | Renvoyer le tarif unique et une icône générique ; pas de photo avant l’acceptation. |
| M10 | `resolve_dispute` envoie la **justification interne** de l’admin aux deux parties, sans `audience`. | `20261215140000_admin_service_tariffs.sql:422` | La note « client de mauvaise foi, déjà 3 litiges » arrive en notification chez le client, sur ses deux apps. | Séparer le message public de la justification d’audit et passer par `app_private.notify`. |
| M11 | Délai d’envoi des pièces KYC (15 s) trop court pour 10 Mo sur réseau mobile. | `packages/erea_mobile/lib/src/repository.dart:137` | Un pro en 3G à Kimbanseke n’arrive jamais à envoyer son selfie. | Timeout adapté à la taille (60 s ou plus), compression plus forte, reprise. |
| M12 | Aucun test pour la vitrine et le portail Pro web (`npm test` absent), alors que le portail gère les recharges. | `apps/erea_web/package.json` | Une régression du parcours de recharge passe en production sans alerte. | Tests `node:test` sur le formatage, la validation du montant et l’échange du code de transfert. |

### 2.4 Basse

| # | Constat | Fichier:ligne |
|---|---|---|
| B1 | Comparaison du secret non constante dans `dispatch-worker` (les autres fonctions utilisent `constantTimeEqual`). La tâche cron appelle d’ailleurs `dispatch_tick` directement : la fonction pourrait être retirée. | `supabase/functions/dispatch-worker/index.ts:4` |
| B2 | La notification « Compte validé » affiche la justification de l’admin comme message au pro. | `admin_action` (prod), `20261215140000_admin_service_tariffs.sql` (bloc KYC) |
| B3 | Notification d’avis : `target_id` renseigné alors que le lien profond `reviews` n’est accepté que sans identifiant, donc pas de lien. | `send-push/index.ts:310` ; `submit_review` (prod) |
| B4 | Son `expired` mappé vers un canal Android mais jamais produit par `soundKey`. Le mapping par **titre français** est fragile : renommer un titre casse le son. | `send-push/index.ts:234-264` |
| B5 | `enforce_service_tariff` n’interdit qu’un prix **inférieur** au tarif ; avec le tarif unique, l’égalité stricte serait plus sûre. | `20261215140000_admin_service_tariffs.sql:67` |
| B6 | Libellés « – facultatif » et branches `!_phoneRequired` devenus du code mort. | `auth_page.dart:60,331-333` ; `edit_profile_page.dart:120,313-315` |
| B7 | Le seuil wallet est figé à 5 000 CDF par trigger alors qu’il est présenté comme un paramètre modifiable dans l’admin. | `20261212090000_restore_launch_promo_control.sql:12` |
| B8 | `admin-invite` : validation d’email minimale (`includes('@')`). | `supabase/functions/admin-invite/index.ts:5` |
| B9 | Branche `USD` morte dans `cancel_order` (`penalty_usd`). | `20261024121144_erea_production_schema.sql:555` |
| B10 | Les compétences `skill-erea-flexpaie-fintech` et `skill-erea-geo-dispatch` décrivent encore le bi-devise USD/CDF et un prix fixé par le pro : elles contredisent le produit actuel (CDF seul, tarif unique admin). | `.agents/skills/…/SKILL.md` |

---

## 3. Revue par axe

### 3.1 Backend (Supabase)
- **RLS et droits** : conformes. Toutes les tables `public` ont la RLS active ; `authenticated` n’a **aucun** droit d’écriture direct. `order_quotes` est en lecture par colonnes (sans `candidates` ni `settings_snapshot`). La vue `admin_profiles` est en `security_barrier` et filtrée par `admin_access()`.
- **RPC** : `SECURITY DEFINER` + `search_path` figé partout. Les RPC de service (`begin_recharge`, `settle_recharge`, `store_quote`, `quote_candidates`, `dispatch_tick`, `consume/issue_pro_wallet_handoff`) ne sont pas exécutables par `anon`/`authenticated`. Seules exceptions : `get_active_pros` (H5) et `check_phone_available` (sans risque, renvoie `true` aux anonymes).
- **`admin_action`** : séparation des rôles correcte (support / finance / super_admin), justification obligatoire, audit systématique. Points d’attention : M10, B2, B7.
- **`dispatch_tick`** : cron toutes les 10 s (8 918 exécutions réussies sur 24 h, aucun échec). La logique est saine ; le problème est en amont (C1).
- **`send-push`** : secret comparé en temps constant, contenu de l’écran verrouillé neutralisé, tokens invalides purgés, audience client/pro filtrée. Voir B3 et B4.
- **FlexPay** : solide (idempotence, vérification `apicheck`, journal `payment_events`, rapprochement cron toutes les 5 min).
- **Stockage** : `kyc-documents` et `dispute-attachments` privés (URL signées de 120 s auditées) ; `avatars` et `salons` publics (acceptable, voir M9).

### 3.2 Frontend
- **Flutter** : architecture Cubit unique (`AppController`), résilience réseau soignée (backoff, cache chiffré, timeouts de 15 s). Voir H1, H4 et M11. Résultats d’analyse et de tests : section 5.
- **Admin** : session en mémoire seulement, AAL2, CSP stricte, garde anti-clé secrète au build ; 19/19 tests OK, build OK.
- **Vitrine et portail Pro** : CSP stricte, mode démo limité à `import.meta.env.DEV`, code de transfert retiré de l’URL (`history.replaceState`) ; build OK ; pas de tests (M12).

### 3.3 UX/UI
- Messages d’erreur parfois trompeurs : H3 (numéro déjà pris), H4 (Android).
- Montants en espèces non arrondis et mal formatés (M7, M8).
- Re-KYC brutal après un changement de photo (M5).
- 12 clients sur 19 sans numéro : la garde `app.dart:247` les envoie bien vers « Finaliser mon inscription », mais un message expliquant *pourquoi* (le pro vous appellera sur WhatsApp) mérite d’être visible avant le formulaire. Le texte existe (`edit_profile_page.dart:168`) : à vérifier sur un vrai compte ancien.

### 3.4 Logique métier
| Règle | État |
|---|---|
| Tarif unique fixé par l’admin | ✅ Appliqué côté serveur (`service_tariff`, `save_services`, `quote_candidates`, `store_quote`, triggers). B5 à durcir. |
| CDF uniquement | ✅ Triggers `enforce_cdf_money` sur toutes les tables monétaires ; aucun reliquat USD dans le code mobile ou admin. |
| Commission et facturation pro | ⚠️ M1 (assiette), H2 (dette sans plafond), B7. |
| Dispatch | ❌ C1, M3. |
| Présence en ligne (180 s) | ✅ côté serveur ; ⚠️ H1 (coût), M6 (incohérence admin). |
| Contact WhatsApp | ✅ Visible seulement après acceptation et 24 h après la fin (`order_contact`) ; ⚠️ H3, M2. |

### 3.5 Parcours utilisateur
- **Client** — inscription (H3) → numéro obligatoire (garde OK) → estimation (M8, M9) → commande (C1 : forte probabilité d’échec dès qu’un pro ne répond pas) → suivi (OK, partage de position au salon) → annulation (M4) → paiement en espèces (M7) → notation (B3).
- **Pro** — inscription → profil et services (tarif imposé, OK) → KYC (M11 ; 3 pièces exigées par `submit_kyc` et `admin_action`) → validation admin → passage en ligne (H4 sur Android, H2 en promo) → offre de 30 s (C1 : aucune seconde chance pour le client) → acceptation → WhatsApp (H3, M2) → prestation (H1) → fin et commission (M1, H2).

---

## 4. Plan de correction priorisé

Estimations en jours-développeur (j), tests et recette compris. Chaque lot contient des migrations SQL à appliquer en prod après validation.

| Lot | Contenu | Gravité traitée | Estimation | Dépendances |
|---|---|---|---|---|
| **Lot 1 — Dispatch fiable** | C1 (pool de candidats N ≤ 5 et règle de prix du déplacement à décider), M3 (re-dispatch après annulation du pro), tests SQL de la cascade, suivi du taux « aucun pro » dans l’admin | Critique + moyenne | **2,5 à 3 j** | Décision métier sur la règle de prix du déplacement |
| **Lot 2 — Sobriété réseau de l’app Pro** | H1 (filtrer les évènements realtime de battement), mesure avant/après du nombre de requêtes sur une prestation simulée | Haute | **1 j** | — |
| **Lot 3 — Sécurité et confidentialité** | H5 (révoquer puis supprimer `get_active_pros`), M10 (message public ≠ justification), B2, M9 (pas d’avatar avant acceptation), B1, B8 | Haute + moyenne + basse | **1,5 j** | — |
| **Lot 4 — Identité et contact WhatsApp** | H3 (vérification OTP du numéro, message « numéro déjà utilisé », procédure support), M2 (motif « client injoignable » sans pénalité automatique) | Haute + moyenne | **3 à 4 j** | Choix du canal OTP (SMS Supabase ou WhatsApp Business) et coût par message |
| **Lot 5 — Règles financières** | H2 (plafond de dette en promo, affichage dette), M1 (assiette de commission), M4 (frais d’annulation après arrivée), M7 et M8 (arrondi et formatage CDF), B5, B7, B9 | Haute + moyenne + basse | **2,5 j** | Décisions métier (plafond, assiette, frais) |
| **Lot 6 — UX mobile** | H4 (messages serveur sur Android), M5 (revalidation non bloquante), M11 (upload KYC), B3, B4, B6 | Haute + moyenne + basse | **2 j** | — |
| **Lot 7 — Outillage et cohérence** | M6 (seuil de présence unique), M12 (tests web et premiers tests de l’app Pro), B10 (mise à jour des compétences), commit des changements en attente | Moyenne + basse | **1,5 j** | Le commit des changements en attente revient à la session qui les a produits |

**Total estimé : 14 à 15,5 jours-développeur.**

Ordre recommandé : **Lot 1 → Lot 2 → Lot 3** (environ une semaine, gain immédiat sur le taux de commandes servies et sur la consommation data des pros), puis **Lot 5** et **Lot 4** une fois les décisions métier prises, puis les **Lots 6 et 7**.

### Décisions métier nécessaires avant de corriger
1. **Prix du déplacement avec plusieurs pros invités** : distance du plus éloigné des candidats retenus (plafonnée), forfait par tranche de distance, ou tolérance de distance ?
2. **Assiette de la commission** : tarif de la prestation seul, ou total déplacement compris ?
3. **Plafond de dette pendant la promo** : quel montant ?
4. **Frais d’annulation client** après l’arrivée du pro : oui ou non, et quel montant ?
5. **Vérification du numéro** : OTP SMS (coût par SMS en RDC) ou code WhatsApp Business ?

---

## 5. Vérifications exécutées

| Commande | Résultat |
|---|---|
| `npm test` (erea_admin) | ✅ 19/19 tests réussis |
| `vite build` (erea_admin) | ✅ build réussi |
| `npm test` (erea_web) | ⚠️ aucun script `test` défini (M12) |
| `vite build` (erea_web) | ✅ build réussi (bundle unique de 282 Ko, 86 Ko gzip) |
| `flutter analyze` / `flutter test` | voir ci-dessous |
| `supabase migration list --linked` | ✅ local et distant synchronisés (35/35) |
| Requêtes prod (lecture seule) | Fonctions, droits, RLS, publication realtime, buckets, cron, paramètres, statistiques de dispatch |

**Résultats Flutter** (`--no-pub`) :

| Paquet | `flutter analyze` | `flutter test` |
|---|---|---|
| `packages/erea_mobile` | ✅ aucun problème | ✅ 26/26 |
| `packages/erea_ui` | ✅ aucun problème | ✅ 2/2 |
| `apps/erea_client` | ✅ aucun problème | ✅ 128/128 |
| `apps/erea_pro` | ✅ aucun problème | ⚠️ dossier `test/` sans aucun fichier `*_test.dart` |

Remarques : l’app Pro n’a donc aucun test propre. Ses écrans sont couverts en partie par `packages/erea_mobile/test/pro_screens_test.dart`, mais ni le passage en ligne, ni l’offre de 30 s, ni la fin de prestation ne sont testés dans l’app elle-même. À ajouter au lot 7. Pendant l’analyse, Flutter a aussi échoué à joindre `github.com` (`fetch --tags`), ce qui est sans effet sur les résultats.

---

## 6. État des corrections (16/12/2026)

Corrections réalisées dans l'arbre de travail : rien n'est commité, et **rien n'est encore déployé en production**.

| Lot | Constats | Réalisation |
|---|---|---|
| 1 | C1, M3 | `store_quote` invite jusqu'à 5 pros dont la distance dépasse d'au plus 2 km celle du plus proche ; le prix reste calculé sur le plus proche. `cancel_order` remet la commande en recherche quand le pro se désiste. `advance_dispatch` prévient le client quand aucune recherche n'aboutit. |
| 2 | H1 | `controller.dart` : un évènement `pro_profiles` ne relance `refresh()` que si un statut change (`proProfileStatusChanged`). |
| 3 | H5, M9, M10, B1, B2, B8 | `get_active_pros` supprimée. `discover-providers` n'envoie plus de photo (la requête lisait de toute façon une colonne `avatar_url` inexistante). Message public distinct de la justification pour les litiges, message fixe à la validation KYC. Secret de `dispatch-worker` comparé en temps constant, email vérifié dans `admin-invite`. |
| 5 | H2, M7, M8, B5, B9 | Plafond de dette en promo : `app_settings.promo_debt_limit_cdf` (50 000 CDF par défaut), réglable dans l'admin, appliqué partout via `app_private.wallet_floor()`. Totaux arrondis aux 500 CDF supérieurs. Montants formatés « 12 500 CDF ». Tarif strictement égal au tarif admin. Branche USD retirée. |
| 6 | H4, M5, M11, B3 | Android affiche les refus métier du serveur au passage en ligne. Seul un changement de nom relance la vérification (plus la photo). Délai d'envoi KYC proportionné à la taille du fichier. Lien profond des avis corrigé. |
| 7 | M6, M12, B10 | Présence de l'admin alignée sur `presence_seconds` (`src/presence.js`). Tests ajoutés : web (`npm test`), admin (présence), app Pro (filtre de présence). Compétences mises à jour (CDF seul, tarif unique, dispatch, plancher wallet). |

**Non traités, volontairement** :
- Lot 4 (H3 vérification WhatsApp, M2), reporté à votre demande. B6 aussi (code mort autour du numéro).
- M1 : assiette de commission inchangée (total), en attente de votre décision.
- M4 : pas de moyen d'encaisser des frais auprès du client (paiement en espèces, pas de wallet client).
- B4 : sons associés aux titres, demanderait un champ dédié dans `notifications`.
- B7 : seuil de 5 000 CDF laissé fixe (choix antérieur assumé).

**Déploiement** (dans cet ordre) :
1. Appliquer la migration `supabase/migrations/20261216090000_audit_fixes.sql`.
2. Déployer les Edge Functions `discover-providers`, `dispatch-worker` et `admin-invite`.
3. Publier l'admin : sa page Paramètres lit la nouvelle colonne, elle doit donc passer après la migration.
4. Publier les apps mobiles.
