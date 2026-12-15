import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;

/// Service audio centralisé eREA : un son par événement métier.
///
/// - Les sons vivent dans le package `erea_mobile` : ils sont embarqués sous
///   `packages/erea_mobile/assets/sounds/` (et non `assets/sounds/`).
/// - Ils sont joués comme des notifications : volume « notifications »,
///   mode Ne pas déranger et interrupteur silencieux iOS respectés, et la
///   musique de l'utilisateur est seulement atténuée, pas coupée.
/// - Un même son déclenché plusieurs fois de suite (temps réel, push,
///   changement d'écran) n'est joué qu'une fois.
/// - Silencieux en cas d'erreur : jamais d'exception.
class EreaAudioService {
  EreaAudioService._();

  static const _soundsPrefix = 'packages/erea_mobile/assets/sounds/';

  /// Fenêtre pendant laquelle un même son n'est pas rejoué.
  static const dedupeWindow = Duration(seconds: 4);

  static Future<AudioPlayer>? _main;
  static Future<AudioPlayer>? _tick;
  static final AudioCache _cache = AudioCache(prefix: _soundsPrefix);
  static final Map<EreaSound, DateTime> _lastPlayed = {};

  /// Désactivable (tests, préférences futures).
  static bool enabled = true;

  /// Sons effectivement lancés (tests).
  @visibleForTesting
  static final List<EreaSound> played = [];

  /// Dernière erreur de lecture (diagnostic et tests sur appareil).
  @visibleForTesting
  static Object? lastError;

  static AudioContext get _context => AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notificationEvent,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  static Future<AudioPlayer> _player({required bool tick}) =>
      tick ? (_tick ??= _createPlayer()) : (_main ??= _createPlayer());

  static Future<AudioPlayer> _createPlayer() async {
    final player = AudioPlayer()..audioCache = _cache;
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setAudioContext(_context);
    return player;
  }

  /// Joue un son eREA. Ne lève jamais d'exception.
  static Future<void> play(EreaSound sound) async {
    if (!enabled) return;
    final now = DateTime.now();
    final last = _lastPlayed[sound];
    if (last != null && now.difference(last) < dedupeWindow) return;
    _lastPlayed[sound] = now;
    played.add(sound);
    try {
      // Les tics du compte à rebours ont leur propre lecteur : ils ne
      // coupent jamais la sonnerie d'une nouvelle demande.
      final tick = sound == EreaSound.countdown;
      final AudioPlayer player;
      try {
        player = await _player(tick: tick);
      } catch (_) {
        // Lecteur non créé (plugin absent) : on retentera au prochain son.
        if (tick) {
          _tick = null;
        } else {
          _main = null;
        }
        rethrow;
      }
      await player.stop();
      await player.play(AssetSource(sound.filename));
    } catch (e) {
      lastError = e;
      // Silencieux : mode avion, fichier absent, plugin indisponible.
      debugPrint(
        '[EreaAudio] Impossible de jouer ${sound.filename}: ${e.runtimeType}',
      );
    }
  }

  /// Son associé à une notification eREA (ligne `notifications` ou push).
  ///
  /// [soundKey] : clé envoyée par le serveur dans les push (`data.sound`).
  /// Sinon, le titre posé par la base et la cible font foi.
  static EreaSound soundFor({String? soundKey, String? title, String? target}) {
    final byKey = EreaSound.fromKey(soundKey);
    if (byKey != null) return byKey;
    switch ((title ?? '').trim()) {
      case 'Nouvelle demande':
        return EreaSound.newOffer;
      case 'Prestataire trouvé':
        return EreaSound.offerAccepted;
      case 'Votre prestataire est arrivé':
        return EreaSound.proArrived;
      case 'Prestation terminée':
      case 'Compte validé':
        return EreaSound.completed;
      case 'Commande annulée':
        return EreaSound.cancelled;
      case 'Nouvel avis':
        return EreaSound.review;
      case 'Recharge réussie':
        return EreaSound.payment;
      case 'Vous êtes hors ligne':
        return EreaSound.expired;
    }
    switch (target) {
      case 'offer':
        return EreaSound.newOffer;
      case 'reviews':
        return EreaSound.review;
      case 'recharge':
        return EreaSound.payment;
      case 'presence':
        return EreaSound.expired;
    }
    return EreaSound.notification;
  }

  @visibleForTesting
  static void resetForTest() {
    _lastPlayed.clear();
    played.clear();
    lastError = null;
  }

  /// Libère les ressources audio.
  static Future<void> dispose() async {
    for (final player in [_main, _tick]) {
      try {
        await (await player)?.dispose();
      } catch (error) {
        debugPrint('[EreaAudio] Player disposal failed: ${error.runtimeType}');
      }
    }
    _main = null;
    _tick = null;
  }
}

/// Catalogue des sons eREA (générés par `scripts/generate_sounds.py`).
enum EreaSound {
  /// Client : demande envoyée → souffle montant puis « ping ».
  orderConfirmed('confirm.wav', 'confirm'),

  /// Pro : nouvelle demande → motif de marimba insistant, joué deux fois.
  newOffer('new_request.wav', 'new_request'),

  /// Client : un pro a accepté → arpège de carillon lumineux.
  offerAccepted('accepted.wav', 'accepted'),

  /// Client : le pro est arrivé → « ding-dong » de sonnette.
  proArrived('pro_arrived.wav', 'pro_arrived'),

  /// Compte à rebours < 10 s → tic de bois sec.
  countdown('countdown.wav', 'countdown'),

  /// Recherche expirée → trois notes descendantes discrètes.
  expired('expired.wav', 'expired'),

  /// Commande annulée → deux notes douces descendantes.
  cancelled('cancelled.wav', 'cancelled'),

  /// Prestation terminée / compte validé → accord qui s'épanouit.
  completed('completed.wav', 'completed'),

  /// Recharge réussie → pièces qui tintent.
  payment('payment.wav', 'payment'),

  /// Nouvel avis → scintillement ascendant.
  review('review.wav', 'review'),

  /// Information de compte → « pop » doux à deux notes.
  notification('notification.wav', 'notification');

  const EreaSound(this.filename, this.key);
  final String filename;

  /// Clé partagée avec le serveur (`send-push`, champ `data.sound`).
  final String key;

  static EreaSound? fromKey(String? key) {
    if (key == null || key.isEmpty) return null;
    // Mise hors ligne automatique : même son qu'une recherche expirée.
    if (key == 'offline') return expired;
    for (final sound in values) {
      if (sound.key == key) return sound;
    }
    return null;
  }
}
