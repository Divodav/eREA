import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:erea_mobile/src/features/common/social_auth.dart';

class _MockSupabase extends Fake implements SupabaseClient {}

void main() {
  testWidgets('AuthPage affiche les boutons sociaux activés au-dessus du formulaire', (tester) async {
    final db = _MockSupabase();
    final controller = AppController(Product.client, EreaRepository(db));

    Widget buildAuth({bool register = false}) => BlocProvider.value(
      value: controller,
      child: MaterialApp(
        home: AuthPage(register: register),
      ),
    );

    await tester.pumpWidget(buildAuth());
    await tester.pump();

    if (!SocialAuth.googleAvailable) {
      expect(find.text('Google'), findsNothing);
      expect(find.text('Email'), findsOneWidget);
      await tester.runAsync(controller.close);
      return;
    }

    // Verify Google button exists with GoogleLogo
    expect(find.text('Google'), findsOneWidget);
    expect(find.byType(GoogleLogo), findsOneWidget);
    expect(find.text('Apple'), SocialAuth.appleAvailable ? findsOneWidget : findsNothing);

    // Verify Divider text "ou" exists
    expect(find.text('ou'), findsOneWidget);

    // Verify social button is placed physically above the form inputs
    final googlePos = tester.getTopLeft(find.text('Google')).dy;
    final dividerPos = tester.getTopLeft(find.text('ou')).dy;
    final emailFieldPos = tester.getTopLeft(find.text('Email')).dy;

    expect(googlePos < dividerPos, isTrue, reason: 'Google button must be above the divider');
    expect(dividerPos < emailFieldPos, isTrue, reason: 'Divider must be above email field');

    // Switch to register tab
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();

    expect(find.text('Nom complet'), findsOneWidget);
    final registerGooglePos = tester.getTopLeft(find.text('Google')).dy;
    final namePos = tester.getTopLeft(find.text('Nom complet')).dy;
    expect(registerGooglePos < namePos, isTrue, reason: 'Google button must remain above registration fields');

    await tester.runAsync(() async {
      await controller.close();
    });
  });
}
