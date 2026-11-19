import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';

void main() {
  test('RDC phone formats normalize to the same WhatsApp number', () {
    for (final input in [
      '081 123 45 67',
      '811234567',
      '+243811234567',
      '00243811234567',
    ])
      expect(phone(input), '+243811234567');
    for (final input in ['+33123456789', '123', '24381123456700', ''])
      expect(() => phone(input), throwsFormatException);
  });
  test('currency display uses CDF and masks legacy currencies', () {
    expect(money('10.25', 'XXX'), 'À rapprocher');
    expect(money(15000, 'CDF'), '15 000 CDF');
    expect(
      safeCurrencyMessage('Wallet 15 XXX crédité'),
      'Une opération antérieure est à rapprocher. Contactez le support.',
    );
  });
  test('only nonterminal orders resume a running service', () {
    for (final status in ['pending', 'accepted', 'in_progress'])
      expect(activeOrder({'status': status}), isTrue);
    for (final status in ['completed', 'cancelled'])
      expect(activeOrder({'status': status}), isFalse);
  });
  test('night and calendar labels use Kinshasa time, including rollover', () {
    expect(displayDate('2026-09-29T23:45:00Z'), '30/09/2026 · 00:45');
  });
  test(
    'friendlyError translates all Supabase Auth and DB scenarios to French',
    () {
      expect(
        friendlyError(
          const AuthException(
            'User already registered',
            code: 'user_already_exists',
          ),
        ),
        contains('existe déjà avec cette adresse email'),
      );
      expect(
        friendlyError(
          const AuthException(
            'Invalid login credentials',
            code: 'invalid_credentials',
          ),
        ),
        contains('email ou mot de passe incorrect'),
      );
      expect(
        friendlyError(
          const AuthException(
            'Database error saving new user',
            code: 'unexpected_failure',
          ),
        ),
        contains('déjà associé à un autre compte'),
      );
      expect(
        friendlyError(
          const PostgrestException(
            message: 'duplicate key value violates unique constraint "profiles_phone_number_key"',
            code: '23505',
          ),
        ),
        contains('numéro de téléphone (+243) est déjà associé'),
      );
    },
  );
}
