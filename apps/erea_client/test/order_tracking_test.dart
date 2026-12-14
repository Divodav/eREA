import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/order_page.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_supabase.dart';

class _OrderRepository extends EreaRepository {
  _OrderRepository({
    required this.order,
    this.location,
    this.person,
    this.salon,
    this.events = const [],
  }) : super(FakeRealtimeSupabase());

  Json order;
  Json? location;
  Json? person;
  Json? salon;
  List<Json> events;

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    if (table == 'orders') return [order];
    if (table == 'order_locations') {
      return location == null ? [] : [location!];
    }
    if (table == 'salons') {
      return salon == null ? [] : [salon!];
    }
    if (table == 'order_events') return events;
    return [];
  }

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async {
    if (name == 'refresh_order') return order;
    if (name == 'order_contact') return person;
    return null;
  }
}

Widget _page({
  required Json order,
  Json? location,
  Json? person,
  Json? salon,
  List<Json> events = const [],
  Product product = Product.client,
  TextScaler? textScaler,
}) {
  final controller = AppController(
    product,
    _OrderRepository(
      order: order,
      location: location,
      person: person,
      salon: salon,
      events: events,
    ),
  );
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
      home: OrderPage('${order['id']}'),
    ),
  );
}

Json _order({
  required String status,
  String? arrivedAt,
  String? searchExpiresAt,
  String currency = 'CDF',
}) {
  final now = DateTime.now().toUtc();
  return {
    'id': 'order-test',
    'status': status,
    'service_type': 'coiffure_homme',
    'travel_option': 'pro_moves',
    'currency': currency,
    'base_price': 10000,
    'travel_price': 3200,
    'night_surcharge': 0,
    'estimated_price': 13200,
    'commission_rate': 0.2,
    'commission_amount': 2640,
    'accepted_at': status == 'pending'
        ? null
        : now.subtract(const Duration(minutes: 5)).toIso8601String(),
    'arrived_at': arrivedAt,
    'created_at': now.subtract(const Duration(minutes: 6)).toIso8601String(),
    'search_expires_at':
        searchExpiresAt ??
        now.add(const Duration(minutes: 2)).toIso8601String(),
    'salon_id': null,
  };
}

Json _location() => {
  'address': '12, avenue de la Paix, Gombe',
  'origin_lat': -4.325,
  'origin_lng': 15.322,
  'pro_lat': -4.318,
  'pro_lng': 15.315,
};

Json _person() => {'full_name': 'Aïcha Mbala', 'phone_number': '+243900000000'};

List<Json> _events() => [
  {'status': 'pending', 'created_at': '2026-11-15T08:30:00Z'},
  {'status': 'accepted', 'created_at': '2026-11-15T08:32:00Z'},
];

Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(page);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

void main() {
  testWidgets('la recherche affiche le statut et le temps restant', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      _page(
        order: _order(status: 'pending'),
        location: _location(),
        events: _events(),
      ),
    );

    expect(find.text('Nous cherchons votre professionnel'), findsOneWidget);
    expect(find.text('Temps restant'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Annuler la commande'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Annuler la commande'), findsOneWidget);
    expect(find.text('★ 4.8'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('la recherche expirée propose une nouvelle demande', (
    tester,
  ) async {
    final expired = DateTime.now()
        .toUtc()
        .subtract(const Duration(seconds: 5))
        .toIso8601String();
    await _pumpPage(
      tester,
      _page(
        order: _order(status: 'pending', searchExpiresAt: expired),
        location: _location(),
      ),
    );

    expect(find.text('Recherche terminée'), findsOneWidget);
    expect(find.text('Nouvelle demande'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('un professionnel accepté affiche son contact et la carte', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      _page(
        order: _order(status: 'accepted'),
        location: _location(),
        person: _person(),
        events: _events(),
      ),
    );

    expect(find.text('Votre professionnel est en route'), findsOneWidget);
    expect(find.text('Aïcha Mbala'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    // La carte occupe le haut de l'écran, avec l'accès à l'itinéraire.
    expect(find.text('Itinéraire'), findsOneWidget);
    expect(find.text('★ 4.8'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('un professionnel arrivé est distingué de la route', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      _page(
        order: _order(
          status: 'accepted',
          arrivedAt: DateTime.now().toUtc().toIso8601String(),
        ),
        location: _location(),
        person: _person(),
      ),
    );

    expect(find.text('Votre professionnel est arrivé'), findsOneWidget);
    expect(find.text('Sur place'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('une prestation terminée propose la note et le retour', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      _page(
        order: _order(status: 'completed'),
        location: _location(),
        person: _person(),
        events: _events(),
      ),
    );

    expect(find.text('Prestation terminée'), findsOneWidget);
    expect(find.text('Noter la prestation'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Commander à nouveau'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Commander à nouveau'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('une commande annulée affiche le motif et une nouvelle demande', (
    tester,
  ) async {
    final order = _order(status: 'cancelled')
      ..['cancel_reason'] = 'Aucun prestataire disponible';
    await _pumpPage(
      tester,
      _page(order: order, location: _location(), events: _events()),
    );

    expect(find.text('Commande annulée'), findsOneWidget);
    expect(find.textContaining('Aucun prestataire disponible'), findsOneWidget);
    expect(find.text('Nouvelle demande'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le mode Pro garde les actions de prestation', (tester) async {
    await _pumpPage(
      tester,
      _page(
        order: _order(status: 'accepted'),
        location: _location(),
        person: _person(),
        product: Product.pro,
      ),
    );

    expect(find.text('Vous êtes en route'), findsOneWidget);
    expect(find.text('Je suis arrivé'), findsOneWidget);
    // La carte est en haut : on fait défiler la feuille d'informations.
    await tester.scrollUntilVisible(
      find.text('Annuler la course'),
      240,
      scrollable: find
          .ancestor(
            of: find.text('Vous êtes en route'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Annuler la course'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le suivi reste lisible en grand texte sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _page(
        order: _order(status: 'accepted'),
        location: _location(),
        person: _person(),
        events: _events(),
        textScaler: const TextScaler.linear(1.8),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
