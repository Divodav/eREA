import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/features/common/delete_account_page.dart';
import 'package:erea_mobile/src/features/common/legal_page.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoTrue extends Fake implements GoTrueClient {
  @override
  User? get currentUser => const User(
    id: 'test-user-id',
    appMetadata: {'provider': 'apple'},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01',
  );
}

class _MockDb extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _FakeGoTrue();
}

Future<AppController> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = AppController(Product.client, EreaRepository(_MockDb()));
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  await tester.pumpWidget(
    BlocProvider.value(
      value: controller,
      child: MaterialApp(home: page),
    ),
  );
  await tester.pump();
  return controller;
}

void main() {
  testWidgets('les textes légaux complets sont accessibles dans l’app', (
    tester,
  ) async {
    final controller = await _pump(tester, const LegalPage());

    expect(tester.takeException(), isNull);
    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.text('Conditions générales d’utilisation'), findsOneWidget);
    expect(legalPrivacyUrl.toString(), 'https://erea-app.com/confidentialite');
    expect(legalTermsUrl.toString(), 'https://erea-app.com/cgu');
    await tester.runAsync(controller.close);
  });

  testWidgets('la page parle de suppression, jamais de désactivation', (
    tester,
  ) async {
    final controller = await _pump(tester, const DeleteAccountPage());

    expect(tester.takeException(), isNull);
    expect(find.textContaining('immédiate et définitive'), findsOneWidget);
    expect(find.textContaining('désactiv'), findsNothing);

    await tester.tap(find.text('Supprimer mon compte').last);
    await tester.pumpAndSettle();
    expect(find.text('Supprimer définitivement ?'), findsOneWidget);
    expect(find.textContaining('désactiv'), findsNothing);
    await tester.runAsync(controller.close);
  });
}
