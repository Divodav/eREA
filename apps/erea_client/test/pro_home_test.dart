import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/pro_pages.dart';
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

Widget _page({
  String verification = 'approved',
  bool live = false,
  double balance = 12000,
  double minimum = 10000,
  List<Json> orders = const [],
  TextScaler? textScaler,
}) {
  final controller = AppController(Product.pro, _Repo());
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      profile: const {
        'full_name': 'Awa Kanku',
        'phone_number': '+243900000001',
      },
      professional: {
        'is_live': live,
        'verification_status': verification,
        'verification_reason': 'Complétez votre pièce d’identité.',
        'active_currency': 'CDF',
      },
      settings: {'minimum_cdf': minimum, 'minimum_xxx': 5},
      wallets: [
        {'currency': 'CDF', 'balance': balance},
        const {'currency': 'XXX', 'balance': 0},
      ],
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
}

void main() {
  testWidgets('Pro approuvé hors ligne : cockpit et wallet', (tester) async {
    await _pump(tester, _page());

    expect(find.text('Bonjour Awa'), findsOneWidget);
    expect(find.text('Passez en ligne'), findsOneWidget);
    expect(find.text('WALLET'), findsOneWidget);
    expect(find.text('12 000 CDF'), findsOneWidget);
    expect(find.text('XXX'), findsNothing);
    expect(find.text('Recharger'), findsWidgets);

    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
    expect(switchWidget.onChanged, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Pro en ligne : état et recherche active', (tester) async {
    await _pump(tester, _page(live: true));

    expect(find.text('Vous êtes en ligne'), findsOneWidget);
    expect(find.textContaining('Recherche active'), findsOneWidget);
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('KYC non validé : Live bloqué et CTA dossier', (tester) async {
    await _pump(tester, _page(verification: 'pending'));

    expect(find.text('Validation en attente'), findsOneWidget);
    expect(find.text('Compléter mon dossier'), findsOneWidget);
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.onChanged, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('solde insuffisant : recharge proposée', (tester) async {
    await _pump(tester, _page(balance: 5000));

    expect(find.text('Rechargez pour passer en ligne'), findsOneWidget);
    expect(find.text('Recharger le wallet'), findsOneWidget);
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.onChanged, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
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
    expect(find.byType(Switch), findsNothing);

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
