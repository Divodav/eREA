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

class _RechargeRepository extends EreaRepository {
  _RechargeRepository(this.requests) : super(_FakeSupabase());

  final List<Json> requests;

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    if (table != 'recharge_requests') return const [];
    final rows = field == 'id'
        ? requests.where((r) => r['id'] == value).toList()
        : requests;
    return rows.take(limit).toList();
  }
}

AppController _controller({List<Json> requests = const []}) {
  final controller = AppController(Product.pro, _RechargeRepository(requests));
  controller.emit(
    const AppState(
      ready: true,
      onboardingSeen: true,
      profile: {'full_name': 'Awa Kanku', 'phone_number': '+243810000000'},
      professional: {
        'active_currency': 'CDF',
        'verification_status': 'approved',
      },
      settings: {'minimum_cdf': 10000, 'minimum_xxx': 5},
      wallets: [
        {'currency': 'CDF', 'balance': 12000},
        {'currency': 'XXX', 'balance': 0},
      ],
    ),
  );
  return controller;
}

Widget _wrap(AppController controller, Widget page, {TextScaler? textScaler}) =>
    BlocProvider.value(
      value: controller,
      child: MaterialApp(
        theme: ReaTheme.dark,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: page,
      ),
    );

Json _request({String status = 'pending', String currency = 'CDF'}) => {
  'id': 'recharge-1',
  'status': status,
  'amount': 15000,
  'currency': currency,
  'operator': 'mpesa',
  'phone': '243810000000',
  'reference': 'EREA_RECHARGE_1',
  'created_at': '2026-11-15T10:00:00Z',
  'message': status == 'pending'
      ? 'Confirmez sur votre téléphone.'
      : status == 'success'
      ? 'Recharge réussie'
      : 'Paiement non abouti',
};

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('recharge : solde, montant, opérateurs et confirmation', (
    tester,
  ) async {
    final controller = _controller();
    await _pump(
      tester,
      _wrap(controller, const RechargePage(minimum: 10000)),
    );

    expect(find.text('Recharger le wallet'), findsOneWidget);
    expect(find.text('SOLDE ACTUEL'), findsOneWidget);
    expect(find.text('APRÈS RECHARGE'), findsOneWidget);
    expect(find.text('12 000 CDF'), findsOneWidget);
    expect(find.text('22 000 CDF'), findsOneWidget);
    expect(find.text('M-Pesa'), findsOneWidget);
    expect(find.text('Orange Money'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmer la recharge'), findsOneWidget);
    expect(find.text('10 000 CDF'), findsWidgets);
    expect(find.text('+243810000000'), findsOneWidget);
    expect(find.text('Confirmer le paiement'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('résultat en attente : statut dédié sans faux compte à rebours', (
    tester,
  ) async {
    final controller = _controller(requests: [_request()]);
    await _pump(
      tester,
      _wrap(controller, const RechargeResultPage('recharge-1')),
    );

    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('Recherche en cours'), findsNothing);
    expect(find.text('Vérifier maintenant'), findsOneWidget);
    expect(find.text('Contacter le support'), findsOneWidget);
    expect(find.text('15 000 CDF'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('historique antérieur masque le montant et renvoie au support', (
    tester,
  ) async {
    final controller = _controller(requests: [_request(currency: 'XXX')]);
    await _pump(
      tester,
      _wrap(controller, const RechargeResultPage('recharge-1')),
    );

    expect(find.text('À vérifier par le support'), findsOneWidget);
    expect(find.text('15 000 CDF'), findsNothing);
    expect(find.text('XXX'), findsNothing);
    expect(find.text('Vérifier maintenant'), findsNothing);
    expect(find.text('Contacter le support'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('résultat réussi : retour au wallet', (tester) async {
    final controller = _controller(requests: [_request(status: 'success')]);
    await _pump(
      tester,
      _wrap(controller, const RechargeResultPage('recharge-1')),
    );

    expect(find.text('Recharge réussie'), findsWidgets);
    expect(find.text('Retour au wallet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('historique des recharges : cartes et filtres', (tester) async {
    final controller = _controller(
      requests: [
        _request(),
        _request(status: 'success'),
        _request(status: 'failed'),
      ],
    );
    await _pump(tester, _wrap(controller, const RechargeHistoryPage()));

    expect(find.text('Mes recharges'), findsOneWidget);
    expect(find.text('En attente'), findsWidgets);
    expect(find.text('Recharge réussie'), findsWidgets);
    expect(find.text('Recharge échouée'), findsWidgets);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.text('Réussies'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('recharge et résultat lisibles en grand texte', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _controller(requests: [_request()]);
    await _pump(
      tester,
      _wrap(
        controller,
        const RechargePage(minimum: 10000),
        textScaler: const TextScaler.linear(1.8),
      ),
    );
    expect(tester.takeException(), isNull);

    await _pump(
      tester,
      _wrap(
        controller,
        const RechargeResultPage('recharge-1'),
        textScaler: const TextScaler.linear(1.8),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
