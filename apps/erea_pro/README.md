# eREA Pro — application Flutter 2.0

Application Android Pro basée sur `packages/erea_mobile` : identité/KYC, services et tarifs en CDF, salon, Live conditionné au wallet et GPS, offres, prestation, historique, wallet et recharge Flexpaie en CDF. La charte sombre avec accent jaune provient de `packages/erea_ui`.

Compilation DEV depuis ce dossier : `flutter pub get`, puis `flutter build apk --release --dart-define-from-file=../../.local/dev-public.json`. L’APK est signé par une clé DEV dédiée hors Git. Les recharges passent exclusivement par Edge Function : le serveur vérifie la référence, le montant, la devise et le résultat auprès de Flexpaie avant de créditer. Un essai de recharge réel peut déclencher un débit : la recette automatique ne le fait pas.

La réception immédiate des offres fonctionne en session et en service de localisation actif. Les notifications push en arrière-plan, Maps intégré et publication nécessitent les accès externes différés. Installation sur téléphone non encore vérifiée.
