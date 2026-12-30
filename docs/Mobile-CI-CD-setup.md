# GitHub Actions builds mobiles eREA

## Compiler les apps pour les stores

Le workflow **Build mobile store artifacts** se lance manuellement depuis l’onglet **Actions** du dépôt. Choisir `both` pour compiler Client et Pro sur Android et iOS, ou choisir une seule plateforme.

Il produit des artefacts signés prêts à être téléversés manuellement :

- Android : AAB (`.aab`) pour Google Play.
- iOS : IPA (`.ipa`) exporté pour App Store Connect.

Ce workflow ne publie rien sur les stores. Les artefacts restent disponibles 14 jours. Il ne produit pas d’APK.

Un build fait avec l’option `artifact` ne reçoit pas les mises à jour OTA. Pour publier une version qui les reçoit, utiliser **Mobile Beta and Store Release** : voir [Mises à jour OTA](Mises-a-jour-OTA.md). Ce chemin demande aussi le secret `SHOREBIRD_TOKEN`.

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

Les identifiants App Store Connect et le compte de service Google Play ne sont pas nécessaires pour compiler les artefacts avec les signatures déjà installées. Les secrets App Store Connect sont aussi nécessaires à l’initialisation des signatures iOS décrite ci-dessous et à un éventuel envoi aux stores.

### Initialiser les signatures iOS une seule fois

Le dépôt Match est privé et les builds utilisent une clé SSH en lecture seule. Pour le premier provisionnement, une deploy key SSH temporaire en écriture sera ajoutée au dépôt Match et son secret sera retiré après la réussite du workflow. Tu n’as pas à créer cette clé manuellement.

Ajoute également les secrets du dépôt `Divodav/eREA` suivants :

- `APP_STORE_KEY_ID` : identifiant de la Team API Key créée dans App Store Connect.
- `APP_STORE_ISSUER_ID` : Issuer ID affiché dans App Store Connect.
- `APP_STORE_KEY_CONTENT_BASE64` : contenu du fichier `.p8` encodé en Base64 sur une seule ligne.
- `MATCH_PASSWORD` : phrase secrète aléatoire choisie par toi et conservée dans ton gestionnaire de mots de passe.

Dans App Store Connect, sous **Users and Access → Integrations → App Store Connect API**, crée une **Team API Key** autorisée à gérer certificats et profils. La création d’une Team API Key requiert un compte Admin; Fastlane recommande une Team API Key pour l’accès aux API de provisioning. La clé privée `.p8` n’est téléchargeable qu’une seule fois : conserve-la en lieu sûr et ne la commets jamais dans Git. Le workflow manuel `Initialize iOS signing assets` utilisera cette clé et `MATCH_PASSWORD` pour créer les éléments App Store des deux bundle IDs et les chiffrer dans le dépôt Match.

Dans PowerShell, tu peux enregistrer le `.p8` directement comme secret Base64 sans afficher son contenu :

```powershell
$p8Path = "$env:USERPROFILE\Downloads\AuthKey_<KEY_ID>.p8"
[Convert]::ToBase64String([IO.File]::ReadAllBytes($p8Path)) | gh secret set APP_STORE_KEY_CONTENT_BASE64 --repo Divodav/eREA
```

Pour `MATCH_PASSWORD`, ouvre **GitHub → Divodav/eREA → Settings → Secrets and variables → Actions → New repository secret**. Saisis `MATCH_PASSWORD` dans le champ **Name**, puis une phrase aléatoire longue dans **Secret**. Enregistre-la aussi dans ton gestionnaire de mots de passe : Match en aura besoin pour chaque déchiffrement futur. Ne la modifie pas après l’initialisation, sinon les certificats déjà stockés ne pourront plus être déchiffrés.

## Configuration publique Firebase

Les fichiers Firebase des apps mobiles sont des configurations client publiques, nécessaires à la compilation. Ils ne doivent contenir aucun compte de service ni clé privée. La sécurité des données doit reposer sur les règles Firebase et les restrictions des API, pas sur le secret des valeurs de configuration.
