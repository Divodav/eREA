---
name: skill-erea-flutter-bloc
description: Guide de développement et de maintenance des applications mobiles Flutter eREA (eREA Client et eREA Pro) et des packages partagés Dart (erea_core, erea_models). Utilise cette compétence pour concevoir, implémenter, déboguer ou tester du code Flutter avec l'architecture BLoC/Cubit, la gestion d'état réactive et les intégrations temps réel Supabase.
---

# Compétence Flutter BLoC & Architecture Mobile eREA

Cette compétence régit le développement, la maintenance et les tests des applications mobiles de l'écosystème eREA : **eREA Client** (`apps/erea_client`), **eREA Pro** (`apps/erea_pro`) ainsi que les packages Dart partagés (`packages/erea_core`, `packages/erea_models`).

---

## Quand utiliser cette compétence

- Développement ou modification d'écrans, widgets et flux utilisateurs dans `apps/erea_client` ou `apps/erea_pro`.
- Implémentation ou mise à jour de la logique métier réactive via `BLoC` ou `Cubit`.
- Ajout ou refactorisation d'entités, modèles DTO ou contrats de repository dans `packages/erea_models` et `packages/erea_core`.
- Intégration des flux temps réel Supabase (WebSockets, géolocalisation live, changement de statut de commande).
- Gestion des permissions natives (localisation GPS, appareil photo pour KYC, stockage) et deep linking (WhatsApp).
- Résolution de bugs UI, fuites mémoire de streams ou encodage de caractères spéciaux.
- Rédaction et exécution de tests unitaires et de widgets (`flutter test`).

---

## Architecture et Organisation du Monorepo

```text
apps/
  ├── erea_client/           # Application mobile pour les clients (recherche, réservation, suivi GPS)
  │     └── lib/
  │           ├── core/      # Routeur, services (localisation, cache), widgets partagés client
  │           ├── data/      # Implémentations des repositories, appels Supabase & Flexpaie
  │           ├── domain/    # Contrats abstraits des repositories
  │           └── presentation/ # BLoCs, Cubits, Pages, Bottom sheets par feature
  └── erea_pro/              # Application mobile pour les professionnels (Live, Wallet, KYC, Dispatch)
        └── lib/
              ├── core/      # Services natifs pro, audio/vibration dispatch, stockage sécurisé
              ├── data/      # Services Supabase Pro, transactions Wallet, upload KYC
              └── presentation/ # Switch Live, Carte des courses, Gestion des prestations
packages/
  ├── erea_core/             # Constantes partagées (communes, statuts, devise), formatters, erreurs
  └── erea_models/           # Entités métier pures (Provider, Booking, Service, KYC, Wallet)
```

---

## Règles et Standards de Développement

### 1. Gestion d'État (BLoC / Cubit)
- Privilégier `Cubit` pour les flux simples ou linéaires (authentification, profil, formulaires) et `Bloc` pour les flux complexes à événements multiples (réservation live, suivi GPS bidirectionnel).
- Toujours émettre des états immuables héritant de `Equatable`.
- Découper les états de manière explicite : `Initial`, `Loading`, `Success` (avec données), `Failure` (avec message d'erreur clair pour l'utilisateur).
- Fermer systématiquement les `StreamSubscription` dans la méthode `close()` du Bloc/Cubit pour éviter les fuites mémoire.

### 2. Intégrité Thématique et Charte Graphique eREA
- **Palette officielle** :
  - Fond sombre profond : `#111111` / `#18181B` (zinc-900).
  - Couleur primaire d'accentuation : Ambre doré `#FFC400` / Or eREA.
  - Textes : Blanc `#FFFFFF` (titres), Gris clair `#D4D4D8` (corps), Gris atténué `#71717A` (métadonnées).
  - Statuts : Vert émeraude `#10B981` (confirmé / live), Rouge amarante `#EF4444` (annulé / refusé), Bleu `#3B82F6` (en route).
- Formats tactiles adaptés à l'usage sur le terrain à Kinshasa : boutons d'action de hauteur minimale 48dp, contrastes forts pour lecture en plein soleil.

### 3. Résilience Réseau & Mode Hors-ligne Léger
- Les réseaux 3G/4G à Kinshasa peuvent être instables ou subir des micro-coupures.
- Tout appel réseau Supabase doit être encapsulé dans un `try/catch` avec timeout défensif (maximum 15 secondes).
- Afficher un bandeau non bloquant de reconnexion au lieu de bloquer l'écran complet.
- Mettre en cache local les données immuables (communes, types de services, profil pro).

### 4. Respect Strict de la Vie Privée (Location Fuzzing)
- Dans `apps/erea_client`, la position GPS exacte du client **ne doit jamais être exposée publiquement** aux pros avant qu'une réservation ne soit acceptée.
- Utiliser le mécanisme d'arrondi / fuzzing géographique pour la recherche de proximité.

### 5. Intégration Native WhatsApp
- Les communications directes Pro-Client s'effectuent via WhatsApp en RDC.
- Toujours formater le numéro au format international sans espace ni indicatif erroné (`+243...`).
- Utiliser l'URL scheme officiel : `whatsapp://send?phone=+243XXXXXXXXX&text=...` avec repli web en cas d'absence de l'application.

---

## Anti-Modèles à Proscrire Absolument

- ❌ **Pas de secrets d'administration dans le code Flutter** : Ne JAMAIS inclure `service_role_key` ou des clés secrètes d'API dans `pubspec.yaml`, `.env` client ou les classes Dart. Utiliser exclusivement la clé `anon` publique.
- ❌ **Pas de requêtes directes non sécurisées** : Ne jamais bypasser les politiques RLS en tentant de manipuler des tables financières directement depuis le client. Toute transaction de portefeuille doit passer par les fonctions RPC ou Edge Functions.
- ❌ **Pas de texte brut sans UTF-8** : Tous les fichiers `.dart` doivent être encodés en UTF-8 propre sans mojibake (attention aux accents français é, è, ê, à).
- ❌ **Pas de `setState()` dispersé** : Toute logique métier doit être isolée dans son Cubit/Bloc respectif, l'UI ne doit que refléter l'état (`BlocBuilder`, `BlocConsumer`).

---

## Commandes Utiles de Référence

```bash
# Vérification de l'analyse statique Dart
flutter analyze

# Lancement des tests unitaires et BLoC
flutter test

# Régénération des modèles générés (si build_runner utilisé)
dart run build_runner build --delete-conflicting-outputs

# Vérification des dépendances du monorepo
flutter pub get
```
