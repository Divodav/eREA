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

Json _notification({
  required String id,
  required String title,
  String body = '',
  String? readAt,
  String target = 'order',
  String? targetId,
  String? createdAt,
}) => {
  'id': id,
  'title': title,
  'body': body,
  'read_at': readAt,
  'target': target,
  'target_id': targetId,
  'created_at': createdAt ?? DateTime.now().toUtc().toIso8601String(),
};

Widget _page(
  List<Json> notifications, {
  Product product = Product.client,
  TextScaler? textScaler,
}) {
  final controller = AppController(product, _Repo());
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      notifications: notifications,
      notificationsLoaded: true,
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
      home: const NotificationsPage(),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(page);
  await tester.pump();
}

void main() {
  testWidgets('affiche les alertes et distingue les non lues', (tester) async {
    await _pump(
      tester,
      _page([
        _notification(
          id: 'n1',
          title: 'Prestataire trouvé',
          body: 'Votre demande a été acceptée.',
        ),
        _notification(
          id: 'n2',
          title: 'Prestation terminée',
          body: 'Réglez le montant en espèces.',
          readAt: '2026-11-15T08:00:00Z',
          target: 'reviews',
        ),
      ]),
    );

    expect(find.text('1 notification non lue'), findsOneWidget);
    expect(find.text('AUJOURD’HUI'), findsOneWidget);
    expect(find.text('Prestataire trouvé'), findsOneWidget);
    expect(find.text('Prestation terminée'), findsOneWidget);
    expect(find.text('Tout lire'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le filtre Non lues masque les alertes lues', (tester) async {
    await _pump(
      tester,
      _page([
        _notification(id: 'n1', title: 'Non lue'),
        _notification(
          id: 'n2',
          title: 'Déjà lue',
          readAt: '2026-11-15T08:00:00Z',
        ),
      ]),
    );

    await tester.tap(find.text('Non lues'));
    await tester.pump();

    expect(find.text('Non lue'), findsOneWidget);
    expect(find.text('Déjà lue'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche un état vide explicite', (tester) async {
    await _pump(tester, _page([]));

    expect(find.text('Aucune notification pour le moment'), findsOneWidget);
    expect(find.text('Actualiser'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche le bon nombre de non-lues côté Pro', (tester) async {
    await _pump(
      tester,
      _page([
        _notification(id: 'n1', title: 'Nouvel avis', target: 'reviews'),
      ], product: Product.pro),
    );

    expect(find.text('1 notification non lue'), findsOneWidget);
    expect(find.text('Nouvel avis'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _page([
        _notification(
          id: 'n1',
          title: 'Prestataire trouvé',
          body: 'Votre demande a été acceptée.',
        ),
        _notification(
          id: 'n2',
          title: 'Prestation terminée',
          body: 'Réglez le montant en espèces.',
          readAt: '2026-11-15T08:00:00Z',
        ),
      ], textScaler: const TextScaler.linear(1.8)),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
