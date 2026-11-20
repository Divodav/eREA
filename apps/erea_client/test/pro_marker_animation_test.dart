import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/order_page.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

/// Dépôt minimal pour l'écran de suivi : commande acceptée + position du pro.
class _TrackingRepository extends EreaRepository {
  _TrackingRepository({required this.order, this.location})
    : super(_FakeSupabase());

  Json order;
  Json? location;

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    if (table == 'orders') return [order];
    if (table == 'order_locations') {
      return location == null ? const [] : [location!];
    }
    return const [];
  }

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async {
    if (name == 'refresh_order') return order;
    if (name == 'order_contact') {
      return {'full_name': 'Jean K.', 'phone_number': '+243810000000'};
    }
    return null;
  }
}

Json _order() {
  final now = DateTime.now().toUtc();
  return {
    'id': 'order-1',
    'status': 'accepted',
    'service_type': 'coiffure_homme',
    'travel_option': 'pro_moves',
    'currency': 'CDF',
    'base_price': 10000,
    'travel_price': 3200,
    'night_surcharge': 0,
    'estimated_price': 13200,
    'commission_rate': 0.2,
    'commission_amount': 2640,
    'accepted_at': now.subtract(const Duration(minutes: 2)).toIso8601String(),
    'created_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
    'search_expires_at': now.add(const Duration(minutes: 1)).toIso8601String(),
    'salon_id': null,
  };
}

Json _location(double lat, double lng) => {
  'order_id': 'order-1',
  'origin_lat': -4.325,
  'origin_lng': 15.322,
  'pro_lat': lat,
  'pro_lng': lng,
};

Widget _page(_TrackingRepository repository) {
  final controller = AppController(Product.client, repository);
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      home: const OrderPage('order-1'),
    ),
  );
}

/// Position du marqueur pro lue dans la carte affichée.
({double lat, double lng}) _proMarker(WidgetTester tester) {
  final map = tester.widget<EreaMap>(find.byType(EreaMap));
  return (lat: map.otherLat!, lng: map.otherLng!);
}

/// Démonte l’arbre pour annuler le polling avant la fin du test.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('marqueur pro : interpolation lat/lng puis reprise fluide', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _TrackingRepository(
      order: _order(),
      location: _location(-4.3400, 15.3000),
    );

    await tester.pumpWidget(_page(repo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(EreaMap), findsOneWidget);
    final start = _proMarker(tester);
    expect(start.lat, closeTo(-4.3400, 1e-6));
    expect(start.lng, closeTo(15.3000, 1e-6));

    // ── Déplacement complet de la position du pro ────────────────────────
    repo.location = _location(-4.3200, 15.3200);
    await tester.pump(const Duration(seconds: 6)); // poll du suivi
    await tester.pump(); // émission du nouvel état
    await tester.pump(const Duration(milliseconds: 450)); // mi-animation

    final mid = _proMarker(tester);
    expect(mid.lat, greaterThan(-4.3400));
    expect(mid.lat, lessThan(-4.3200));
    expect(mid.lng, greaterThan(15.3000));
    expect(mid.lng, lessThan(15.3200));

    // ── Fin de l’animation : position cible atteinte ────────────────────
    await tester.pump(const Duration(milliseconds: 600));
    final settled = _proMarker(tester);
    expect(settled.lat, closeTo(-4.3200, 1e-6));
    expect(settled.lng, closeTo(15.3200, 1e-6));

    // ── Deuxième transition : déplacement en longitude uniquement ───────
    repo.location = _location(-4.3200, 15.3600);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    final lngOnly = _proMarker(tester);
    expect(lngOnly.lat, closeTo(-4.3200, 1e-6)); // latitude inchangée
    expect(lngOnly.lng, greaterThan(15.3200)); // longitude interpolée
    expect(lngOnly.lng, lessThan(15.3600));

    // ── Troisième transition pendant l’animation : reprise sans saut ────
    repo.location = _location(-4.3600, 15.3800);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final restarted = _proMarker(tester);
    // La reprise part de la position courante, donc reste au-dessus de -4.3600.
    expect(restarted.lat, greaterThan(-4.3600));
    expect(restarted.lat, lessThan(-4.3200));

    await _unmount(tester);
  });
}
