# GitHub Actions builds mobiles eREA

## Compiler les apps pour les stores

Le workflow **Build mobile store artifacts** se lance manuellement depuis l’onglet **Actions** du dépôt. Choisir `both` pour compiler Client et Pro sur Android et iOS, ou choisir une seule plateforme.

Il produit des artefacts signés prêts à être téléversés manuellement :

- Android : AAB (`.aab`) pour Google Play.
- iOS : IPA (`.ipa`) exporté pour App Store Connect.

Ce workflow ne publie rien sur les stores. Les artefacts restent disponibles 14 jours. Il ne produit pas d’APK.

## Secrets GitHub requis pour compiler

Les secrets doivent être définis dans **Settings → Secrets and variables → Actions → Repository secrets**. Les valeurs ne doivent jamais être ajoutées au dépôt.

### Android

- `EREA_PROD_PUBLIC_JSON_BASE64`
- `EREA_GOOGLE_MAPS_ANDROID_KEY`
- `EREA_CLIENT_ANDROID_KEYSTORE_BASE64`
- `EREA_CLIENT_ANDROID_STORE_PASSWORD`
- `EREA_CLIENT_ANDROID_KEY_ALIAS`
- `EREA_CLIENT_ANDROID_KEY_PASSWORD`
- `EREA_PRO_ANDROID_KEYSTORE_BASE64`
- `EREA_PRO_ANDROID_STORE_PASSWORD`
- `EREA_PRO_ANDROID_KEY_ALIAS`
- `EREA_PRO_ANDROID_KEY_PASSWORD`

Vérifier que chaque secret est bien enregistré dans les secrets du dépôt avant de lancer le build Android.

### iOS

- `APPLE_TEAM_ID`
- `EREA_PROD_PUBLIC_JSON_BASE64`
- `EREA_GOOGLE_MAPS_IOS_KEY`
- `MATCH_GIT_URL`
- `MATCH_GIT_PRIVATE_KEY`
- `MATCH_PASSWORD`

`MATCH_GIT_PRIVATE_KEY` est la clé privée d’une deploy key en lecture seule attachée au dépôt **privé** Fastlane Match. `MATCH_PASSWORD` est la phrase secrète qui déchiffre les certificats et profils. Le dépôt Match doit déjà contenir le certificat Apple Distribution et les profils App Store pour `com.erea.client` et `com.erea.pro`. Le workflow de build lit ces fichiers sans les modifier.

Les identifiants App Store Connect et le compte de service Google Play ne sont pas nécessaires pour produire les artefacts. Ils ne seront requis que pour un éventuel workflow d’envoi aux stores.

## Configuration publique Firebase

Les fichiers Firebase des apps mobiles sont des configurations client publiques, nécessaires à la compilation. Ils ne doivent contenir aucun compte de service ni clé privée. La sécurité des données doit reposer sur les règles Firebase et les restrictions des API, pas sur le secret des valeurs de configuration.
