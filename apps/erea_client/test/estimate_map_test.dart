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
import 'package:google_maps_flutter/google_maps_flutter.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

class _MapRepository extends EreaRepository {
  _MapRepository() : super(_FakeSupabase());

  @override
  Future<dynamic> edge(String name, Json body) async {
    if (name == 'discover-providers') {
      return {
        'count': 3,
        'radius_km': 8,
        'min_price': 8000,
        'max_price': 15000,
        'markers': [
          {
            'lat': -4.316,
            'lng': 15.306,
            'distance_km': 1.2,
            'base_price': 8000,
            'first_name': 'Jean',
            'initial': 'J',
            'rating': 4.9,
          },
          {
            'lat': -4.328,
            'lng': 15.318,
            'distance_km': 2.4,
            'base_price': 12000,
            'first_name': 'Marie',
            'initial': 'M',
            'rating': 4.7,
          },
          {
            'lat': -4.334,
            'lng': 15.301,
            'distance_km': 3.1,
            'base_price': 15000,
            'first_name': 'Paul',
            'initial': 'P',
            'rating': 4.8,
          },
        ],
      };
    }
    if (name == 'quote-order') {
      return {
        'id': 'quote-preview',
        'service_type': body['service_type'],
        'travel_option': body['travel_option'],
        'currency': body['currency'],
        'base_price': 10000,
        'distance_km': 2.4,
        'travel_price': 3200,
        'night_surcharge': 0,
        'total': 13200,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'expires_at': DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 2))
            .toIso8601String(),
        'address': body['address'],
        'landmark': '',
      };
    }
    return null;
  }

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async {
    if (name == 'discover_salons') {
      return [
        {
          'id': 'salon-gombe',
          'name': 'Salon Gombe',
          'address': 'Gombe, Kinshasa',
          'lat': -4.316,
          'lng': 15.306,
          'base_price': 15000,
          'available': true,
          'share_opening': false,
          'hours': {},
          'photos': [],
        },
      ];
    }
    return [];
  }
}

Widget _app(Widget page) {
  final controller = AppController(Product.client, _MapRepository());
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(theme: ReaTheme.light, home: page),
  );
}

void main() {
  testWidgets('la carte affiche les professionnels anonymisés et le prix', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const EstimateMapPage(
          service: 'coiffure_homme',
          travel: 'pro_moves',
          currency: 'CDF',
          autoLocate: false,
          initialCenter: LatLng(-4.325, 15.3222),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(tester.takeException(), isNull);
    expect(find.text('3 professionnels disponibles'), findsOneWidget);
    // Prix exact de la commande (tarif eREA + déplacement), jamais de fourchette.
    expect(find.text('13 200 CDF'), findsOneWidget);
    expect(find.textContaining('Entre'), findsNothing);
    expect(find.text('Confirmer la commande'), findsOneWidget);
    // Avant la commande, le client peut ajuster le lieu en déplaçant la carte.
    expect(
      find.text('Déplacez la carte pour ajuster le lieu.'),
      findsOneWidget,
    );
  });

  testWidgets('la carte salon affiche les salons et leurs statuts', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const EstimateMapPage(
          service: 'coiffure_homme',
          travel: 'client_moves',
          currency: 'CDF',
          autoLocate: false,
          initialCenter: LatLng(-4.325, 15.3222),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(tester.takeException(), isNull);
    expect(find.text('Salons autour de vous'), findsOneWidget);
    expect(find.text('Salon Gombe'), findsOneWidget);
    expect(find.text('Horaires inconnus'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
  });
}
