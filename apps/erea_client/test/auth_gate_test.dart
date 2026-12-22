import 'dart:async';

import 'package:erea_mobile/src/app.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeUser extends Fake implements User {
  @override
  String get id => 'user-1';

  @override
  String? get email => 'awa@example.com';
}

class _FakeAuth extends Fake implements GoTrueClient {
  _FakeAuth(this.currentUser);

  @override
  final User? currentUser;
}

class _StreamingAuth extends Fake implements GoTrueClient {
  @override
  User? currentUser;
  final events = StreamController<AuthState>.broadcast(sync: true);

  @override
  Stream<AuthState> get onAuthStateChange => events.stream;
}

class _FakeSupabase extends Fake implements SupabaseClient {
  _FakeSupabase(this.auth);

  @override
  final GoTrueClient auth;
}

class _Repository extends EreaRepository {
  _Repository(GoTrueClient auth) : super(_FakeSupabase(auth));
}

class _ControllerWithFailedRefresh extends AppController {
  _ControllerWithFailedRefresh(super.product, super.repository);

  @override
  Future<void> refresh({bool forceWait = false}) async {
    emit(state.copy(error: 'Profil temporairement indisponible.'));
  }
}

void main() {
  testWidgets(
    'une session active quitte la connexion et ouvre la finalisation du profil',
    (tester) async {
      for (final product in Product.values) {
        final controller = AppController(
          product,
          _Repository(_FakeAuth(_FakeUser())),
        )..emit(const AppState(ready: true));

        await tester.pumpWidget(
          BlocProvider.value(
            value: controller,
            child: MaterialApp(home: const AppGate(), theme: ThemeData.light()),
          ),
        );

        expect(find.text('Préparation de votre espace…'), findsOneWidget);
        expect(
          find.text('Connexion réussie. Chargement de votre profil…'),
          findsNothing,
        );
        expect(find.text('Bon retour'), findsNothing);

        controller.emit(
          controller.state.copy(
            profile: {
              'id': 'user-1',
              'role': product.name,
              // Pro : le numéro WhatsApp manque. Client : le numéro est
              // facultatif, c'est le nom trop court qui impose la finalisation.
              'full_name': product == Product.pro ? 'Awa' : 'A',
              'phone_number': null,
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Finaliser mon inscription'), findsOneWidget);
        expect(find.text('Bon retour'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      }
    },
  );

  test(
    'une erreur de chargement du profil reste visible après perform',
    () async {
      final controller = _ControllerWithFailedRefresh(
        Product.client,
        _Repository(_FakeAuth(null)),
      );

      final result = await controller.perform(() async => true);

      expect(result, isTrue);
      expect(controller.state.busy, isFalse);
      expect(controller.state.error, 'Profil temporairement indisponible.');

      await controller.close();
    },
  );

  test('publie la session avant de charger le profil', () async {
    SharedPreferences.setMockInitialValues({});
    final auth = _StreamingAuth();
    final controller = AppController(Product.client, _Repository(auth));
    final states = <AppState>[];
    final subscription = controller.stream.listen(states.add);

    await controller.initialize();
    final previousStateCount = states.length;
    auth.currentUser = _FakeUser();
    auth.events.add(const AuthState(AuthChangeEvent.signedIn, null));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final signInStates = states.skip(previousStateCount).toList();
    // La session est publiée (ready) avant le chargement du profil : aucun
    // état ne repasse par l'écran de chargement. Bloc n'émet pas deux fois le
    // même état, d'où la vérification sur l'état précédent.
    expect(states[previousStateCount - 1].ready, isTrue);
    expect(signInStates, isNotEmpty);
    expect(signInStates.every((state) => state.ready), isTrue);
    expect(signInStates.first.profile, isNull);

    await subscription.cancel();
    await controller.close();
    await auth.events.close();
  });

  group('compte unique Client et Pro', () {
    Future<void> pumpGate(
      WidgetTester tester,
      Product product,
      Map<String, dynamic> profile,
    ) async {
      final controller = AppController(
        product,
        _Repository(_FakeAuth(_FakeUser())),
      )..emit(AppState(ready: true, profile: profile));
      addTearDown(controller.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: controller,
          child: MaterialApp(home: const AppGate(), theme: ThemeData.light()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('un compte pro ouvre eREA Client', (tester) async {
      // Nom trop court : la garde laisse passer jusqu'à la finalisation.
      await pumpGate(tester, Product.client, {
        'id': 'user-1',
        'role': 'pro',
        'full_name': 'A',
      });
      expect(find.textContaining('Compte enregistré comme'), findsNothing);
      expect(find.text('Finaliser mon inscription'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('un compte client devient pro dans eREA Pro', (tester) async {
      await pumpGate(tester, Product.pro, {
        'id': 'user-1',
        'role': 'client',
        'full_name': 'Awa Mbuyi',
        'phone_number': '+243810000000',
      });
      expect(find.textContaining('Compte enregistré comme'), findsNothing);
      expect(
        find.textContaining('Votre compte eREA Client reste actif'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('un compte administrateur reste exclu des apps', (
      tester,
    ) async {
      for (final product in Product.values) {
        await pumpGate(tester, product, {
          'id': 'user-1',
          'role': 'admin',
          'full_name': 'Admin eREA',
        });
        expect(
          find.text('Compte enregistré comme Administrateur eREA'),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    test('chaque app ne garde que ses notifications', () async {
      for (final product in Product.values) {
        final controller = AppController(
          product,
          _Repository(_FakeAuth(_FakeUser())),
        );
        final other = product == Product.client ? 'pro' : 'client';
        expect(
          controller.notificationForThisApp({'audience': product.name}),
          isTrue,
        );
        expect(controller.notificationForThisApp({'audience': other}), isFalse);
        expect(controller.notificationForThisApp({'audience': null}), isTrue);
        await controller.close();
      }
    });
  });
}
