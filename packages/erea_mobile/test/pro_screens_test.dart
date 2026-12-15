import 'package:erea_ui/erea_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/features/pro/pages/offer_overlay.dart';
import 'package:erea_mobile/src/features/pro/pages/pro_home_page.dart';
import 'package:erea_mobile/src/repository.dart';

class _FakeGoTrue extends Fake implements GoTrueClient {
  @override
  User? get currentUser => const User(
    id: 'pro-1',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01',
  );
}

class _MockDb extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _FakeGoTrue();
}

AppController _controller({
  required bool live,
  bool approved = true,
  Map<String, dynamic> billing = const {'wallet_eligible': true},
}) {
  final controller = AppController(Product.pro, EreaRepository(_MockDb()));
  final now = DateTime.now().toUtc().toIso8601String();
  controller.emit(
    controller.state.copy(
      ready: true,
      onboardingSeen: true,
      profileLoaded: true,
      professionalLoaded: true,
      settingsLoaded: true,
      ordersLoaded: true,
      profile: {'id': 'pro-1', 'role': 'pro', 'full_name': 'Grâce Mbuyi'},
      professional: {
        'verification_status': approved ? 'approved' : 'draft',
        'is_live': live,
        ...billing,
      },
      settings: const {'commission_rate': 0.1},
      orders: [
        {
          'id': 'o1',
          'pro_id': 'pro-1',
          'status': 'completed',
          'currency': 'CDF',
          'estimated_price': 25000,
          'commission_amount': 2500,
          'completed_at': now,
        },
      ],
    ),
  );
  return controller;
}

Future<void> _pump(
  WidgetTester tester,
  AppController controller,
  Widget child,
) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider.value(
      value: controller,
      child: MaterialApp(
        theme: ReaTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 740),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Les sons et vibrations passent par des canaux natifs absents en test.
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
  });

  testWidgets('Accueil Pro hors ligne : bouton LIVE et gains du jour', (
    tester,
  ) async {
    final controller = _controller(live: false);
    await _pump(tester, controller, const ProHome());

    expect(tester.takeException(), isNull);
    expect(find.text('Passez en ligne'), findsOneWidget);
    expect(find.bySemanticsLabel('Passer en ligne'), findsOneWidget);
    expect(find.text('22 500 CDF'), findsNWidgets(2));
    await tester.runAsync(controller.close);
  });

  testWidgets('Accueil Pro dossier non validé : action dossier', (
    tester,
  ) async {
    final controller = _controller(live: false, approved: false);
    await _pump(tester, controller, const ProHome());

    expect(tester.takeException(), isNull);
    expect(find.text('Compléter mon dossier'), findsOneWidget);
    await tester.runAsync(controller.close);
  });

  testWidgets('Offre Pro : gain mis en avant et boutons côte à côte', (
    tester,
  ) async {
    final controller = _controller(live: true);
    final now = DateTime.now().toUtc();
    await _pump(
      tester,
      controller,
      OfferOverlay({
        'id': 'offer-1',
        'service_type': 'coiffure_homme',
        'travel_option': 'pro_moves',
        'amount': 20000,
        'currency': 'CDF',
        'commission_rate': 0.1,
        'commission_amount': 2000,
        'distance_km': 2.4,
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(seconds: 60)).toIso8601String(),
      }),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Vous gagnez'), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
    final accept = tester.getCenter(find.text('Accepter'));
    final refuse = tester.getCenter(find.text('Refuser'));
    expect((accept.dy - refuse.dy).abs(), lessThan(2));
    // Les boutons sont dans le bas de l'écran, à portée du pouce.
    expect(accept.dy, greaterThan(740 * 0.6));
    await tester.runAsync(controller.close);
  });

  // Comptes développeur individuels : aucun vocabulaire de portefeuille ou de
  // paiement ne doit apparaître dans l'app Pro, seulement un lien vers le web.
  final financialWords = RegExp(
    r'wallet|recharg|solde|mobile money|portefeuille',
    caseSensitive: false,
  );

  testWidgets(
    'Facturation pas à jour : message neutre et lien vers l’espace web',
    (tester) async {
      final controller = _controller(
        live: false,
        billing: const {
          'wallet_eligible': false,
          'wallet_eligibility_known': true,
        },
      );
      await _pump(tester, controller, const ProHome());

      expect(tester.takeException(), isNull);
      expect(
        find.text(
          'Votre compte de facturation doit être à jour pour recevoir des demandes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Gérer ma facturation'), findsOneWidget);
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '');
      for (final text in texts) {
        expect(financialWords.hasMatch(text), isFalse, reason: text);
      }
      await tester.runAsync(controller.close);
    },
  );

  testWidgets('Éligibilité inconnue : le serveur reste seul juge', (
    tester,
  ) async {
    final controller = _controller(
      live: false,
      billing: const {
        'wallet_eligible': false,
        'wallet_eligibility_known': false,
      },
    );
    await _pump(tester, controller, const ProHome());

    expect(tester.takeException(), isNull);
    expect(find.text('Gérer ma facturation'), findsNothing);
    expect(find.text('Passez en ligne'), findsOneWidget);
    await tester.runAsync(controller.close);
  });
}
