# Plan — un seul compte pour eREA Client et eREA Pro

*Plan du 15 décembre 2026.* **Appliqué en production le 15 décembre 2026** (migration `20261215100000_single_account_client_pro.sql`, `send-push` redéployée) avec les 4 recommandations retenues. Les apps mobiles doivent être republiées pour en profiter.

Écarts par rapport au plan :
- `create-pro-portal-handoff`, `redeem-pro-portal-handoff` et l’espace pro web gardent le test `role = 'pro'` : tout compte qui a un profil pro a ce rôle (vérifié en prod), il n’y avait donc rien à changer.
- « Tout marquer comme lu » marque aussi les notifications de l’autre application du même compte.
- La notification « Compte validé » ne parle plus de wallet ni de recharge (cohérence avec docs/12).

## Objectif

Une même personne utilise **un seul compte** eREA (même e-mail, même connexion Google ou Apple) :

| Application | Ce que le compte peut y faire |
|---|---|
| eREA Client | Commander des prestations, toujours |
| eREA Pro | Proposer des prestations et recevoir des commandes, **une fois le profil pro rempli et le KYC validé** |

L’historique client reste intact. Le compte de facturation (wallet côté serveur) reste réservé à l’activité pro.

## Ce qui existe aujourd’hui (constaté dans le code)

**Supabase**

- `profiles.role` vaut `client`, `pro` ou `admin`, une seule valeur par compte. Il est fixé à l’inscription d’après l’app utilisée (`app_role` dans les métadonnées).
- `save_profile(p_role => 'pro')` transforme un compte client en pro, **sauf s’il a déjà passé une commande** : « Ce compte possède déjà une activité client. »
- `quote_candidates` (recherche de prestataires, utilisée par `quote-order` et `discover-providers`) exige `role = 'client'` : « Compte client requis. »
- **Faille à corriger quoi qu’il arrive :** rien n’exclut le demandeur de la liste des prestataires. Avec un compte double, un pro pourrait recevoir sa propre commande.
- Les fonctions pro (passage en ligne, offres, wallet) ne testent pas le rôle mais l’existence de `pro_profiles`. Elles fonctionnent déjà pour un compte double.
- `create-pro-portal-handoff`, `redeem-pro-portal-handoff` et l’espace pro web exigent `role = 'pro'`.
- `device_tokens` ne sait pas **dans quelle app** est installé le téléphone, et `notifications` ne sait pas **à quel usage** (client ou pro) elle s’adresse. Avec un compte double, une alerte « Nouvelle demande » arriverait aussi dans eREA Client.
- `request_account_deletion` vérifie déjà les commandes en cours des deux côtés et le solde non nul.

**Apps Flutter** (`packages/erea_mobile`)

- `app.dart` affiche « Compte enregistré comme … » et bloque l’accès si le rôle ne correspond pas à l’app. Seule exception : un client peut devenir pro dans eREA Pro tant qu’il n’a pas de profil pro.
- `repository.history()` lit les commandes où l’on est client **ou** pro. Les deux historiques se mélangeraient.
- L’écoute temps réel des commandes est déjà filtrée par app (`client_id` ou `pro_id`).

**Admin** : la recherche affiche un seul libellé (Client, Professionnel ou Administrateur), et la file des comptes suspendus ne liste que `role = 'client'`.

## Décisions à prendre avant de coder

1. **Activité simultanée.** Recommandé : un compte ne peut pas être en ligne comme pro pendant qu’il a une commande client active, ni commander pendant une mission pro.
2. **Suspension.** Une suspension s’applique au compte entier, donc aux deux usages. Recommandé : la garder ainsi au départ, plus simple et plus sûr.
3. **Comptes administrateurs.** Recommandé : ils restent exclus des deux apps.
4. **Doublons existants** (une personne qui a déjà deux comptes). Recommandé : pas de fusion automatique ; fusion manuelle par le support si nécessaire.

## Principe technique

`pro_profiles` devient la source de vérité de la capacité pro. `profiles.role` est **conservé** pour rester compatible avec les versions des apps déjà installées :

- `client` : compte sans profil pro ;
- `pro` : compte qui a un profil pro, et qui peut aussi commander ;
- `admin` : inchangé.

Une ancienne version d’eREA Pro continue de fonctionner pour les pros. Une ancienne version d’eREA Client refusera un compte pro (« Compte différent ») jusqu’à la mise à jour, ce qui est acceptable.

## Étapes

### 1. Base de données (une migration dans `supabase/migrations/`)

1. Fonctions d’aide `app_private.is_member(uid)` (client ou pro, non suspendu, non supprimé) et `app_private.has_pro_profile(uid)`.
2. `quote_candidates` : accepter `role in ('client','pro')`, et **exclure le demandeur** (`p.id <> p_client`).
3. **Contrainte de sécurité** sur `orders` : `pro_id is null or pro_id <> client_id`. Ajouter les mêmes gardes dans `advance_dispatch` et `respond_offer`. Les avis « sur soi-même » deviennent impossibles par construction.
4. `save_profile` : supprimer le blocage « activité client ». Devenir pro crée `pro_profiles` et le compte de facturation, et passe `role` à `pro` sans toucher aux commandes client.
5. Selon la décision 1 : `set_live` refuse si une commande client est active, et la création de commande refuse si le compte est en ligne ou en mission.
6. Notifications :
   - `device_tokens.app` (`client` / `pro`) ; `save_device_token` reçoit l’app ;
   - `notifications.audience` (`client` / `pro`), déduite dans `app_private.notify` : offres, KYC et facturation vont au pro ; une commande va à la partie concernée, client ou pro ;
   - les anciens jetons sans app continuent de tout recevoir.
7. Tests SQL dans `supabase/tests/` : compte double, auto-commande refusée, client devenu pro avec historique, audience des notifications.

### 2. Edge functions

- `send-push` : n’envoyer qu’aux jetons de la bonne app.
- `create-pro-portal-handoff` / `redeem-pro-portal-handoff` : vérifier `pro_profiles` plutôt que `role`.
- `quote-order` et `discover-providers` : rien à changer, ils passent par `quote_candidates`.

### 3. Apps Flutter

- `app.dart` : eREA Client accepte `client` et `pro`. eREA Pro accepte `pro`, et accepte `client` en l’envoyant vers l’inscription pro. Les comptes `admin` restent bloqués.
- Inscription pro d’un client existant : message « Votre compte client reste actif. Complétez votre profil professionnel pour recevoir des demandes. »
- `history()` et commande en cours : filtrer par app (`client_id` dans Client, `pro_id` dans Pro).
- Liste des notifications et sons : filtrer par `audience`.
- Enregistrement du jeton push avec l’app.
- Tests widget : garde d’accès des deux apps, historique non mélangé.

### 4. Web

- Espace pro web : accepter tout compte qui a un profil pro.
- Admin : afficher « Client · Professionnel » pour un compte double, et corriger la file des suspendus pour inclure tous les comptes non administrateurs.

### 5. Connexion Google et Apple

- **Google** : le même compte Google donne le même utilisateur Supabase dans les deux apps. À vérifier sur le projet dev.
- **Apple** : l’identifiant Apple et l’adresse masquée « Hide My Email » sont propres à l’**équipe développeur**. Les deux apps doivent être publiées sous la même Team ID pour retrouver le même compte. À vérifier.

### 6. Déploiement

1. Appliquer la migration sur **dev** (`uxqrnhyvynjsrggkaldl`), déployer les fonctions modifiées et tester les parcours avec un compte double.
2. Publier les nouvelles versions des deux apps.
3. Appliquer la migration en **prod** (`jlhxekawyooctjoigbbe`) avec ton accord explicite, puis redéployer `send-push` et les fonctions de l’espace pro.
4. Surveiller pendant quelques jours : commandes refusées « Compte client requis », notifications mal routées.

## Risques

- **Sécurité des autorisations.** Chaque fonction qui distingue client et pro doit être relue. La contrainte `pro_id <> client_id` protège même si une fonction est oubliée.
- **Anciennes versions des apps.** Elles ne savent pas filtrer l’historique ni les notifications par app : un compte double y verrait les deux. Il faut inciter à mettre à jour, voire imposer une version minimale.
- **Comptes déjà doubles.** Ils ne sont pas fusionnés ; le support doit savoir l’expliquer.
