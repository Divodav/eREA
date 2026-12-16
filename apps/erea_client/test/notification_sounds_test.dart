import 'dart:async';
import 'dart:io';

import 'package:erea_mobile/src/core/audio_service.dart';
import 'package:erea_mobile/src/core/external_navigation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Racine du monorepo (les tests tournent depuis `apps/erea_client`).
Directory get _repo => Directory.current.parent.parent;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('son de chaque événement', () {
    test('titres posés par la base', () {
      expect(
        EreaAudioService.soundFor(title: 'Nouvelle demande', target: 'offer'),
        EreaSound.newOffer,
      );
      expect(
        EreaAudioService.soundFor(title: 'Prestataire trouvé'),
        EreaSound.offerAccepted,
      );
      expect(
        EreaAudioService.soundFor(title: 'Votre prestataire est arrivé'),
        EreaSound.proArrived,
      );
      expect(
        EreaAudioService.soundFor(title: 'Prestation terminée'),
        EreaSound.completed,
      );
      expect(
        EreaAudioService.soundFor(title: 'Commande annulée'),
        EreaSound.cancelled,
      );
      expect(EreaAudioService.soundFor(title: 'Nouvel avis'), EreaSound.review);
      expect(
        EreaAudioService.soundFor(title: 'Recharge réussie'),
        EreaSound.payment,
      );
      expect(
        EreaAudioService.soundFor(title: 'Compte suspendu', target: 'profile'),
        EreaSound.notification,
      );
    });

    test('la clé envoyée par send-push prime sur le titre', () {
      expect(
        EreaAudioService.soundFor(soundKey: 'pro_arrived', title: 'x'),
        EreaSound.proArrived,
      );
      expect(
        EreaAudioService.soundFor(soundKey: 'inconnu', target: 'offer'),
        EreaSound.newOffer,
      );
    });
  });

  test('chaque événement important a son canal Android', () {
    expect(
      EreaNotificationChannel.forSound(EreaSound.newOffer).id,
      'erea_requests_v2',
    );
    expect(
      EreaNotificationChannel.forSound(EreaSound.proArrived).id,
      'erea_arrivals_v2',
    );
    expect(
      EreaNotificationChannel.forSound(EreaSound.offerAccepted).id,
      'erea_order_updates_v2',
    );
    expect(
      EreaNotificationChannel.forSound(EreaSound.review).id,
      'erea_account_v2',
    );
  });

  test('tous les fichiers son existent (assets et canaux Android)', () {
    for (final sound in EreaSound.values) {
      final file = File(
        '${_repo.path}/packages/erea_mobile/assets/sounds/${sound.filename}',
      );
      expect(file.existsSync(), isTrue, reason: sound.filename);
      expect(file.lengthSync(), greaterThan(1000), reason: sound.filename);
    }
    for (final app in ['erea_client', 'erea_pro']) {
      for (final channel in EreaNotificationChannel.all) {
        final raw = File(
          '${_repo.path}/apps/$app/android/app/src/main/res/raw/${channel.rawSound}.wav',
        );
        expect(raw.existsSync(), isTrue, reason: '$app ${channel.rawSound}');
      }
    }
  });

  test('un même son n’est joué qu’une fois en rafale', () {
    EreaAudioService.resetForTest();
    // Comme dans l'app : lancés sans attendre (aucun lecteur natif en test).
    unawaited(EreaAudioService.play(EreaSound.proArrived));
    unawaited(EreaAudioService.play(EreaSound.proArrived));
    unawaited(EreaAudioService.play(EreaSound.completed));
    expect(EreaAudioService.played, [
      EreaSound.proArrived,
      EreaSound.completed,
    ]);
  });
}
