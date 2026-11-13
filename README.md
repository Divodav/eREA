# eREA 1.0.0 — reconstruction

Ce dépôt contient deux applications Flutter (`apps/erea_client`, `apps/erea_pro`), le module React (`apps/erea_admin`), le package mobile partagé (`packages/erea_mobile`) et la charte conservée (`packages/erea_ui`). La reconstruction suit intégralement `docs/CDC.md`, `docs/Parcours.md` et `docs/Ecrans.md`.

Le backend canonique se trouve dans `supabase/schema/`. Le projet DEV est **eREA - Dev** (`uxqrnhyvynjsrggkaldl`) ; le projet PROD est **eREA Prod** (`jlhxekawyooctjoigbbe`). La liaison locale Supabase doit rester sur DEV pour les commandes de développement. Les builds release mobiles doivent recevoir `.local/prod-public.json`, qui cible PROD ; ne jamais utiliser `dev-public.json` pour publier. `scripts/rebuild-dev.ps1 -Verify` vérifie la définition SQL et les contrats avec rollback ; `-Apply` détruit et redéploie DEV après vérification d’identité et sauvegarde. Les sources et données précédentes sont récupérables dans `.rebuild-backup/` (hors Git). Les 8 Edge Functions sont dans `supabase/functions/`.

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

Les bundles AAB pour Google Play ciblent PROD et injectent la configuration publique depuis `.local/prod-public.json` :

```powershell
cd apps/erea_client
flutter build appbundle --release --dart-define-from-file=../../.local/prod-public.json
cd ../erea_pro
flutter build appbundle --release --dart-define-from-file=../../.local/prod-public.json
cd ../..
```

Le build release exige la configuration Supabase PROD, un keystore d'upload et une clé Maps Android dédiée par application. Ces clés sont lues depuis les fichiers locaux `android/key.properties`, ignorés par Git ; les keystores DEV sont refusés. Après activation de Play App Signing, ajouter l'empreinte SHA-1 du certificat de signature Play aux restrictions Maps et à chaque application Android Firebase.

Le fichier `.local/dev-admin-access.txt` contient l’accès privé à Admin DEV avec TOTP. Il n’est pas livré dans les archives ni dans Git. Les comptes de recette sont dans `.local/qa-accounts.json` et les résultats dans `deliverables/recette-api.json`.

`docs/REFONTE_EXECUTION.md` et `docs/COUVERTURE_ECRANS.md` détaillent la recette et les dépendances. Les secrets Routes, FCM et Flexpaie sont configurés sur Supabase PROD ; FCM est activé dans `.local/prod-public.json`. Le téléversement APNs pour les deux applications iOS et les empreintes Play App Signing restent à confirmer dans les consoles. Les scripts de recette ne déclenchent pas de paiement Flexpaie réel.
