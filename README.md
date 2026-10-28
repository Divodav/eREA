# eREA 1.0.0 — reconstruction

Ce dépôt contient deux applications Flutter (`apps/erea_client`, `apps/erea_pro`), le module React (`apps/erea_admin`), le package mobile partagé (`packages/erea_mobile`) et la charte conservée (`packages/erea_ui`). La reconstruction suit intégralement `docs/CDC.md`, `docs/Parcours.md` et `docs/Ecrans.md`.

Le backend canonique se trouve dans `supabase/schema/`. Le projet lié est exclusivement **REA DEV** (`utwfnobtrmwrdhfglpis`). Les builds release mobiles doivent recevoir `.local/prod-public.json`, qui cible le projet Supabase PROD ; ne jamais utiliser `dev-public.json` pour publier. `scripts/rebuild-dev.ps1 -Verify` vérifie la définition SQL et les contrats avec rollback ; `-Apply` détruit et redéploie DEV après vérification d’identité et sauvegarde. Les sources et données précédentes sont récupérables dans `.rebuild-backup/` (hors Git). Les 8 Edge Functions sont dans `supabase/functions/`.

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

Le build release échoue si la configuration Supabase PROD ou le keystore de publication manque. Si Maps est activé, il exige aussi la clé Android Maps de production. Le contrôle des APK inspecte les bibliothèques compilées sans afficher la clé. Les builds Android exigent un keystore upload de production configuré dans `key.properties` ; les keystores DEV sont refusés.

Le fichier `.local/dev-admin-access.txt` contient l’accès privé à Admin DEV avec TOTP. Il n’est pas livré dans les archives ni dans Git. Les comptes de recette sont dans `.local/qa-accounts.json` et les résultats dans `deliverables/recette-api.json`.

`docs/REFONTE_EXECUTION.md` et `docs/COUVERTURE_ECRANS.md` détaillent la recette et les dépendances. L’accès Maps/Routes de production et Firebase/push restent à configurer. Le paiement réel Flexpaie n’est jamais déclenché par les scripts de recette.
