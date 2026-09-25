# REA Client — Application Mobile Flutter

> **Le bon pro. Au bon endroit. Au bon moment.**

Application mobile de mise en relation entre clients et prestataires de beauté (coiffure homme/femme, onglerie).

---

## 🚀 Démarrage rapide

### 1. Installer Flutter (sans droits admin)

```powershell
# PowerShell — dossier utilisateur
Invoke-WebRequest `
  -Uri "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip" `
  -OutFile "$env:USERPROFILE\flutter.zip"
Expand-Archive "$env:USERPROFILE\flutter.zip" "$env:USERPROFILE" -Force
[Environment]::SetEnvironmentVariable("PATH", "$env:PATH;$env:USERPROFILE\flutter\bin", "User")
```

### 2. Créer le projet et installer les dépendances

```powershell
cd "C:\Users\kango\Documents\Mes\REA\rea_client"
flutter create . --project-name rea_client --org com.rea
flutter pub get
```

### 3. Configurer les clés API

Renseigner dans [`lib/core/constants/app_constants.dart`](lib/core/constants/app_constants.dart) :

```dart
static const String supabaseUrl      = 'https://XXXX.supabase.co';
static const String supabaseAnonKey  = 'eyJhbGciO...';
static const String googleMapsApiKey = 'AIzaSy...';
static const String flexpaieMerchantCode = 'VOTRE_CODE';
```

### 4. Activer Supabase

Dans [`lib/main.dart`](lib/main.dart), décommenter le bloc `Supabase.initialize(...)`.

### 5. Configurer Google Maps (Android)

Dans `android/app/src/main/AndroidManifest.xml`, dans `<application>` :
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="VOTRE_CLE_MAPS"/>
```

### 6. Installer les polices

Télécharger depuis Google Fonts et placer dans `assets/fonts/` :
- **Montserrat** : Regular, Medium (500), SemiBold (600), Bold (700)
- **Inter** : Regular, Medium (500), SemiBold (600), Bold (700)

### 7. Initialiser Supabase

```powershell
# Installer Supabase CLI
npm install -g supabase

# Créer les tables
supabase db push --db-url "postgresql://postgres:[PASSWORD]@db.[REF].supabase.co:5432/postgres" < supabase/schema.sql

# Déployer la Edge Function Flexpaie
supabase functions deploy flexpaie-pay

# Configurer les secrets
supabase secrets set FLEXPAIE_SECRET_KEY="votre_cle_secrete"
supabase secrets set FLEXPAIE_API_URL="https://api.flexpaie.com/v1"
```

### 8. Lancer l'app

```powershell
flutter run
```

---

## 🏗 Architecture

```
lib/
├── core/
│   ├── constants/      # AppConstants (clés API)
│   ├── theme/          # ReaColors, ReaTextStyles, ReaTheme
│   ├── router/         # AppRouter (go_router)
│   ├── services/       # LocationService
│   ├── di/             # Injection de dépendances (get_it)
│   ├── utils/          # Extensions, GeoUtils
│   └── widgets/        # Widgets réutilisables
│
├── domain/
│   ├── entities/       # Modèles métier purs (Dart)
│   ├── repositories/   # Interfaces (PaymentRepository...)
│   └── usecases/       # À implémenter
│
├── data/
│   └── services/       # FlexpaieService (appelle Edge Function)
│
└── presentation/
    ├── auth/           # Splash, Onboarding, Login, Register, OTP
    ├── home/           # Page d'accueil + HomeCubit
    ├── search/         # Recherche + Filtres + SearchCubit
    ├── provider_profile/ # Profil prestataire (4 onglets)
    ├── booking/        # Tunnel réservation (6 étapes)
    ├── payment/        # WebView Flexpaie
    ├── bookings/       # Mes réservations (3 onglets)
    ├── favorites/      # Mes favoris
    ├── profile/        # Profil client
    └── shell/          # Bottom Navigation Bar
```

## 🎨 Design System

| Token | Valeur |
|-------|--------|
| Jaune REA | `#FFC400` |
| Noir | `#111111` |
| Anthracite | `#292929` |
| Gris clair | `#F5F5F5` |
| Titre | Montserrat Bold/SemiBold |
| Interface | Inter Regular/Medium |

## 💳 Paiement Flexpaie

L'intégration suit une architecture sécurisée :

```
Flutter App → Supabase Edge Function → API Flexpaie
                 (clé secrète ici)
```

Le fichier `supabase/functions/flexpaie-pay/index.ts` est le backend.

## 🗃 Base de données

Le schéma complet est dans [`supabase/schema.sql`](supabase/schema.sql).

Tables principales :
- `profiles` — Clients
- `providers` — Prestataires (avec PostGIS pour géolocalisation)
- `categories` — Coiffure homme, Coiffure femme, Onglerie
- `services` — Prestations proposées
- `bookings` — Réservations
- `transactions` — Paiements Flexpaie
- `reviews` — Avis
- `favorites` — Favoris clients

## 📱 Phases MVP réalisées

| Phase | Statut |
|-------|--------|
| 1 — Fondations (thème, router, DI) | ✅ |
| 2 — Auth (splash, onboarding, login, register, OTP) | ✅ |
| 3 — Accueil + Géolocalisation | ✅ |
| 4 — Recherche + Filtres | ✅ |
| 5 — Profil prestataire (4 onglets) | ✅ |
| 6 — Tunnel réservation (6 étapes) | ✅ |
| 7 — Paiement Flexpaie | ✅ (nécessite clés) |
| 8 — Mes réservations | ✅ |
| 9 — Évaluation | ✅ |
| 10 — Favoris | ✅ |
| 11 — Profil client | ✅ |
| 12 — Messagerie Realtime | 🔜 |
