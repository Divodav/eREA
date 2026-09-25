# eREA

Monorepo des applications eREA : une marketplace de services de beauté, avec un premier lancement centré sur la coiffure masculine à Kinshasa.

## Arborescence

- `apps/erea_client` : application Flutter utilisée par les clients.
- `apps/erea_pro` : future application Flutter pour les professionnels.
- `apps/erea_admin` : future application Flutter pour l'administration.
- `packages/` : modules Flutter/Dart partagés entre les applications.
- `supabase/` : migrations SQL et Edge Functions du backend commun.
- `docs/CDC.md` : cahier des charges de référence.

## Démarrer l'application client

```powershell
cd apps/erea_client
flutter pub get
flutter run
```

Dans Android Studio, ouvrez directement le dossier `apps/erea_client`, puis choisissez un émulateur Android ou un téléphone connecté.

## Outils du monorepo

Depuis la racine :

```powershell
dart pub get
dart run melos list
```

L'application cliente consomme déjà `erea_models` (entités de domaine), `erea_ui` (thème eREA) et `erea_core` (constantes et utilitaires). Les autres packages seront enrichis progressivement, sans dupliquer la logique entre les futures applications.
