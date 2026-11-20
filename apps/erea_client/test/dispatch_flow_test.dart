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

/// Dépôt en mémoire couvrant le parcours de dispatch : recherche, devis,
/// confirmation puis rafraîchissement du statut de la commande.
class _DispatchRepository extends EreaRepository {
  _DispatchRepository() : super(_FakeSupabase());

  Json order = const {};
  Json? proLocation;
  Json? contact;
  Json? profile;
  Json? salon;
  Duration searchDelay = Duration.zero;
  bool confirmFails = false;
  int confirmCalls = 0;

  @override
  Future<dynamic> edge(String name, Json body) async {
    if (name == 'discover-providers') {
      if (searchDelay > Duration.zero) {
        await Future<void>.delayed(searchDelay);
      }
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
      final now = DateTime.now().toUtc();
      return {
        'id': 'quote-1',
        'service_type': body['service_type'],
        'travel_option': body['travel_option'],
        'currency': body['currency'],
        'base_price': 10000,
        'distance_km': 2.4,
        'travel_price': 3200,
        'night_surcharge': 0,
        'total': 13200,
        'created_at': now.toIso8601String(),
        'expires_at':
            now.add(const Duration(minutes: 2)).toIso8601String(),
        'address': body['address'],
        'landmark': '',
      };
    }
    return null;
  }

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async {
    if (name == 'confirm_order') {
      confirmCalls += 1;
      if (confirmFails) throw Exception('confirm_order indisponible');
      return {'id': 'order-1'};
    }
    if (name == 'refresh_order') return order;
    if (name == 'progress_order') return true;
    if (name == 'order_contact') return contact;
    return null;
  }

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    if (table == 'orders') return order.isEmpty ? const [] : [order];
    if (table == 'order_locations') {
      return proLocation == null ? const [] : [proLocation!];
    }
    if (table == 'profiles') return profile == null ? const [] : [profile!];
    if (table == 'salons') return salon == null ? const [] : [salon!];
    return const [];
  }
}

Json _order({required String status, DateTime? expiresAt, String? arrivedAt}) {
  final now = DateTime.now().toUtc();
  return {
    'id': 'order-1',
    'status': status,
    'service_type': 'coiffure_homme',
    'travel_option': 'pro_moves',
    'currency': 'CDF',
    'base_price': 10000,
    'travel_price': 3200,
    'night_surcharge': 0,
    'estimated_price': 13200,
    'commission_rate': 0.2,
    'commission_amount': 2640,
    'pro_id': 'pro-1',
    'salon_id': null,
    'arrived_at': arrivedAt,
    'created_at': now.subtract(const Duration(minutes: 1)).toIso8601String(),
    'search_expires_at': (expiresAt ?? now.add(const Duration(minutes: 3)))
        .toIso8601String(),
  };
}

Widget _page(_DispatchRepository repository) {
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

void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Démarre la page, laisse la recherche et le devis se terminer, puis
/// confirme la commande pour entrer en phase de dispatch.
Future<void> _startDispatch(WidgetTester tester, _DispatchRepository repo) async {
  await tester.pumpWidget(_page(repo));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));

  expect(find.text('Confirmer la commande'), findsOneWidget);
  await tester.tap(find.text('Confirmer la commande'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

/// Extrait la valeur du compte à rebours circulaire (format M:SS).
int _countdownSeconds(WidgetTester tester) {
  final texts = tester.widgetList<Text>(find.byType(Text));
  for (final text in texts) {
    final match = RegExp(r'^(\d{1,3}):(\d{2})$').firstMatch(text.data ?? '');
    if (match != null) {
      return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
    }
  }
  fail('Compte à rebours introuvable dans la vue de dispatch.');
}

/// Démonte l’arbre pour annuler les timers de polling avant la fin du test.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('recherche : squelettes shimmer visibles pendant le chargement', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()
      ..searchDelay = const Duration(milliseconds: 250)
      ..order = _order(status: 'pending');

    await tester.pumpWidget(_page(repo));
    await tester.pump();
    // La recherche est en vol (250 ms) : les squelettes doivent être affichés.
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.byType(ReaSkeleton), findsWidgets);

    // Fin de la recherche : les squelettes laissent place aux résultats.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ReaSkeleton), findsNothing);
    expect(find.text('Confirmer la commande'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('countdown dispatch : décompte et resynchronisation', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()
      ..order = _order(status: 'pending');

    await _startDispatch(tester, repo);

    expect(find.text('RECHERCHE EN COURS'), findsOneWidget);
    final before = _countdownSeconds(tester);
    // La fenêtre est dérivée de `search_expires_at` (≈ 3 min ici).
    expect(before, inInclusiveRange(170, 185));

    await tester.pump(const Duration(seconds: 30));
    final after = _countdownSeconds(tester);
    expect(after, inInclusiveRange(before - 31, before - 29));

    // Le polling (5 s) rafraîchit la commande sans casser le décompte.
    await tester.pump(const Duration(seconds: 5));
    expect(_countdownSeconds(tester), inInclusiveRange(after - 6, after - 4));

    await _unmount(tester);
  });

  testWidgets('transition pending → accepted : bascule en suivi', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()
      ..order = _order(status: 'pending')
      ..proLocation = {
        'order_id': 'order-1',
        'origin_lat': -4.325,
        'origin_lng': 15.322,
        'pro_lat': -4.330,
        'pro_lng': 15.310,
      }
      ..contact = {
        'full_name': 'Glofils Davin',
        'phone_number': '+243681123522',
      }
      ..profile = {
        'id': 'pro-1',
        'full_name': 'Glofils Davin',
        'avatar_url': null,
      };

    await _startDispatch(tester, repo);
    expect(find.text('RECHERCHE EN COURS'), findsOneWidget);

    // Le pro accepte entre deux rafraîchissements.
    repo.order = _order(status: 'accepted');
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('RECHERCHE EN COURS'), findsNothing);
    expect(find.text('Votre professionnel est en route !'), findsOneWidget);
    // Le suivi reste sur la carte : plus de bouton vers un écran dédié.
    expect(find.text('Voir le suivi complet'), findsNothing);
    // Les actions essentielles sont dans le panneau.
    expect(find.text('Glofils Davin'), findsOneWidget);
    expect(find.text('+243681123522'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Itinéraire'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('commande annulée : message d’expiration et relance', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()..order = _order(status: 'pending');

    await _startDispatch(tester, repo);
    expect(find.text('RECHERCHE EN COURS'), findsOneWidget);

    repo.order = _order(status: 'cancelled');
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(
      find.text('Aucun professionnel n\'a répondu dans le délai.'),
      findsOneWidget,
    );
    expect(find.text('Relancer la recherche'), findsOneWidget);
    expect(find.text('Voir la commande'), findsNothing);
    expect(find.text('Annuler la recherche'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('reprise d’un suivi existant : la carte s’ouvre en mode suivi', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()
      ..order = _order(status: 'accepted')
      ..proLocation = {
        'order_id': 'order-1',
        'origin_lat': -4.325,
        'origin_lng': 15.322,
        'pro_lat': -4.330,
        'pro_lng': 15.310,
      }
      ..contact = {
        'full_name': 'Glofils Davin',
        'phone_number': '+243681123522',
      };

    final controller = AppController(Product.client, repo);
    controller.emit(const AppState(ready: true, onboardingSeen: true));
    await tester.pumpWidget(
      BlocProvider.value(
        value: controller,
        child: MaterialApp(
          theme: ReaTheme.light,
          home: const EstimateMapPage(
            service: 'coiffure_homme',
            travel: 'pro_moves',
            currency: 'CDF',
            autoLocate: false,
            orderId: 'order-1',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Votre professionnel est en route !'), findsOneWidget);
    expect(find.text('Glofils Davin'), findsOneWidget);
    expect(find.text('Voir le suivi complet'), findsNothing);

    await _unmount(tester);
  });

  testWidgets('commande expirée : état expiré sans attente du polling', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repo = _DispatchRepository()
      ..order = _order(
        status: 'pending',
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );

    await _startDispatch(tester, repo);

    expect(
      find.text('Aucun professionnel n\'a répondu dans le délai.'),
      findsOneWidget,
    );
    expect(find.text('Annuler la recherche'), findsNothing);

    await _unmount(tester);
  });
}
