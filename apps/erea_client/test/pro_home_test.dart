import 'dart:ui' show Tristate;

import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/pro_pages.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsData;
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

class _Repo extends EreaRepository {
  _Repo() : super(_FakeSupabase());
}

Widget _page({
  String verification = 'approved',
  bool live = false,
  List<Json> orders = const [],
  TextScaler? textScaler,
}) {
  final controller = AppController(Product.pro, _Repo());
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      profileLoaded: true,
      professionalLoaded: true,
      settingsLoaded: true,
      ordersLoaded: true,
      profile: const {
        'id': 'pro-1',
        'full_name': 'Awa Kanku',
        'phone_number': '+243900000001',
      },
      professional: {
        'is_live': live,
        'verification_status': verification,
        'verification_reason': 'Complétez votre pièce d’identité.',
        'wallet_eligible': true,
      },
      settings: const {'commission_rate': 0.2},
      orders: orders,
    ),
  );
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.dark,
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: const Scaffold(body: ProHome()),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Le gros bouton LIVE expose son état aux lecteurs d'écran.
SemanticsData _liveButton(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();

void main() {
  testWidgets('Pro approuvé hors ligne : bouton LIVE actif et gains', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final now = DateTime.now().toUtc().toIso8601String();
    await _pump(
      tester,
      _page(
        orders: [
          {
            'id': 'done-1',
            'pro_id': 'pro-1',
            'status': 'completed',
            'currency': 'CDF',
            'estimated_price': 15000,
            'commission_amount': 3000,
            'completed_at': now,
          },
        ],
      ),
    );

    expect(find.text('Bonjour Awa'), findsOneWidget);
    expect(find.text('Passez en ligne'), findsOneWidget);
    expect(find.text('Aujourd’hui'), findsOneWidget);
    // Gain net (15 000 − 3 000) sur la journée et sur les 7 jours.
    expect(find.text('12 000 CDF'), findsNWidgets(2));
    final button = _liveButton(tester, 'Passer en ligne');
    expect(button.flagsCollection.isEnabled, Tristate.isTrue);
    expect(button.flagsCollection.isToggled, Tristate.isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('Pro en ligne : état et recherche active', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _page(live: true));

    expect(find.text('Vous êtes en ligne'), findsOneWidget);
    expect(find.textContaining('Les demandes proches'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    final button = _liveButton(tester, 'Passer hors ligne');
    expect(button.flagsCollection.isToggled, Tristate.isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('KYC non validé : LIVE bloqué et action dossier', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _page(verification: 'pending'));

    expect(find.text('Validation en attente'), findsOneWidget);
    expect(find.text('Compléter mon dossier'), findsOneWidget);
    final button = _liveButton(tester, 'Passer en ligne');
    expect(button.flagsCollection.isEnabled, Tristate.isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('mission active : carte de suivi', (tester) async {
    await _pump(
      tester,
      _page(
        orders: [
          {
            'id': 'order-1',
            'status': 'accepted',
            'service_type': 'coiffure_homme',
            'created_at': '2026-11-15T10:00:00Z',
            'accepted_at': '2026-11-15T10:05:00Z',
          },
        ],
      ),
    );

    expect(find.text('Mission en cours'), findsOneWidget);
    expect(find.textContaining('Coiffure homme'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(tester, _page(textScaler: const TextScaler.linear(1.8)));

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
