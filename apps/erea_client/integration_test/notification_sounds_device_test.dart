// Vérification sur un vrai Android ou iPhone (pas dans `flutter test`) :
//   flutter test integration_test/notification_sounds_device_test.dart -d <appareil>
//
// Chaque son eREA doit être trouvé dans le package, décodé par le téléphone
// et joué jusqu'au bout avec le profil audio « notification » de l'app.

import 'package:audioplayers/audioplayers.dart';
import 'package:erea_mobile/src/core/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('chaque son eREA se joue jusqu’au bout sur l’appareil', (
    tester,
  ) async {
    final cache = AudioCache(prefix: 'packages/erea_mobile/assets/sounds/');
    final player = AudioPlayer()..audioCache = cache;
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.notificationEvent,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
      ),
    );

    final report = <String>[];
    for (final sound in EreaSound.values) {
      final done = player.onPlayerComplete.first;
      final started = DateTime.now();
      await player.play(AssetSource(sound.filename));
      final duration = await player.getDuration();
      await done.timeout(const Duration(seconds: 8));
      final playedFor = DateTime.now().difference(started);
      report.add(
        '${sound.filename}: ${duration?.inMilliseconds} ms, joué en '
        '${playedFor.inMilliseconds} ms',
      );
      expect(duration, isNotNull, reason: sound.filename);
      expect(duration!.inMilliseconds, greaterThan(50), reason: sound.filename);
    }
    await player.dispose();
    // ignore: avoid_print
    print('SONS OK\n${report.join('\n')}');

    // Le service réel de l'app ne doit lever aucune erreur.
    EreaAudioService.resetForTest();
    for (final sound in EreaSound.values) {
      await EreaAudioService.play(sound);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
    }
    expect(EreaAudioService.lastError, isNull);
    expect(EreaAudioService.played.length, EreaSound.values.length);
    // Laisse finir le dernier son puis libère les lecteurs.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 3)),
    );
    await tester.runAsync(EreaAudioService.dispose);
    await tester.pump();
  });
}
