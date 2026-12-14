# Sons eREA Mobile

Sons **synthétisés** par `scripts/generate_sounds.py` : timbres de cloche, de marimba et de carillon (synthèse additive, partiels inharmoniques), réverbération légère, limiteur doux. WAV 44,1 kHz · 16 bits · mono, sans droits d'auteur.

## Sons joués dans l'app (`EreaSound`)

| Fichier | Qui l'entend | Événement |
|---|---|---|
| `new_request.wav` | Pro | Nouvelle demande à accepter (marimba insistant, deux fois) |
| `countdown.wav` | Pro, client | Dernières secondes d'une offre ou d'une recherche |
| `confirm.wav` | Client | Demande envoyée |
| `accepted.wav` | Client | Un professionnel a accepté |
| `pro_arrived.wav` | Client | Le professionnel est arrivé (« ding-dong ») |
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
| `erea_requests` | `erea_new_request` | Nouvelle demande (pro) |
| `erea_arrivals` | `erea_pro_arrived` | Pro arrivé (client) |
| `erea_order_updates` | `erea_order_update` | Acceptation, fin, annulation |
| `erea_account` | `erea_notification` | Avis, recharges, compte |

La fonction `send-push` choisit le canal et envoie la clé du son (`data.sound`). Sur iOS, le push garde le son système.

## Régénérer

```powershell
python scripts/generate_sounds.py
```

Le chemin d'asset est `packages/erea_mobile/assets/sounds/` : les sons appartiennent au package partagé, pas aux apps.
