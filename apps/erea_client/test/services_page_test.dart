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

const _tariffs = <Json>[
  {'service_type': 'coiffure_homme', 'price_cdf': 10000, 'is_active': true},
  {'service_type': 'nails', 'price_cdf': 15000, 'is_active': true},
  {'service_type': 'makeup', 'price_cdf': 30000, 'is_active': true},
];

class _ServicesRepository extends EreaRepository {
  _ServicesRepository(this.entries, {this.tariffs = _tariffs})
    : super(_FakeSupabase());

  final List<Json> entries;
  final List<Json> tariffs;
  final calls = <(String, Json)>[];

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async {
    calls.add((name, parameters));
    return null;
  }

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async => table == 'service_tariffs' ? tariffs : entries;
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
  testWidgets('affiche les tarifs eREA en lecture seule', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 12000,
        'is_active': true,
      },
      {
        'service_type': 'nails',
        'currency': 'CDF',
        'base_price': 5000,
        'is_active': true,
      },
    ]);
    await _pump(tester, _page(repo: repo));

    expect(find.text('Mes services'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    expect(find.text('Manucure'), findsOneWidget);
    expect(find.text('Maquillage'), findsOneWidget);
    // Le tarif affiché est celui de l'admin, jamais l'ancien prix du pro.
    expect(find.text('Tarif eREA · 10 000 CDF'), findsOneWidget);
    expect(find.text('Tarif eREA · 15 000 CDF'), findsOneWidget);
    expect(find.text('Tarif eREA · 30 000 CDF'), findsOneWidget);
    expect(find.textContaining('12 000'), findsNothing);
    expect(find.text('Tarif eREA · 5 000 CDF'), findsNothing);
    // Aucun champ de prix.
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Enregistrer mes services'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('n’envoie que le choix des prestations, sans prix', (
    tester,
  ) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 10000,
        'is_active': true,
      },
    ]);
    await _pump(tester, _page(repo: repo));

    await tester.tap(find.byType(Switch).at(2));
    await tester.pump();
    await tester.tap(find.text('Enregistrer mes services'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repo.calls, hasLength(1));
    final (name, params) = repo.calls.single;
    expect(name, 'save_services');
    final rows = (params['p_services'] as List).cast<Json>();
    expect(rows.map((r) => r['service_type']), ['coiffure_homme', 'makeup']);
    expect(rows.every((r) => !r.containsKey('base_price')), isTrue);
    expect(rows.every((r) => r['currency'] == 'CDF'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('une prestation sans tarif actif ne peut pas être activée', (
    tester,
  ) async {
    final repo = _ServicesRepository(
      const [],
      tariffs: [
        {
          'service_type': 'coiffure_homme',
          'price_cdf': 10000,
          'is_active': true,
        },
        {'service_type': 'makeup', 'price_cdf': 30000, 'is_active': false},
      ],
    );
    await _pump(tester, _page(repo: repo));

    expect(find.text('Indisponible pour le moment'), findsNWidgets(2));
    final makeup = tester.widget<Switch>(find.byType(Switch).at(2));
    expect(makeup.onChanged, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bloque l’enregistrement pendant une mission', (tester) async {
    final repo = _ServicesRepository([
      {
        'service_type': 'coiffure_homme',
        'currency': 'CDF',
        'base_price': 10000,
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
      find.text(
        'Vos services ne peuvent pas être modifiés pendant une mission.',
      ),
      findsOneWidget,
    );
    expect(find.text('Mission en cours'), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNull);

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
        'base_price': 10000,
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
