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

class _FakeSupabase extends Fake implements SupabaseClient {}

class _HistoryRepository extends EreaRepository {
  _HistoryRepository(this.entries) : super(_FakeSupabase());

  List<Json> entries;
  String? lastStatus;

  @override
  Future<List<Json>> history({
    int offset = 0,
    int size = 25,
    String? status,
  }) async {
    lastStatus = status;
    if (status == null) return entries;
    return entries.where((o) => o['status'] == status).toList();
  }
}

Json _order({
  required String id,
  required String status,
  String? cancelReason,
  String service = 'coiffure_homme',
}) => {
  'id': id,
  'status': status,
  'service_type': service,
  'travel_option': 'pro_moves',
  'currency': 'CDF',
  'estimated_price': 13200,
  'created_at': '2026-11-12T09:30:00Z',
  'cancel_reason': cancelReason,
};

Widget _page(
  _HistoryRepository repository, {
  Product product = Product.client,
  TextScaler? textScaler,
}) {
  final controller = AppController(product, repository);
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: const Scaffold(body: HistoryPage()),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(page);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

void main() {
  testWidgets('affiche les commandes et les filtres', (tester) async {
    final repository = _HistoryRepository([
      _order(id: 'done', status: 'completed'),
      _order(
        id: 'cancelled',
        status: 'cancelled',
        cancelReason: 'Client absent',
      ),
    ]);
    await _pump(tester, _page(repository));

    expect(find.text('Activité'), findsOneWidget);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.text('Terminées'), findsOneWidget);
    expect(find.text('Annulées'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsNWidgets(2));
    expect(find.text('13 200 CDF'), findsNWidgets(2));
    expect(find.text('Client absent'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le filtre Terminées interroge le serveur', (tester) async {
    final repository = _HistoryRepository([
      _order(id: 'done', status: 'completed'),
      _order(id: 'cancelled', status: 'cancelled'),
    ]);
    await _pump(tester, _page(repository));

    await tester.tap(find.text('Terminées'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(repository.lastStatus, 'completed');
    expect(find.text('Coiffure homme'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('un historique vide reste explicite', (tester) async {
    await _pump(tester, _page(_HistoryRepository([])));

    expect(find.text('Aucune activité pour l’instant'), findsOneWidget);
    expect(find.textContaining('Vos prestations et commandes'), findsOneWidget);
    expect(find.text('Actualiser'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le mode Pro affiche Historique', (tester) async {
    await _pump(
      tester,
      _page(
        _HistoryRepository([_order(id: 'done', status: 'completed')]),
        product: Product.pro,
      ),
    );

    expect(find.text('Historique'), findsOneWidget);
    expect(find.textContaining('Vos courses'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _page(
        _HistoryRepository([
          _order(id: 'done', status: 'completed'),
          _order(
            id: 'cancelled',
            status: 'cancelled',
            cancelReason: 'Client absent',
          ),
        ]),
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
