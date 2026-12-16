import 'package:erea_mobile/src/core/audio_service.dart';
import 'package:erea_mobile/src/core/external_navigation.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('alertes hors de l’application', () {
    test('la mise hors ligne automatique a un son dédié', () {
      expect(EreaSound.fromKey('offline'), EreaSound.expired);
      expect(
        EreaAudioService.soundFor(title: 'Vous êtes hors ligne'),
        EreaSound.expired,
      );
      expect(EreaAudioService.soundFor(target: 'presence'), EreaSound.expired);
    });

    test('la sonnerie des nouvelles demandes n’existe que dans eREA Pro', () {
      final pro = EreaNotificationChannel.forProduct(Product.pro);
      final client = EreaNotificationChannel.forProduct(Product.client);
      expect(pro, contains(EreaNotificationChannel.incomingRequests));
      expect(client, isNot(contains(EreaNotificationChannel.incomingRequests)));
      // Même identifiant que celui choisi par send-push.
      expect(
        EreaNotificationChannel.incomingRequests.id,
        'erea_incoming_requests_v2',
      );
      expect(
        EreaNotificationChannel.incomingRequests.rawSound,
        'erea_new_request_ring',
      );
    });
  });
}
