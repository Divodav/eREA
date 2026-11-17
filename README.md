# eREA 1.0.0 — reconstruction

Ce dépôt contient deux applications Flutter (`apps/erea_client`, `apps/erea_pro`), le module React (`apps/erea_admin`), le package mobile partagé (`packages/erea_mobile`) et la charte conservée (`packages/erea_ui`). La reconstruction suit intégralement `docs/CDC.md`, `docs/Parcours.md` et `docs/Ecrans.md`.

Le backend canonique se trouve dans `supabase/schema/`. Le projet lié est exclusivement **REA DEV** (`utwfnobtrmwrdhfglpis`). Les builds release mobiles doivent recevoir `.local/prod-public.json`, qui cible le projet Supabase PROD ; ne jamais utiliser `dev-public.json` pour publier. `scripts/rebuild-dev.ps1 -Verify` vérifie la définition SQL et les contrats avec rollback ; `-Apply` détruit et redéploie DEV après vérification d’identité et sauvegarde. Les sources et données précédentes sont récupérables dans `.rebuild-backup/` (hors Git). Les Edge Functions sont dans `supabase/functions/`.

## Développement et contrôle

```powershell
cd packages/erea_mobile
flutter pub get
flutter analyze
flutter test
cd ../../apps/erea_admin
npm ci
npm test
npm exec vite build -- --mode development
```

Les APK release ciblent PROD et injectent la configuration publique depuis `.local/prod-public.json` :

```powershell
cd apps/erea_client
flutter build apk --release --dart-define-from-file=../../.local/prod-public.json
cd ../erea_pro
flutter build apk --release --dart-define-from-file=../../.local/prod-public.json
cd ../..
python scripts/check-apk-config.py apps/erea_client/build/app/outputs/flutter-apk/app-release.apk apps/erea_pro/build/app/outputs/flutter-apk/app-release.apk
```

Pour un build local avec Google Maps Android, le script `.local/build-client.ps1` récupère la clé restreinte depuis le projet GCP `erea-512215` et l’injecte uniquement dans l’environnement du processus, sans l’écrire dans le dépôt :

```powershell
.\.local\build-client.ps1 -Mode debug
# ou -Mode release
```

En CI, fournir `EREA_GOOGLE_MAPS_ANDROID_KEY` comme secret de build. Ne jamais committer la clé. Le build release échoue si la configuration Supabase PROD, le keystore ou la clé Maps Android manquent.

Pour iOS, la clé est lue depuis `apps/erea_client/ios/Flutter/Secrets.xcconfig` (fichier ignoré par Git) et injectée dans `Info.plist` via `GOOGLE_MAPS_API_KEY`. Le fichier `GoogleMapsApiKey` est initialisé dans `AppDelegate`. En CI, générer ce fichier depuis le secret avant `flutter build ipa`. Le flag Dart `GOOGLE_MAPS_IOS_ENABLED` doit être activé uniquement lorsque cette clé est présente.

Les API Google Maps, Routes et Geocoding sont déjà activées et facturées dans le projet GCP `erea-512215` ; `erea-production` n’est pas le projet cartographique. Le contrôle des APK inspecte les bibliothèques compilées sans afficher la clé.

Le fichier `.local/dev-admin-access.txt` contient l’accès privé à Admin DEV avec TOTP. Il n’est pas livré dans les archives ni dans Git. Les comptes de recette sont dans `.local/qa-accounts.json` et les résultats dans `deliverables/recette-api.json`.

`docs/REFONTE_EXECUTION.md` et `docs/COUVERTURE_ECRANS.md` détaillent la recette et les dépendances. Les clés Maps/Routes sont disponibles dans `erea-512215` ; leur injection dans les builds reste à la charge des secrets CI. Le paiement réel Flexpaie n’est jamais déclenché par les scripts de recette.
