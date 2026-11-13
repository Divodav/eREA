# eREA Pro — application Flutter 1.0.0

Application Android Pro basée sur `packages/erea_mobile` : identité/KYC, services et tarifs, salon, Live conditionné au wallet et GPS, offres, prestation, historique, wallet USD/CDF et recharge Flexpaie. La charte sombre avec accent jaune provient de `packages/erea_ui`.

Compilation DEV depuis ce dossier : `flutter pub get`, puis `flutter build apk --release --dart-define-from-file=../../.local/dev-public.json`. L’APK est signé par une clé DEV dédiée hors Git. Les recharges passent exclusivement par Edge Function : le serveur vérifie la référence, le montant, la devise et le résultat auprès de Flexpaie avant de créditer. Un essai de recharge réel peut déclencher un débit : la recette automatique ne le fait pas.

La réception immédiate des offres fonctionne en session et en service de localisation actif. Les builds PROD utilisent `.local/prod-public.json`, un keystore d'upload et une clé Maps dédiée dans `android/key.properties`. FCM et les identifiants Flexpaie PROD sont configurés côté Supabase. La clé APNs doit encore être confirmée dans Firebase pour iOS ; un paiement réel doit être contrôlé avant publication.
