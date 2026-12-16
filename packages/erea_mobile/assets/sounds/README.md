# Sons eREA Mobile

Sons choisis sur **Pixabay** (licence de contenu Pixabay : usage commercial gratuit, sans attribution obligatoire), convertis en WAV 44,1 kHz · 16 bits · mono, silences de début et de fin retirés, crête normalisée à −1 dBFS. `countdown.wav` et `confirm.wav` restent des sons synthétisés (`scripts/generate_sounds.py`).

| Fichier(s) | Son Pixabay (auteur) |
|---|---|
| `new_request.wav` (3,2 s), `new_request_ring.wav` (complet) | Ringtone 030 (Universfield) |
| `accepted.wav` | New Notification 040 (Universfield) |
| `pro_arrived.wav` | Doorbell (u_edtmwfwu7c) |
| `notification.wav`, `order_update.wav` | New Notification 012 (Universfield) |
| `completed.wav`, `payment.wav` | Cash Register (Kaching) – Sound Effect (Modestas123123) |
| `cancelled.wav`, `expired.wav` | Error Notification 08 (Universfield) |
| `review.wav` | Sound Effect: Twinkle/Sparkle (ShidenBeatsMusic) |

Ne relancez pas `scripts/generate_sounds.py` sans retirer ces fichiers de sa liste : il les écraserait.

## Sons joués dans l'app (`EreaSound`)

| Fichier | Qui l'entend | Événement |
|---|---|---|
| `new_request.wav` | Pro | Nouvelle demande à accepter (début de la sonnerie) |
| `countdown.wav` | Pro, client | Dernières secondes d'une offre ou d'une recherche |
| `confirm.wav` | Client | Demande envoyée |
| `accepted.wav` | Client | Un professionnel a accepté |
| `pro_arrived.wav` | Client | Le professionnel est arrivé (sonnette) |
| `completed.wav` | Client, pro | Prestation terminée · compte validé |
| `cancelled.wav` | Client, pro | Commande annulée par l'autre partie |
| `expired.wav` | Client | Aucun professionnel n'a répondu |
| `payment.wav` | Pro | Recharge du wallet réussie |
| `review.wav` | Pro | Nouvel avis reçu |
| `notification.wav` | Client, pro | Autre information de compte |

Ils sont joués comme des notifications : volume des notifications, mode Ne pas déranger et interrupteur silencieux iOS respectés, et la musique en cours est seulement atténuée. Un même son n'est jamais rejoué dans les 4 s (temps réel, push et écran peuvent signaler le même événement).

## Sons des notifications push (app fermée, Android)

Chaque canal Android a son son, copié dans `apps/erea_{client,pro}/android/app/src/main/res/raw/` :

| Canal | Son | Événements |
|---|---|---|
| `erea_requests_v2` | `erea_new_request` | Nouvelle demande (pro) |
| `erea_arrivals_v2` | `erea_pro_arrived` | Pro arrivé (client) |
| `erea_order_updates_v2` | `erea_order_update` | Acceptation, fin, annulation |
| `erea_account_v2` | `erea_notification` | Avis, recharges, compte |

La fonction `send-push` choisit le canal et envoie la clé du son (`data.sound`). Sur iOS, le push garde le son système.

## Changer un son

Remplacez le fichier dans `assets/sounds/` et, pour les sons de canal, sa copie `erea_*.wav` dans `apps/erea_{client,pro}/android/app/src/main/res/raw/`. Android fige le son d'un canal à sa création : changer un son de canal impose de nouveaux identifiants (`_v3`…), dans `EreaNotificationChannel`, les `AndroidManifest.xml` et `send-push`, et d'ajouter les anciens à `EreaNotificationChannel.legacyIds`.

Le chemin d'asset est `packages/erea_mobile/assets/sounds/` : les sons appartiennent au package partagé, pas aux apps.
