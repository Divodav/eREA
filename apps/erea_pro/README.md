# eREA Pro — application Flutter 2.0

Application Android Pro basée sur `packages/erea_mobile` : identité/KYC, services et tarifs en CDF, salon, disponibilité et GPS, offres, prestations et historique. La charte sombre avec accent jaune provient de `packages/erea_ui`. La gestion du compte de règlement et les opérations Mobile Money sont réservées à l’espace web sécurisé eREA Pro, séparé de l’application mobile.

Compilation DEV depuis ce dossier : `flutter pub get`, puis `flutter build apk --release --dart-define-from-file=../../.local/dev-public.json`. L’APK est signé par une clé DEV dédiée hors Git. L’espace web utilise exclusivement les Edge Functions `process-recharge` et `reconcile-recharge`; le serveur vérifie la référence, le montant, la devise et le résultat auprès de Flexpaie avant de créditer. Une recharge réelle peut déclencher un débit.

La réception immédiate des offres fonctionne en session et en service de localisation actif. Les notifications push en arrière-plan, Maps intégré et publication nécessitent les accès externes différés. Installation sur téléphone non encore vérifiée.
