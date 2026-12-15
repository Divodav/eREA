import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/features/common/profile_page.dart';
import 'package:erea_mobile/src/repository.dart';

class _FakeGoTrue extends Fake implements GoTrueClient {
  @override
  User? get currentUser => const User(
    id: 'test-user-id',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01',
  );
}

class _MockDb extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _FakeGoTrue();
}

AppController _controller(Product product) {
  final controller = AppController(product, EreaRepository(_MockDb()));
  controller.emit(
    controller.state.copy(
      ready: true,
      onboardingSeen: true,
      profileLoaded: true,
      profile: {
        'id': 'test-user-id',
        'role': product == Product.pro ? 'pro' : 'client',
        'full_name': 'Glofils Davin',
        'phone_number': '+243681123522',
      },
      professional: product == Product.pro
          ? {'verification_status': 'approved'}
          : null,
    ),
  );
  return controller;
}

void main() {
  testWidgets('ProfilePage ouverte seule fournit son Scaffold et un retour', (
    tester,
  ) async {
    final controller = _controller(Product.pro);
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BlocProvider.value(
                        value: controller,
                        child: const ProfilePage(),
                      ),
                    ),
                  ),
                  child: const Text('ouvrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final profileScaffold = find.ancestor(
      of: find.text('Glofils Davin'),
      matching: find.byType(Scaffold),
    );
    // Le Scaffold de la page Profil, distinct de celui de la page d'origine.
    expect(profileScaffold, findsOneWidget);
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(find.text('Validé'), findsWidgets);

    await tester.runAsync(controller.close);
  });

  testWidgets(
    'ProfilePage dans l’onglet affiche son titre sans AppBar propre',
    (tester) async {
      final controller = _controller(Product.client);
      await tester.pumpWidget(
        BlocProvider.value(
          value: controller,
          child: const MaterialApp(home: Scaffold(body: ProfilePage())),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Client eREA'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);

      await tester.runAsync(controller.close);
    },
  );

  testWidgets('Profil Pro : ligne « Facturation et règlement » vers le web', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = _controller(Product.pro);
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: Scaffold(body: ProfilePage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Facturation et règlement'), findsOneWidget);
    expect(find.text('Gérer sur erea-app.com'), findsOneWidget);
    expect(find.byIcon(Icons.open_in_new_rounded), findsOneWidget);

    await tester.runAsync(controller.close);
  });

  testWidgets('Profil Client : pas de ligne de facturation', (tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = _controller(Product.client);
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: Scaffold(body: ProfilePage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Facturation et règlement'), findsNothing);

    await tester.runAsync(controller.close);
  });
}
