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
        'count': 1,
        'radius_km': 8,
        'min_price': 11000,
        'max_price': 11000,
        'markers': [
          {
            'lat': -4.316,
            'lng': 15.306,
            'distance_km': 0.6,
            'base_price': 11000,
            'first_name': 'Jean',
            'initial': 'J',
            'rating': 4.9,
          },
        ],
      };
    }
    if (name == 'quote-order') {
      final now = DateTime.now().toUtc();
      return {
        'id': 'quote-1',
        'service_type': body['service_type'],
        'travel_option': body['travel_option'],
        'currency': body['currency'],
        'base_price': 10000,
        'distance_km': 0.6,
        'travel_price': 4144,
        'night_surcharge': 0,
        'total': 14144,
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(minutes: 2)).toIso8601String(),
        'address': body['address'],
        'landmark': '',
      };
    }
    return null;
  }
}

Widget _page(_MapRepository repository) {
  final controller = AppController(Product.client, repository);
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      home: const EstimateMapPage(
        service: 'coiffure_homme',
        travel: 'pro_moves',
        currency: 'CDF',
        autoLocate: false,
        initialCenter: LatLng(-4.325, 15.3222),
      ),
    ),
  );
}

void _useViewport(WidgetTester tester, Size logicalSize) {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  for (final size in const [
    Size(390, 844), // iPhone 13/14
    Size(360, 780), // Android milieu de gamme
    Size(320, 568), // iPhone SE 1re génération (le plus contraignant)
  ]) {
    testWidgets(
      'le parcours de commande tient sans défilement en ${size.width.toInt()}×${size.height.toInt()}',
      (tester) async {
        _useViewport(tester, size);

        await tester.pumpWidget(_page(_MapRepository()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));

        // Aucun débordement de layout.
        expect(tester.takeException(), isNull);

        // Le bouton de confirmation est entièrement visible à l'écran.
        final button = find.text('Confirmer la commande');
        expect(button, findsOneWidget);
        final buttonRect = tester.getRect(button);
        expect(buttonRect.bottom, lessThanOrEqualTo(size.height));
        expect(buttonRect.top, greaterThanOrEqualTo(0));

        // L'estimation et le nombre de pros sont visibles sur la même page.
        expect(find.text('14 144 CDF'), findsOneWidget);
        expect(
          find.text('1 professionnel disponible'),
          findsOneWidget,
        );

        // La carte conserve une zone visible au-dessus du panneau.
        final mapArea = tester.getRect(
          find.byKey(const ValueKey('estimate-map-area')),
        );
        expect(mapArea.height, greaterThan(size.height * 0.32));
        expect(mapArea.bottom, lessThanOrEqualTo(buttonRect.top));

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );
  }
}
