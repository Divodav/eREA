import 'package:flutter/foundation.dart' show debugPrint;
import 'package:audioplayers/audioplayers.dart';

/// Service audio centralisé eREA.
/// Gère la lecture des sons de notifications à chaque événement métier.
/// Silencieux en cas d'erreur (mode silencieux, fichier absent, etc.).
class EreaAudioService {
  EreaAudioService._();

  static final AudioPlayer _player = AudioPlayer();

  /// Joue un son eREA. Ne lève jamais d'exception.
  static Future<void> play(EreaSound sound) async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/${sound.filename}'));
    } catch (e) {
      // Silencieux : mode avion, fichier absent, mode silencieux système.
      debugPrint(
        '[EreaAudio] Impossible de jouer ${sound.filename}: ${e.runtimeType}',
      );
    }
  }

  /// Libère les ressources du lecteur audio.
  static Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (error) {
      debugPrint('[EreaAudio] Player disposal failed: ${error.runtimeType}');
    }
  }
}

/// Catalogue des sons de l'application eREA.
enum EreaSound {
  /// Client confirme une commande → deux notes ascendantes (C5→E5).
  orderConfirmed('confirm.wav'),

  /// Pro reçoit une nouvelle offre → double pulse A5 urgent.
  newOffer('new_offer.wav'),

  /// Pro accepte la commande → arpège C5-E5-G5 côté client.
  offerAccepted('accepted.wav'),

  /// Compte à rebours < 10 secondes → tick sec haute fréquence.
  countdown('countdown.wav'),

  /// Commande expirée → notes descendantes E5→C4.
  expired('expired.wav'),

  /// Prestation terminée → fanfare courte C5-E5-G5-C6.
  completed('completed.wav');

  const EreaSound(this.filename);
  final String filename;
}
