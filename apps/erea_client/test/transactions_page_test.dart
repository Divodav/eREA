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

class _TransactionsRepository extends EreaRepository {
  _TransactionsRepository(this.entries) : super(_FakeSupabase());

  final List<Json> entries;
  String? lastType;
  String? lastStatus;
  int? lastOffset;

  @override
  Future<List<Json>> transactions({
    int offset = 0,
    int size = 50,
    String? type,
    String? status,
  }) async {
    lastType = type;
    lastStatus = status;
    lastOffset = offset;
    return entries.take(size).toList();
  }
}

Json _recharge() => {
  'id': 'recharge-1',
  'transaction_type': 'recharge',
  'amount': 15000,
  'currency': 'CDF',
  'status': 'success',
  'reference': 'EREA_RECHARGE_1',
  'operator': 'mpesa',
  'created_at': DateTime.now().toUtc().toIso8601String(),
};

Json _commission() => {
  'id': 'wallet-1',
  'transaction_type': 'commission_deduction',
  'amount': -2640,
  'currency': 'CDF',
  'status': 'success',
  'reference': 'order:abc',
  'order_id': 'order-1',
  'balance_after': 9360,
  'created_at': DateTime.now()
      .subtract(const Duration(days: 1))
      .toUtc()
      .toIso8601String(),
};

Json _legacyRecharge() => {
  'id': 'recharge-legacy',
  'transaction_type': 'recharge',
  'amount': 15000,
  'currency': 'XXX',
  'status': 'pending',
  'reference': 'EREA_RECHARGE_OLD',
  'operator': 'mpesa',
  'created_at': DateTime.now().subtract(const Duration(days: 2)).toUtc().toIso8601String(),
};

Widget _page(_TransactionsRepository repo, {TextScaler? textScaler}) {
  final controller = AppController(Product.pro, repo);
  controller.emit(
    const AppState(
      ready: true,
      onboardingSeen: true,
      professional: {
        'active_currency': 'CDF',
        'verification_status': 'approved',
      },
      wallets: [
        {'currency': 'CDF', 'balance': 12000},
      ],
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
      home: const TransactionsPage(),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  testWidgets('affiche les transactions groupées et les montants signés', (
    tester,
  ) async {
    final repo = _TransactionsRepository([_recharge(), _commission(), _legacyRecharge()]);
    await _pump(tester, _page(repo));

    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Tout'), findsOneWidget);
    expect(find.text('Recharge'), findsWidgets);
    expect(find.text('Commission eREA'), findsOneWidget);
    expect(find.text('AUJOURD’HUI'), findsOneWidget);
    expect(find.text('HIER'), findsOneWidget);
    expect(find.text('+15 000 CDF'), findsOneWidget);
    expect(find.text('-2 640 CDF'), findsOneWidget);
    expect(find.text('Recharge réussie'), findsOneWidget);
    expect(find.text('À rapprocher'), findsOneWidget);
    expect(find.text('XXX'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le filtre type recharge est transmis au repository', (
    tester,
  ) async {
    final repo = _TransactionsRepository([_recharge()]);
    await _pump(tester, _page(repo));

    await tester.tap(find.text('Recharges'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(repo.lastType, 'recharge');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ouvre le détail d’une transaction', (tester) async {
    final repo = _TransactionsRepository([_commission()]);
    await _pump(tester, _page(repo));

    await tester.tap(find.text('Commission eREA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Référence'), findsOneWidget);
    expect(find.text('Voir la commande'), findsOneWidget);
    expect(find.text('-2 640 CDF'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche un état vide explicite', (tester) async {
    await _pump(tester, _page(_TransactionsRepository([])));

    expect(find.text('Aucune transaction'), findsOneWidget);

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
        _TransactionsRepository([_recharge(), _commission()]),
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
