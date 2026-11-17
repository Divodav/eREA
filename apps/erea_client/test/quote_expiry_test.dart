import 'package:erea_mobile/src/client_pages.dart';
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

class _NoNetworkSupabase extends Fake implements SupabaseClient {}

AppController _controller() {
  final controller = AppController(
    Product.client,
    EreaRepository(_NoNetworkSupabase()),
  );
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return controller;
}

void main() {
  testWidgets('un devis expiré désactive la confirmation', (tester) async {
    final now = DateTime.now().toUtc();
    final Json quote = {
      'id': 'quote-expired',
      'service_type': 'coiffure_homme',
      'travel_option': 'pro_moves',
      'currency': 'CDF',
      'base_price': 10000,
      'travel_price': 0,
      'night_surcharge': 0,
      'total': 10000,
      'distance_km': 1,
      'address': 'Gombe',
      'created_at': now.subtract(const Duration(minutes: 4)).toIso8601String(),
      'expires_at': now.subtract(const Duration(minutes: 2)).toIso8601String(),
    };

    await tester.pumpWidget(
      BlocProvider.value(
        value: _controller(),
        child: MaterialApp(theme: ReaTheme.light, home: QuotePage(quote)),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Ce devis a expiré'), findsOneWidget);
    expect(find.text('Expiré'), findsOneWidget);
    final button = tester.widget<ReaButton>(
      find.widgetWithText(ReaButton, 'Devis expiré'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('un devis encore valide affiche le compte à rebours', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    final Json quote = {
      'id': 'quote-valid',
      'service_type': 'nails',
      'travel_option': 'pro_moves',
      'currency': 'CDF',
      'base_price': 15000,
      'travel_price': 0,
      'night_surcharge': 0,
      'total': 15000,
      'distance_km': 1,
      'address': 'Limete',
      'created_at': now.toIso8601String(),
      'expires_at': now.add(const Duration(minutes: 2)).toIso8601String(),
    };

    await tester.pumpWidget(
      BlocProvider.value(
        value: _controller(),
        child: MaterialApp(theme: ReaTheme.light, home: QuotePage(quote)),
      ),
    );
    await tester.pump();

    expect(find.text('TOTAL À RÉGLER'), findsOneWidget);
    expect(find.text('Confirmer la commande'), findsOneWidget);
    expect(find.text('Devis expiré'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le devis reste lisible en grand texte sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now().toUtc();
    final Json quote = {
      'id': 'quote-large-text',
      'service_type': 'makeup',
      'travel_option': 'pro_moves',
      'currency': 'CDF',
      'base_price': 30000,
      'distance_km': 4.2,
      'travel_price': 5200,
      'night_surcharge': 0,
      'total': 35200,
      'address': '12, avenue de la Paix, Gombe',
      'created_at': now.toIso8601String(),
      'expires_at': now.add(const Duration(minutes: 2)).toIso8601String(),
    };

    await tester.pumpWidget(
      BlocProvider.value(
        value: _controller(),
        child: MaterialApp(
          theme: ReaTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
            ),
            child: child!,
          ),
          home: QuotePage(quote),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('TOTAL À RÉGLER'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
