# eREA Client — application Flutter 2.0

Application Android Client basée sur `packages/erea_mobile`. La charte jaune, noir et blanc provient de `packages/erea_ui`. Les prix sont calculés et figés côté Supabase DEV. Le Client règle le Pro en espèces ; aucun paiement en ligne Client n’est affiché.

Compilation DEV depuis ce dossier : `flutter pub get`, puis `flutter build apk --release --dart-define-from-file=../../.local/dev-public.json`. L’APK est signé par la clé DEV locale, conservée hors Git. L’application exige une clé Supabase publique, jamais `service_role`.

Parcours opérationnel en salon vérifié par la recette API. Le trajet à domicile requiert encore la clé Google Routes serveur. La carte intégrée attend la clé Maps Android ; en attendant, l’adresse/position manuelle et le lien Maps sont affichés explicitement. Les notifications sont dans l’application ; le push et l’OTP téléphone attendent leurs fournisseurs. Installation sur téléphone non encore vérifiée.
