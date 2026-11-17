import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';

class _MockSupabase extends Fake implements SupabaseClient {}

void main() {
  testWidgets(
    'AuthPage places social sign-in after the email form with GoogleLogo',
    (tester) async {
      final db = _MockSupabase();
      final controller = AppController(Product.client, EreaRepository(db));

      Widget buildAuth({bool register = false}) => BlocProvider.value(
        value: controller,
        child: MaterialApp(home: AuthPage(register: register)),
      );

      await tester.pumpWidget(buildAuth());
      await tester.pump();

      // Apple is platform-dependent; Google is available in the test platform.
      final googleButton = find.textContaining('Google');
      expect(googleButton, findsOneWidget);
      expect(find.byType(GoogleLogo), findsOneWidget);

      // Verify the social sign-in section follows the email form.
      expect(find.text('Ou continuer avec'), findsOneWidget);

      final emailFieldPos = tester.getTopLeft(find.text('Email')).dy;
      final dividerPos = tester.getTopLeft(find.text('Ou continuer avec')).dy;
      final googlePos = tester.getTopLeft(googleButton).dy;

      expect(
        emailFieldPos < dividerPos,
        isTrue,
        reason: 'Email form must precede the social sign-in section',
      );
      expect(
        dividerPos < googlePos,
        isTrue,
        reason: 'Google button must follow the divider',
      );

      // Switch to register tab
      await tester.tap(find.text('Inscription'));
      await tester.pumpAndSettle();

      expect(find.text('Nom complet'), findsOneWidget);
      final registerGooglePos = tester.getTopLeft(googleButton).dy;
      final namePos = tester.getTopLeft(find.text('Nom complet')).dy;
      expect(
        namePos < registerGooglePos,
        isTrue,
        reason: 'Google button must follow the registration fields',
      );

      await tester.runAsync(() async {
        await controller.close();
      });
    },
  );
}
