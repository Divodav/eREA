# eREA Client — application Flutter 1.0.0

Application Android Client basée sur `packages/erea_mobile`. La charte jaune, noir et blanc provient de `packages/erea_ui`. Les prix sont calculés et figés côté Supabase DEV. Le Client règle le Pro en espèces ; aucun paiement en ligne Client n’est affiché.

Compilation DEV depuis ce dossier : `flutter pub get`, puis `flutter build apk --release --dart-define-from-file=../../.local/dev-public.json`. L’APK est signé par la clé DEV locale, conservée hors Git. L’application exige une clé Supabase publique, jamais `service_role`.

Parcours opérationnel en salon vérifié par la recette API. Les builds PROD utilisent `.local/prod-public.json`, un keystore d'upload et une clé Maps dédiée dans `android/key.properties`. La clé Routes serveur et les secrets push sont configurés sur Supabase PROD. FCM est activé dans la configuration PROD ; la clé APNs doit encore être confirmée dans Firebase pour iOS.
