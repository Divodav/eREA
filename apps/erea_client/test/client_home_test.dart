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

class _NoNetworkSupabase extends Fake implements SupabaseClient {}

AppController _controller({List<Json> orders = const []}) {
  final controller = AppController(
    Product.client,
    EreaRepository(_NoNetworkSupabase()),
  );
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      // L'accueil reste en squelette tant que ses données ne sont pas chargées.
      profileLoaded: true,
      ordersLoaded: true,
      profile: const {
        'full_name': 'Éric Mukendi',
        'phone_number': '+243 89 000 0000',
      },
      orders: orders,
    ),
  );
  return controller;
}

Widget _home(AppController controller, {double textScale = 1}) {
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: SafeArea(child: ClientHome())),
    ),
  );
}

void main() {
  testWidgets('affiche les trois prestations et ouvre la demande', (
    tester,
  ) async {
    await tester.pumpWidget(_home(_controller()));
    await tester.pump();

    expect(find.text('Bonjour, Éric'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    expect(find.text('Manucure'), findsOneWidget);
    expect(find.text('Maquillage'), findsOneWidget);

    await tester.tap(find.text('Coiffure homme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Le professionnel vient chez moi'), findsOneWidget);
  });

  testWidgets('reste lisible avec un texte agrandi sur un petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_home(_controller(), textScale: 1.8));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Prestations'), findsOneWidget);
    expect(find.text('Coiffure homme'), findsOneWidget);
    expect(find.text('Manucure'), findsOneWidget);
  });

  testWidgets('verrouille les prestations pendant une commande active', (
    tester,
  ) async {
    final controller = _controller(
      orders: const [
        {
          'id': 'order-preview',
          'status': 'accepted',
          'service_type': 'coiffure_homme',
        },
      ],
    );

    await tester.pumpWidget(_home(controller));
    await tester.pump();

    expect(find.text('Prestataire trouvé'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(3));
  });

  testWidgets('commande active lisible en grand texte sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _controller(
      orders: const [
        {
          'id': 'order-preview',
          'status': 'in_progress',
          'service_type': 'nails',
        },
      ],
    );

    await tester.pumpWidget(_home(controller, textScale: 1.8));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('En prestation'), findsOneWidget);
  });
}
