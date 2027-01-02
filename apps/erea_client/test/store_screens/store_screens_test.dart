// Rendu des vrais écrans eREA pour les fiches App Store (données d'exemple).
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:erea_mobile/src/app.dart';
import 'package:erea_mobile/src/client_pages.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/order_page.dart';
import 'package:erea_mobile/src/pro_pages.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _GoTrue extends Fake implements GoTrueClient {
  @override
  User? get currentUser => const User(
    id: 'me',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01',
  );
}

class _Channel extends Fake implements RealtimeChannel {
  @override
  dynamic noSuchMethod(Invocation invocation) => this;
}

class _Db extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _GoTrue();
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #channel) return _Channel();
    if (invocation.memberName == #removeChannel) return Future.value('ok');
    return super.noSuchMethod(invocation);
  }
}

String _ago(Duration d) =>
    DateTime.now().toUtc().subtract(d).toIso8601String();

Json _order(
  String id,
  String service,
  int price,
  Duration ago, {
  String status = 'completed',
  String travel = 'pro_moves',
}) => {
  'id': id,
  'status': status,
  'service_type': service,
  'travel_option': travel,
  'currency': 'CDF',
  'base_price': price - 3000,
  'travel_price': 3000,
  'night_surcharge': 0,
  'distance_km': 1.5,
  'estimated_price': price,
  'commission_rate': 0.2,
  'commission_amount': price * 0.2,
  'client_id': 'me',
  'pro_id': 'me',
  'created_at': _ago(ago),
  'accepted_at': _ago(ago),
  'started_at': _ago(ago),
  'completed_at': status == 'completed' ? _ago(ago) : null,
};

final _orders = [
  _order('o1', 'nails', 18000, const Duration(minutes: 40)),
  _order('o2', 'coiffure_homme', 13000, const Duration(minutes: 95)),
  _order('o3', 'makeup', 33000, const Duration(days: 2)),
  _order('o4', 'nails', 15000, const Duration(days: 4), travel: 'client_moves'),
  _order('o5', 'coiffure_homme', 13000, const Duration(days: 6)),
];

class _Repo extends EreaRepository {
  _Repo({this.order}) : super(_Db());
  final Json? order;

  @override
  String get uid => 'me';

  @override
  Future<List<Json>> history({
    int offset = 0,
    int size = 25,
    String? status,
  }) async => offset > 0 ? [] : _orders;

  @override
  Future<List<Json>> publishedReviewsPage({
    required int offset,
    int size = 100,
  }) async => offset > 0
      ? []
      : [
          for (final r in const [
            (5, 'Travail très soigné, je recommande.', ['Ponctuel', 'Soigné']),
            (5, 'À l’heure et très agréable.', ['Ponctuel', 'Propre']),
            (4, 'Beau résultat, merci.', ['Soigné']),
            (5, '', ['Propre', 'Soigné']),
          ])
            {
              'id': '${r.$2}${r.$1}',
              'rating': r.$1,
              'comment': r.$2,
              'tags': r.$3,
              'status': 'published',
              'created_at': _ago(const Duration(days: 3)),
            },
        ];

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async => switch (table) {
    'service_tariffs' => const [
      {'service_type': 'coiffure_homme', 'price_cdf': 10000, 'is_active': true},
      {'service_type': 'nails', 'price_cdf': 15000, 'is_active': true},
      {'service_type': 'makeup', 'price_cdf': 30000, 'is_active': true},
    ],
    'pro_services' => const [
      {'service_type': 'coiffure_homme', 'currency': 'CDF', 'base_price': 10000, 'is_active': true},
      {'service_type': 'nails', 'currency': 'CDF', 'base_price': 15000, 'is_active': true},
    ],
    'orders' => order == null ? _orders : [order!],
    'order_events' => [
      {'status': 'pending', 'created_at': _ago(const Duration(minutes: 30))},
      {'status': 'accepted', 'created_at': _ago(const Duration(minutes: 28))},
      {'status': 'in_progress', 'created_at': _ago(const Duration(minutes: 5))},
    ],
    _ => <Json>[],
  };

  @override
  Future<dynamic> rpc(String name, [Json parameters = const {}]) async =>
      switch (name) {
        'refresh_order' => order,
        'order_contact' => {
          'full_name': 'Grâce Mbuyi',
          'phone_number': '+243900000000',
        },
        _ => null,
      };
}

class _Quiet extends AppController {
  _Quiet(super.product, super.repository);
  @override
  Future<void> refresh({bool forceWait = false}) async {}
}

Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader('${family['family']}');
    for (final font in family['fonts'] as List) {
      loader.addFont(rootBundle.load('${font['asset']}'));
    }
    await loader.load();
  }
}

const _devices = {
  // Taille logique, densité : iPhone 6,9", iPhone 6,3" et iPad 13".
  'iphone69': (Size(440, 894), 3.0),
  'ipad13': (Size(1032, 1320), 2.0),
};

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  setUp(() {
    final messenger = binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  AppController controller(Product product, {Json? order}) {
    final c = _Quiet(product, _Repo(order: order));
    c.emit(
      c.state.copy(
        ready: true,
        onboardingSeen: true,
        profileLoaded: true,
        professionalLoaded: true,
        settingsLoaded: true,
        ordersLoaded: true,
        offersLoaded: true,
        notificationsLoaded: true,
        profile: {
          'id': 'me',
          'role': product == Product.pro ? 'pro' : 'client',
          'full_name': product == Product.pro ? 'Grâce Mbuyi' : 'Aïcha Mbala',
          'phone_number': '+243900000000',
        },
        professional: product == Product.pro
            ? {
                'verification_status': 'approved',
                'is_live': true,
                'wallet_eligible': true,
                'active_currency': 'CDF',
              }
            : null,
        settings: const {'commission_rate': 0.2},
        orders: order == null ? _orders : [order],
      ),
    );
    return c;
  }

  Json quote() {
    final now = DateTime.now().toUtc();
    return {
      'id': 'q',
      'service_type': 'nails',
      'travel_option': 'pro_moves',
      'currency': 'CDF',
      'base_price': 15000,
      'travel_price': 3000,
      'night_surcharge': 0,
      'total': 18000,
      'distance_km': 1.5,
      'address': 'Avenue de la Paix, Gombe',
      'landmark': 'Portail vert',
      'created_at': now.toIso8601String(),
      'expires_at': now.add(const Duration(minutes: 2)).toIso8601String(),
    };
  }

  final inProgress = _order(
    'o9', 'nails', 18000, const Duration(minutes: 30), status: 'in_progress');

  final screens = <String, (Product, Json?, Widget Function())>{
    'client_accueil': (Product.client, null, () => const AppShell()),
    'client_devis': (Product.client, null, () => QuotePage(quote())),
    'client_commande': (Product.client, inProgress, () => const OrderPage('o9')),
    'client_activite': (Product.client, null, () => const Scaffold(body: HistoryPage())),
    'client_avis': (Product.client, _orders.first, () => const OrderPage('o1')),
    'client_profil': (Product.client, null, () => const Scaffold(body: ProfilePage())),
    'pro_accueil': (Product.pro, null, () => const AppShell()),
    'pro_demande': (
      Product.pro,
      null,
      () => Scaffold(
        body: OfferOverlay({
          'id': 'f',
          'service_type': 'nails',
          'travel_option': 'pro_moves',
          'distance_km': 1.5,
          'amount': 18000,
          'commission_rate': 0.2,
          'commission_amount': 3600,
          'currency': 'CDF',
          'expires_at': DateTime.now()
              .add(const Duration(seconds: 28))
              .toIso8601String(),
        }),
      ),
    ),
    'pro_services': (Product.pro, null, () => const ServicesPage()),
    'pro_avis': (Product.pro, null, () => const ReviewsPage()),
    'pro_activite': (Product.pro, null, () => const Scaffold(body: HistoryPage())),
    'pro_profil': (Product.pro, null, () => const Scaffold(body: ProfilePage())),
  };

  for (final device in _devices.entries) {
    for (final screen in screens.entries) {
      testWidgets('${device.key} ${screen.key}', (tester) async {
        final (size, ratio) = device.value;
        final (product, order, build) = screen.value;
        tester.view.physicalSize = size * ratio;
        tester.view.devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        debugDisableShadows = false;
        final c = controller(product, order: order);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: BlocProvider<AppController>.value(
              value: c,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: const Locale('fr'),
                supportedLocales: const [Locale('fr')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: product == Product.pro ? ReaTheme.dark : ReaTheme.light,
                home: build(),
              ),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 250));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
        }
        await tester.pump(const Duration(milliseconds: 250));
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: ratio);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/store/${device.key}_${screen.key}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        });
        while (tester.takeException() != null) {}
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(c.close);
        debugDisableShadows = true;
      });
    }
  }
}
