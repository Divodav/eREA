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

class _ServicesRepository extends EreaRepository {
  _ServicesRepository(this.entries) : super(_FakeSupabase());

  final List<Json> entries;

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async => entries;
}

Widget _page({
  required _ServicesRepository repo,
  Json? professional,
  Json? currentOrder,
  TextScaler? textScaler,
}) {
  final controller = AppController(Product.pro, repo);
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      professional:
          professional ??
          const {'active_currency': 'CDF', 'verification_status': 'approved'},
      wallets: const [
        {'currency': 'CDF', 'balance': 12000},
      ],
      orders: currentOrder == null ? const [] : [currentOrder],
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
      home: const ServicesPage(),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  testWidgets('affiche les tarifs de la devise active', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 15000,
        'is_active': true,
      },
      {
        'service_type': 'nails',
        'currency': 'CDF',
        'base_price': 8000,
        'is_active': true,
      },
      {
        'service_type': 'makeup',
        'currency': 'USD',
        'base_price': 15,
        'is_active': true,
      },
    ]);
    await _pump(tester, _page(repo: repo));

    expect(find.text('Services & tarifs'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    expect(find.text('Manucure'), findsOneWidget);
    expect(find.text('Maquillage'), findsOneWidget);
    expect(find.text('2 services actifs · CDF'), findsOneWidget);
    expect(find.text('15000'), findsOneWidget);
    expect(find.text('8000'), findsOneWidget);
    expect(find.text('Enregistrer les tarifs'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('change de devise et charge les tarifs USD', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 15000,
        'is_active': true,
      },
      {
        'service_type': 'makeup',
        'currency': 'USD',
        'base_price': 15,
        'is_active': true,
      },
    ]);
    await _pump(tester, _page(repo: repo));

    await tester.tap(find.text('USD'));
    await tester.pump();

    expect(find.text('1 service actif · USD'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('15000'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bloque l’enregistrement pendant une mission', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 15000,
        'is_active': true,
      },
    ]);
    await _pump(
      tester,
      _page(
        repo: repo,
        currentOrder: {
          'id': 'order-1',
          'status': 'in_progress',
          'service_type': 'coiffure_homme',
        },
      ),
    );

    expect(
      find.text('Les tarifs ne peuvent pas être modifiés pendant une mission.'),
      findsOneWidget,
    );
    expect(find.text('Mission en cours'), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('demande un prix valide avant enregistrement', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 15000,
        'is_active': true,
      },
    ]);
    await _pump(tester, _page(repo: repo));

    await tester.tap(find.byType(Switch).at(2));
    await tester.pump();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.last, '');
    await tester.tap(find.text('Enregistrer les tarifs'));
    await tester.pump();

    expect(find.text('Indiquez un prix valide.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 15000,
        'is_active': true,
      },
      {
        'service_type': 'nails',
        'currency': 'CDF',
        'base_price': 8000,
        'is_active': true,
      },
      {
        'service_type': 'makeup',
        'currency': 'CDF',
        'base_price': 12000,
        'is_active': true,
      },
    ]);
    await _pump(
      tester,
      _page(repo: repo, textScaler: const TextScaler.linear(1.8)),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
