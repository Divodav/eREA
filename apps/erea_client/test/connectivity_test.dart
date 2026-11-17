import 'dart:async';

import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

class _Repo extends EreaRepository {
  _Repo() : super(_FakeSupabase());
}

Widget _page(AppController controller) => BlocProvider.value(
  value: controller,
  child: MaterialApp(
    theme: ReaTheme.dark,
    home: Scaffold(
      appBar: AppBar(actions: const [ConnectionButton()]),
      body: const SizedBox.shrink(),
    ),
  ),
);

void main() {
  testWidgets('affiche la pastille hors ligne et sa feuille de statut', (
    tester,
  ) async {
    final controller = AppController(Product.pro, _Repo());
    controller.emit(
      AppState(
        ready: true,
        profile: const {'full_name': 'Awa Kanku'},
        offline: true,
        lastSyncedAt: DateTime(2026, 11, 17, 8, 57),
      ),
    );

    await tester.pumpWidget(_page(controller));
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    expect(
      find.text(
        'Dernières données enregistrées. Connexion au service en cours…',
      ),
      findsNothing,
    );

    await tester.tap(find.byIcon(Icons.cloud_off_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Connexion perdue'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.textContaining('Dernière mise à jour'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ne montre rien quand la connexion est disponible', (
    tester,
  ) async {
    final controller = AppController(Product.client, _Repo());
    controller.emit(
      const AppState(ready: true, profile: {'full_name': 'Awa Kanku'}),
    );

    await tester.pumpWidget(_page(controller));
    expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('classe les erreurs de connexion et nettoie les messages', () {
    expect(isConnectivityError(TimeoutException('timeout')), isTrue);
    expect(
      friendlyError(TimeoutException('timeout')),
      'Le service met trop de temps à répondre. Réessayez.',
    );
    expect(
      friendlyError(StateError('Activez la localisation de votre téléphone.')),
      'Activez la localisation de votre téléphone.',
    );
  });
}
