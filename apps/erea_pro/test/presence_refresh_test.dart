// ignore_for_file: implementation_imports
import 'package:erea_mobile/src/controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// `heartbeat` réécrit la ligne `pro_profiles` à chaque position envoyée.
/// eREA Pro ne doit relancer un rafraîchissement complet que si un statut
/// visible change (audit du 15/12/2026, constat H1).
void main() {
  const known = {
    'id': 'pro-1',
    'is_live': true,
    'is_in_service': false,
    'verification_status': 'approved',
    'verification_reason': null,
    'document_type': 'passport',
    'active_currency': 'CDF',
    'heartbeat_at': '2026-12-16T10:00:00Z',
  };

  test('un simple battement de présence ne relance pas de rafraîchissement', () {
    expect(
      proProfileStatusChanged(known, {
        ...known,
        'heartbeat_at': '2026-12-16T10:00:30Z',
        'current_lat': -4.33,
        'current_lng': 15.31,
        'updated_at': '2026-12-16T10:00:30Z',
      }),
      isFalse,
    );
  });

  test('une mise hors ligne par le serveur relance le rafraîchissement', () {
    expect(proProfileStatusChanged(known, {...known, 'is_live': false}), isTrue);
  });

  test('le début d’une prestation relance le rafraîchissement', () {
    expect(
      proProfileStatusChanged(known, {...known, 'is_in_service': true}),
      isTrue,
    );
  });

  test('une décision KYC relance le rafraîchissement', () {
    expect(
      proProfileStatusChanged(known, {
        ...known,
        'verification_status': 'pending',
      }),
      isTrue,
    );
  });

  test('sans état connu ou sans données, on rafraîchit par prudence', () {
    expect(proProfileStatusChanged(null, known), isTrue);
    expect(proProfileStatusChanged(known, const {}), isTrue);
  });
}
