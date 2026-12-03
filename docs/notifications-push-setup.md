# Notifications système eREA

Client et Pro partagent le projet Firebase `erea-production`. Le déclencheur
Postgres des lignes `public.notifications` appelle `send-push`, qui envoie des
notifications Firebase Cloud Messaging v1 aux appareils enregistrés.

## Configuration du service d’envoi

La fonction `send-push` et ses secrets Edge Function
`EREA_PUSH_WEBHOOK_SECRET`, `FIREBASE_PROJECT_ID` et
`FIREBASE_SERVICE_ACCOUNT_JSON_B64` sont présents en production. Le 3 décembre
2026, les deux entrées Vault ont été vérifiées sans afficher leurs valeurs :
`erea_fcm_push_url` pointe vers la fonction et l’empreinte SHA-256 de
`erea_fcm_push_secret` correspond à celle de `EREA_PUSH_WEBHOOK_SECRET`.
Le déclencheur Postgres n’envoie rien si ces secrets sont absents ou différents.

Le projet doit garder `verify_jwt = false` pour `send-push` : le déclencheur
Postgres transmet le secret privé dans l’en-tête `x-erea-push-secret`, que la
fonction vérifie à temps constant.

Ne jamais copier les valeurs de ces secrets dans le code, Git ou les journaux.

## Configuration iOS requise

Dans Apple Developer, la capability **Push Notifications** est activée pour
`com.erea.client` et `com.erea.pro`. Firebase possède déjà les configurations
APNs de développement et de production pour les deux applications iOS, avec la
même clé APNs `.p8` de l’équipe Apple.

Le compte Apple Developer ne contient actuellement aucun certificat de
distribution ni profil de provisionnement App Store. Le workflow
`Initialize iOS signing assets` ne peut pas les générer tant que les secrets
GitHub `APP_STORE_KEY_ID`, `APP_STORE_ISSUER_ID`,
`APP_STORE_KEY_CONTENT_BASE64`, `MATCH_GIT_WRITE_PRIVATE_KEY` et `MATCH_PASSWORD`
ne sont pas configurés. Après leur configuration, le profil de distribution
doit contenir `aps-environment=production`. Les builds Debug utilisent
l’entitlement `development`, et les builds Profile/Release utilisent
`production`.

## Activation sur les appareils

Dans chaque app, ouvrir **Profil > Paramètres > Activer les notifications** et
autoriser les notifications du téléphone. Le jeton de l’appareil est alors
associé au compte connecté. Sur Android 13 et plus, l’autorisation système doit
être accordée. Sur iOS, elle doit être accordée et le projet Firebase doit
avoir la clé APNs configurée.
