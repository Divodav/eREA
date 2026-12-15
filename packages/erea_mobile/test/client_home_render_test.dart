import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  testWidgets(
    'AppShell renders ClientHome with content visible in light mode',
    (tester) async {
      final db = _MockDb();
      final repo = EreaRepository(db);
      final controller = AppController(Product.client, repo);

      controller.emit(
        controller.state.copy(
          ready: true,
          onboardingSeen: true,
          // L'accueil reste en squelette tant que ses données ne sont pas chargées.
          profileLoaded: true,
          ordersLoaded: true,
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
          child: const MaterialApp(home: AppShell()),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Kango'), findsOneWidget);
      expect(find.text('Accueil'), findsOneWidget);

      await tester.runAsync(() async {
        await controller.close();
      });
    },
  );

  testWidgets('AppShell with active order renders order banner without error', (
    tester,
  ) async {
    final db = _MockDb();
    final repo = EreaRepository(db);
    final controller = AppController(Product.client, repo);

    controller.emit(
      controller.state.copy(
        ready: true,
        onboardingSeen: true,
        // L'accueil reste en squelette tant que ses données ne sont pas chargées.
        profileLoaded: true,
        ordersLoaded: true,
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
          },
        ],
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('COMMANDE EN COURS'), findsOneWidget);

    await tester.runAsync(() async {
      await controller.close();
    });
  });

  testWidgets('Accueil Client : cartes de services et « Recommander »', (
    tester,
  ) async {
    final controller = AppController(Product.client, EreaRepository(_MockDb()));
    controller.emit(
      controller.state.copy(
        ready: true,
        onboardingSeen: true,
        profileLoaded: true,
        ordersLoaded: true,
        profile: {
          'id': 'test-user-id',
          'role': 'client',
          'full_name': 'Kango User',
        },
        orders: [
          {
            'id': 'old-1',
            'status': 'completed',
            'service_type': 'nails',
            'currency': 'CDF',
            'estimated_price': 15000,
            'completed_at': DateTime.now()
                .subtract(const Duration(days: 3))
                .toIso8601String(),
          },
        ],
      ),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: const MaterialApp(home: AppShell()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Recommander'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    // Aucun prix « Dès … » sur l'accueil : le tarif est fixé dans l'admin.
    expect(find.textContaining('Dès'), findsNothing);
    expect(find.textContaining('FC'), findsNothing);

    await tester.runAsync(() async {
      await controller.close();
    });
  });
}
