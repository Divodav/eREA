import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';

class _FakeGoTrueWithEmail extends Fake implements GoTrueClient {
  final String _email;
  _FakeGoTrueWithEmail(this._email);

  @override
  User? get currentUser => User(
        id: 'test-user-id',
        email: _email,
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-01-01',
      );
}

class _MockDbWithEmail extends Fake implements SupabaseClient {
  final String email;
  _MockDbWithEmail(this.email);

  @override
  GoTrueClient get auth => _FakeGoTrueWithEmail(email);
}

void main() {
  testWidgets('EditProfilePage renders single-line email, avatar button and structured sections', (tester) async {
    const testEmail = 'kangombedavin16@gmail.com';
    final db = _MockDbWithEmail(testEmail);
    final repo = EreaRepository(db);
    final controller = AppController(Product.client, repo);

    controller.emit(
      controller.state.copy(
        ready: true,
        profile: {
          'id': 'test-user-id',
          'full_name': 'Davin Kangombe',
          'phone_number': '+243817947605',
          'avatar_path': null,
        },
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(
          home: EditProfilePage(),
        ),
      ),
    );
    await tester.pump();

    // 1. Verify headers
    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('COORDONNÉES PERSONNELLES'), findsOneWidget);
    expect(find.text('COMPTE & SÉCURITÉ'), findsOneWidget);

    // 2. Verify avatar interaction button
    expect(find.text('Modifier la photo'), findsOneWidget);

    // 3. Verify fields
    expect(find.text('Nom complet'), findsOneWidget);
    expect(find.text('Téléphone WhatsApp (+243)'), findsOneWidget);
    expect(find.text('Davin Kangombe'), findsOneWidget);
    expect(find.text('+243817947605'), findsOneWidget);

    // 4. Verify email is strictly on a single line with ellipsis
    final emailFinder = find.text(testEmail);
    expect(emailFinder, findsOneWidget);

    final Text emailWidget = tester.widget<Text>(emailFinder);
    expect(emailWidget.maxLines, equals(1), reason: 'Email text must strictly be constrained to 1 line');
    expect(emailWidget.overflow, equals(TextOverflow.ellipsis), reason: 'Email text must use ellipsis to avoid line break');

    // 5. Verify email security badge
    expect(find.text('Lié'), findsOneWidget);
    expect(find.text('Adresse email'), findsOneWidget);

    // 6. Verify bottom CTA button
    expect(find.text('Enregistrer'), findsOneWidget);

    await tester.runAsync(() async {
      await controller.close();
    });
  });
}
