# Sons eREA Mobile

Sons synthétiques **générés automatiquement** via Python (ondes sinusoïdales + enveloppe ADSR).  
Format WAV 44100 Hz · 16 bits · Mono — aucun droit d'auteur.

## Fichiers présents

| Fichier | Taille | Déclencheur | Description |
|---|---|---|---|
| `confirm.wav` | ~41 Ko | Client confirme | Deux notes ascendantes (C5 → E5) |
| `new_offer.wav` | ~30 Ko | Pro reçoit offre | Double pulse A5 urgent |
| `accepted.wav` | ~48 Ko | Pro accepte (client) | Arpège C5-E5-G5 |
| `countdown.wav` | ~6 Ko | Rebours < 10 s | Tick sec haute fréquence (A6) |
| `expired.wav` | ~47 Ko | Commande expirée | Notes descendantes E5 → C4 |
| `completed.wav` | ~62 Ko | Prestation terminée | Fanfare C5-E5-G5-C6 |

## Régénérer les sons

```powershell
python "C:\Users\kango\.gemini\antigravity\brain\7572c5b2-6876-46c0-8e8b-ce16b33e1619\scratch\gen_sounds.py"
```

## Remplacer par des sons custom

Déposez vos fichiers WAV (ou MP3) dans ce dossier et mettez à jour `lib/src/core/audio_service.dart` :

```dart
enum EreaSound {
  orderConfirmed('confirm.wav'),  // ← changer l'extension si MP3
  ...
}
```

L'app est silencieuse en cas d'erreur — jamais de crash.
