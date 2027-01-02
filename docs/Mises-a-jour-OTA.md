# Mises à jour OTA (sans nouveau build)

Une mise à jour OTA envoie un changement directement aux téléphones qui ont déjà eREA Client ou eREA Pro. Elle ne passe ni par Google Play ni par l'App Store. L'outil est [Shorebird](https://docs.shorebird.dev/).

## Envoyer un changement

1. Mettre le changement sur la branche `main`.
2. Dans GitHub, ouvrir **Actions → Mise à jour OTA (sans nouveau build) → Run workflow**.
3. Choisir l'app (`client et pro`, `client` ou `pro`) et les téléphones (`android et ios`, `android` ou `ios`).
4. Laisser `latest` pour viser la dernière version publiée, puis lancer.

Le workflow lance les tests, construit la mise à jour, puis l'envoie. La case **Vérifier seulement** fait tout sauf l'envoi.

Sur le téléphone, l'app télécharge la mise à jour en arrière-plan quand on l'ouvre. Le changement apparaît à l'ouverture suivante, après une fermeture complète de l'app.

Pour savoir ce qu'un téléphone a reçu, regarder tout en bas de **Paramètres** : la ligne « Mise à jour 1 » est dans `settings_page.dart`, et il faut augmenter son numéro à chaque envoi OTA.

## Ce qui passe en OTA, et ce qui demande un build

| Passe en OTA | Demande un nouveau build |
|---|---|
| Écrans, textes, couleurs, tailles, animations | Icône de l'app et écran natif de démarrage |
| Logique écrite en Dart, corrections de bugs | Autorisations (caméra, position, notifications…) |
| Images et sons déclarés dans `pubspec.yaml` | Nouvelle police ou nouvelle graisse de police |
| Paquet Dart sans code natif | Paquet avec code natif, SDK Firebase ou Maps |
| | Changement de version de Flutter |
| | Fichiers des dossiers `android/` et `ios/` |

En cas de doute, lancer d'abord le workflow avec **Vérifier seulement**. Sur Android, un changement natif bloque l'envoi. Sur iOS, il peut ne donner qu'un avertissement : c'est pourquoi le workflow passe toujours Android en premier quand les deux sont choisis.

Sur iOS, l'avertissement « Your app contains native changes » apparaît même sans changement natif : deux compilations rangent le SDK Google Maps (fonctions `GMS…`) un peu différemment. Il est sans effet tant que rien n'a bougé dans `ios/` ni dans les paquets natifs.

## Versions

- Une mise à jour OTA vise **une version précise**, par exemple `1.0.2+525600`. Les téléphones restés sur une version plus ancienne ne la reçoivent pas.
- Pour viser une version plus ancienne, choisir une seule app et écrire son numéro complet. La liste est dans la [console Shorebird](https://console.shorebird.dev/).
- Seules les apps publiées par **Mobile Beta and Store Release** (ou par **Build mobile store artifacts** avec `testflight`) reçoivent les mises à jour OTA. Un AAB ou un IPA compilé autrement n'en recevra jamais.
- Android et iOS partagent le même numéro de build depuis la mise en place de l'OTA.

## Revenir en arrière

Dans la console Shorebird, ouvrir l'app, la version, puis le patch, et choisir **Rollback**. Les téléphones reviennent au patch précédent, ou à la version du store, à leur prochaine vérification.

## Règles des stores

- **Apple** (règle 2.5.2 et contrat développeur, 3.3.1 B) : du code interprété peut être téléchargé s'il ne change pas l'objet principal de l'app et ne contourne pas la sécurité du système.
- **Google Play** (Device and Network Abuse) : une app ne peut pas se remplacer elle-même ni télécharger de code exécutable hors de Google Play, sauf du code exécuté dans une machine virtuelle ou un interpréteur. Shorebird affirme que son fonctionnement entre dans cette exception.
- En pratique, l'OTA sert aux corrections et aux améliorations d'écrans existants. Une grande nouveauté, un nouveau service ou un changement de paiement passe par un vrai build et par l'examen des stores.

## Confidentialité

L'app envoie à Shorebird un identifiant d'installation anonyme et, en cas d'échec d'une mise à jour, un court message d'erreur. Avant la mise en production, ajouter ces deux points aux déclarations des stores ([détail chez Shorebird](https://docs.shorebird.dev/system/store-privacy-declarations/)) :

- **Google Play, Sécurité des données :** « Identifiants de l'appareil » et « Journaux de plantage », non partagés.
- **App Store, Confidentialité :** « Identifiant de l'appareil » et « Données de plantage », non liés à l'identité, pas de suivi.

## Forfait

Le forfait gratuit (Hobby) couvre 5 000 mises à jour installées par mois et 5 apps. Une mise à jour reçue par un téléphone compte pour une. Il n'y a pas de facturation au-delà : les mises à jour semblent alors cesser de s'installer jusqu'au mois suivant, sauf passage au forfait Pro (20 USD par mois, 25 000 installations). Les apps, elles, continuent de fonctionner.

Le forfait gratuit garde toujours les 3 dernières versions de chaque app. Une version plus ancienne est supprimée, et ne reçoit plus d'OTA, si aucun téléphone ne l'a utilisée depuis 30 jours.

Tarifs lus le 30 décembre 2026 sur la [page des prix](https://shorebird.dev/pricing).

## Réglages techniques

- `apps/erea_client/shorebird.yaml` et `apps/erea_pro/shorebird.yaml` contiennent l'identifiant Shorebird de chaque app. Il n'est pas secret.
- Le secret GitHub `SHOREBIRD_TOKEN` contient la clé d'un compte de service Shorebird. Elle ne doit jamais être écrite dans le dépôt, qui est public.
- La version de Flutter (`3.50.4`) figure dans les quatre workflows `mobile-*.yml` et dans les deux `shorebird.yaml` : les changer ensemble, puis publier un nouveau build.
- `mobile-release.yml` et `mobile-ota.yml` utilisent la même image `macos-26` : une mise à jour iOS doit être construite avec le même Xcode que la version publiée. Les changer ensemble aussi, puis publier un nouveau build.
