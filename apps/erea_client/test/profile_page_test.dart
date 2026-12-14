import 'package:erea_mobile/src/common_pages.dart';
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

class _FakeSupabase extends Fake implements SupabaseClient {}

class _Repo extends EreaRepository {
  _Repo() : super(_FakeSupabase());
}

Widget _page({
  Product product = Product.client,
  Json? professional,
  List<Json> notifications = const [],
  TextScaler? textScaler,
}) {
  final controller = AppController(product, _Repo());
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      profileLoaded: true,
      professionalLoaded: true,
      notificationsLoaded: true,
      profile: const {
        'full_name': 'Awa Kanku',
        'phone_number': '+243900000001',
        'avatar_path': null,
      },
      professional: professional,
      notifications: notifications,
    ),
  );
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
      home: const Scaffold(body: ProfilePage()),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(page);
  await tester.pump();
}

void main() {
  testWidgets('le profil client affiche les informations réelles', (
    tester,
  ) async {
    await _pump(
      tester,
      _page(
        notifications: [
          {'id': 'n1', 'read_at': null},
          {'id': 'n2', 'read_at': null},
          {'id': 'n3', 'read_at': '2026-11-15T08:00:00Z'},
        ],
      ),
    );

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Awa Kanku'), findsOneWidget);
    expect(find.text('+243900000001'), findsOneWidget);
    expect(find.text('Client eREA'), findsOneWidget);
    expect(find.text('Kinshasa'), findsOneWidget);
    expect(find.text('Modifier mon profil'), findsOneWidget);
    expect(find.textContaining('commandes passées'), findsNothing);
    expect(find.textContaining('vérifié'), findsNothing);
    expect(find.text('2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le profil Pro affiche le statut et les accès prestataire', (
    tester,
  ) async {
    await _pump(
      tester,
      _page(
        product: Product.pro,
        professional: {'verification_status': 'approved'},
      ),
    );

    expect(find.text('Validé'), findsWidgets);
    expect(find.text('Espace prestataire'), findsOneWidget);
    expect(find.text('Mes services et tarifs'), findsOneWidget);
    expect(find.text('Client eREA'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le profil reste lisible en grand texte sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _page(
        product: Product.pro,
        professional: {'verification_status': 'approved'},
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
