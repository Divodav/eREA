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

class _WalletRepository extends EreaRepository {
  _WalletRepository({this.recent = const []}) : super(_FakeSupabase());

  final List<Json> recent;

  @override
  Future<List<Json>> transactions({
    int offset = 0,
    int size = 50,
    String? type,
    String? status,
  }) async => recent.take(size).toList();
}

Widget _page({
  double balance = 12000,
  double minimum = 10000,
  bool live = false,
  List<Json> recent = const [],
  TextScaler? textScaler,
}) {
  final controller = AppController(
    Product.pro,
    _WalletRepository(recent: recent),
  );
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      professional: {
        'active_currency': 'CDF',
        'is_live': live,
        'verification_status': 'approved',
      },
      settings: {'minimum_cdf': minimum, 'minimum_xxx': 5},
      wallets: [
        {'currency': 'CDF', 'balance': balance},
        const {'currency': 'XXX', 'balance': 0},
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
      home: const Scaffold(body: WalletPage()),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('affiche le wallet actif en CDF uniquement', (tester) async {
    await _pump(
      tester,
      _page(
        recent: [
          {
            'transaction_type': 'recharge',
            'amount': 15000,
            'currency': 'CDF',
            'created_at': '2026-11-15T10:00:00Z',
          },
          {
            'transaction_type': 'commission_deduction',
            'amount': -3000,
            'currency': 'CDF',
            'created_at': '2026-11-15T09:00:00Z',
          },
        ],
      ),
    );

    expect(find.text('WALLET ACTIF'), findsOneWidget);
    expect(find.text('12 000 CDF'), findsWidgets);
    expect(find.text('Minimum Live atteint · 10 000 CDF'), findsOneWidget);
    expect(find.text('DEVISE'), findsOneWidget);
    expect(find.text('XXX'), findsNothing);
    expect(find.text('DERNIERS MOUVEMENTS'), findsOneWidget);
    expect(find.text('Recharge'), findsOneWidget);
    expect(find.text('Commission eREA'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche l’état vide des mouvements', (tester) async {
    await _pump(tester, _page());

    expect(find.text('Aucun mouvement pour le moment.'), findsOneWidget);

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
        recent: [
          {
            'transaction_type': 'recharge',
            'amount': 15000,
            'currency': 'CDF',
            'created_at': '2026-11-15T10:00:00Z',
          },
        ],
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
