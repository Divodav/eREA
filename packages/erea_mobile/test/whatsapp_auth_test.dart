import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';

class _FakeAuth extends Fake implements GoTrueClient {
  final otpRequests = <Map<String, Object?>>[];
  final verifications = <Map<String, Object?>>[];
  AuthException? sendError;

  @override
  Future<void> signInWithOtp({
    String? email,
    String? phone,
    String? emailRedirectTo,
    bool? shouldCreateUser,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    if (sendError != null) throw sendError!;
    otpRequests.add({
      'phone': phone,
      'shouldCreateUser': shouldCreateUser,
      'data': data,
      'channel': channel,
    });
  }

  @override
  Future<AuthResponse> verifyOTP({
    String? email,
    String? phone,
    String? token,
    required OtpType type,
    String? redirectTo,
    String? captchaToken,
    String? tokenHash,
  }) async {
    verifications.add({'phone': phone, 'token': token, 'type': type});
    throw const AuthException(
      'Token has expired or is invalid',
      code: 'otp_expired',
    );
  }

  @override
  User? get currentUser => null;
}

class _FakeSupabase extends Fake implements SupabaseClient {
  final _FakeAuth fakeAuth = _FakeAuth();
  @override
  GoTrueClient get auth => fakeAuth;
}

void main() {
  group('whatsappOtpError', () {
    test('code expiré ou faux', () {
      expect(
        whatsappOtpError(
          const AuthException(
            'Token has expired or is invalid',
            code: 'otp_expired',
          ),
        ),
        contains('Code incorrect ou expiré'),
      );
    });
    test('connexion sans compte lié au numéro', () {
      expect(
        whatsappOtpError(
          const AuthException(
            'Signups not allowed for otp',
            code: 'otp_disabled',
          ),
        ),
        contains('Aucun compte eREA'),
      );
    });
    test('trop de demandes', () {
      expect(
        whatsappOtpError(
          const AuthException(
            'For security purposes, you can only request this after 42 seconds.',
            code: 'over_sms_send_rate_limit',
          ),
        ),
        contains('Patientez une minute'),
      );
    });
    test('message de la fonction d’envoi transmis tel quel', () {
      const message =
          'Trop de codes demandés pour ce numéro. Réessayez dans une heure.';
      expect(
        whatsappOtpError(const AuthException('$message WhatsApp')),
        '$message WhatsApp',
      );
    });
    test('numéro déjà pris par un autre compte', () {
      expect(
        whatsappOtpError(
          const AuthException(
            'Phone number already registered',
            code: 'phone_exists',
          ),
        ),
        contains('déjà lié à un autre compte'),
      );
    });
  });

  testWidgets('AuthPage propose WhatsApp à la connexion et à l’inscription', (
    tester,
  ) async {
    final db = _FakeSupabase();
    final controller = AppController(Product.client, EreaRepository(db));
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: AuthPage()),
      ),
    );
    await tester.pump();
    expect(find.text('Continuer avec WhatsApp'), findsOneWidget);
    // Les autres méthodes restent disponibles.
    expect(find.textContaining('Google'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);

    await tester.tap(find.text('Inscription'));
    await tester.pumpAndSettle();
    expect(find.text('S’inscrire avec WhatsApp'), findsOneWidget);

    await tester.runAsync(controller.close);
  });

  testWidgets('connexion WhatsApp : envoi du code puis saisie', (tester) async {
    final db = _FakeSupabase();
    final controller = AppController(Product.pro, EreaRepository(db));
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: WhatsappAuthPage()),
      ),
    );
    await tester.pump();

    // Numéro invalide : refusé avant tout envoi.
    await tester.enterText(find.byType(TextFormField).first, '12');
    await tester.tap(find.text('Recevoir le code sur WhatsApp'));
    await tester.pump();
    expect(db.fakeAuth.otpRequests, isEmpty);

    await tester.enterText(find.byType(TextFormField).first, '0812 345 678');
    await tester.tap(find.text('Recevoir le code sur WhatsApp'));
    await tester.pumpAndSettle();
    expect(db.fakeAuth.otpRequests.single['phone'], '+243812345678');
    expect(db.fakeAuth.otpRequests.single['shouldCreateUser'], isFalse);
    expect(find.text('Code WhatsApp'), findsOneWidget);
    expect(find.textContaining('Renvoyer le code dans'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('whatsapp-otp-code')),
      '123456',
    );
    await tester.pumpAndSettle();
    expect(db.fakeAuth.verifications.single['type'], OtpType.sms);
    expect(db.fakeAuth.verifications.single['token'], '123456');
    expect(find.textContaining('Code incorrect ou expiré'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Renvoyer le code'), findsOneWidget);
    await tester.tap(find.text('Renvoyer le code'));
    await tester.pumpAndSettle();
    expect(db.fakeAuth.otpRequests, hasLength(2));

    await tester.runAsync(controller.close);
  });

  testWidgets('inscription WhatsApp : nom, conditions et rôle transmis', (
    tester,
  ) async {
    final db = _FakeSupabase();
    final controller = AppController(Product.pro, EreaRepository(db));
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: WhatsappAuthPage(register: true)),
      ),
    );
    await tester.pump();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Grace Mbuyi');
    await tester.enterText(fields.at(1), '+243 812 345 678');
    await tester.tap(find.text('Recevoir le code sur WhatsApp'));
    await tester.pump();
    expect(find.byKey(const Key('whatsapp-otp-error')), findsOneWidget);
    expect(db.fakeAuth.otpRequests, isEmpty);

    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.text('Recevoir le code sur WhatsApp'));
    await tester.pumpAndSettle();
    final request = db.fakeAuth.otpRequests.single;
    expect(request['shouldCreateUser'], isTrue);
    expect(request['data'], {
      'full_name': 'Grace Mbuyi',
      'requested_role': 'pro',
      'app_role': 'pro',
    });

    await tester.runAsync(controller.close);
  });
}
