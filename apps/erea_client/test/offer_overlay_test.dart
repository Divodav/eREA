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

  @override
  String get uid => 'pro-1';
}

Json _offer({DateTime? expires}) => {
  'id': 'offer-1',
  'service_type': 'coiffure_homme',
  'travel_option': 'pro_moves',
  'distance_km': 2.4,
  'amount': 15000,
  'commission_rate': 0.2,
  'commission_amount': 3000,
  'currency': 'CDF',
  'expires_at': (expires ?? DateTime.now().add(const Duration(seconds: 30)))
      .toIso8601String(),
};

Widget _page(Json offer, {TextScaler? textScaler}) {
  final controller = AppController(Product.pro, _Repo());
  controller.emit(
    const AppState(
      ready: true,
      onboardingSeen: true,
      // Simulate a later settings change: this offer must keep its quote snapshot.
      settings: {'commission_rate': 0.5},
      professional: {'verification_status': 'approved'},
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
      home: Scaffold(body: OfferOverlay(offer)),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
}

void main() {
  testWidgets('affiche le taux et les montants figés avant acceptation', (
    tester,
  ) async {
    await _pump(tester, _page(_offer()));

    expect(find.text('NOUVELLE DEMANDE'), findsOneWidget);
    expect(find.text('Une prestation vous attend'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    expect(find.text('À domicile · 2,4 km'), findsOneWidget);
    expect(find.text('Montant client'), findsOneWidget);
    expect(find.text('15 000 CDF'), findsOneWidget);
    expect(find.text('Commission eREA · 20 %'), findsOneWidget);
    expect(find.text('−3 000 CDF'), findsOneWidget);
    expect(find.text('Net estimé après commission'), findsOneWidget);
    // Le net apparaît en grand (« Vous gagnez ») et dans le détail.
    expect(find.text('Vous gagnez'), findsOneWidget);
    expect(find.text('12 000 CDF'), findsNWidgets(2));
    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('désactive les actions après expiration', (tester) async {
    await _pump(
      tester,
      _page(
        _offer(expires: DateTime.now().subtract(const Duration(seconds: 2))),
      ),
    );

    expect(find.text('Demande expirée'), findsWidgets);
    expect(find.text('Fermer'), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton));
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _page(_offer(), textScaler: const TextScaler.linear(1.8)),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
