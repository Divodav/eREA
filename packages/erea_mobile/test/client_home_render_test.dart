import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:erea_mobile/src/app.dart';
import 'package:erea_mobile/src/controller.dart';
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: 'test-anon-key',
    );
  });

  testWidgets('AppShell renders ClientHome with content visible in light mode', (tester) async {
    final db = _MockDb();
    final repo = EreaRepository(db);
    final controller = AppController(Product.client, repo);

    controller.emit(
      controller.state.copy(
        ready: true,
        onboardingSeen: true,
        profile: {
          'id': 'test-user-id',
          'role': 'client',
          'full_name': 'Kango User',
          'phone_number': '+243810000000',
        },
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(
          home: AppShell(),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Kango'), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);

    await tester.runAsync(() async {
      await controller.close();
    });
  });

  testWidgets('AppShell with active order renders order banner without error', (tester) async {
    final db = _MockDb();
    final repo = EreaRepository(db);
    final controller = AppController(Product.client, repo);

    controller.emit(
      controller.state.copy(
        ready: true,
        onboardingSeen: true,
        profile: {
          'id': 'test-user-id',
          'role': 'client',
          'full_name': 'Kango User',
          'phone_number': '+243810000000',
        },
        orders: [
          {
            'id': 'order-123',
            'status': 'in_progress',
            'service_type': 'coiffure_homme',
            'estimated_price': 15000,
            'currency': 'CDF',
            'travel_option': 'pro_moves',
            'created_at': DateTime.now().toIso8601String(),
          }
        ],
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(
          home: AppShell(),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('COMMANDE EN COURS'), findsOneWidget);

    await tester.runAsync(() async {
      await controller.close();
    });
  });
}
