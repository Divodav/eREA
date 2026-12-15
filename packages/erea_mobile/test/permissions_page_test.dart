import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/features/common/permissions_page.dart';
import 'package:erea_mobile/src/repository.dart';

class _FakeGoTrue extends Fake implements GoTrueClient {
  @override
  User? get currentUser => null;
}

class _MockDb extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _FakeGoTrue();
}

Future<void> _pump(WidgetTester tester, Product product) async {
  final controller = AppController(product, EreaRepository(_MockDb()));
  await tester.pumpWidget(
    BlocProvider.value(
      value: controller,
      child: const MaterialApp(
        home: PermissionsGate(child: Text('Accueil eREA')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('premier lancement : l’écran d’autorisations précède l’accueil', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(tester, Product.client);
    expect(find.text('Autorisez eREA'), findsOneWidget);
    expect(find.text('Position'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Accueil eREA'), findsNothing);
  });

  testWidgets('« Plus tard » ouvre l’accueil et ne revient plus', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(tester, Product.pro);
    await tester.ensureVisible(find.text('Plus tard'));
    await tester.tap(find.text('Plus tard'));
    await tester.pumpAndSettle();
    expect(find.text('Accueil eREA'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(permissionsIntroSeenKey), isTrue);
  });

  testWidgets('déjà vu : accueil direct', (tester) async {
    SharedPreferences.setMockInitialValues({permissionsIntroSeenKey: true});
    await _pump(tester, Product.client);
    expect(find.text('Accueil eREA'), findsOneWidget);
    expect(find.text('Autorisez eREA'), findsNothing);
  });
}
