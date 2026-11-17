import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/pro_pages.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

class _ReviewsRepository extends EreaRepository {
  _ReviewsRepository(this.entries) : super(_FakeSupabase());

  final List<Json> entries;

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async => entries;
}

Widget _page(_ReviewsRepository repo, {TextScaler? textScaler}) {
  final controller = AppController(Product.pro, repo);
  controller.emit(
    const AppState(
      ready: true,
      onboardingSeen: true,
      professional: {'verification_status': 'approved'},
    ),
  );
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.dark,
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: const ReviewsPage(),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('affiche uniquement les avis publiés et leurs tags', (
    tester,
  ) async {
    final repo = _ReviewsRepository([
      {
        'id': 'review-1',
        'rating': 5,
        'comment': 'Travail très soigné, je recommande.',
        'tags': const ['Ponctuel', 'Soigné', 'Recommandé'],
        'status': 'published',
        'created_at': '2026-11-15T10:00:00Z',
      },
      {
        'id': 'review-2',
        'rating': 3,
        'comment': '',
        'tags': const [],
        'status': 'published',
        'created_at': '2026-11-14T10:00:00Z',
      },
      {
        'id': 'review-3',
        'rating': 5,
        'comment': 'Avis masqué',
        'tags': const [],
        'status': 'hidden',
        'created_at': '2026-11-13T10:00:00Z',
      },
    ]);
    await _pump(tester, _page(repo));

    expect(find.text('Avis clients'), findsOneWidget);
    expect(find.text('Les retours de vos clients.'), findsOneWidget);
    expect(find.text('Travail très soigné, je recommande.'), findsOneWidget);
    expect(find.text('Travail soigné'), findsOneWidget);
    expect(find.text('Je recommande'), findsOneWidget);
    expect(find.text('Aucun commentaire'), findsOneWidget);
    expect(find.text('Client eREA · Prestation terminée'), findsNWidgets(2));
    expect(find.text('Avis masqué'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('filtre les avis par note', (tester) async {
    final repo = _ReviewsRepository([
      {
        'id': 'review-1',
        'rating': 5,
        'comment': 'Cinq étoiles',
        'tags': const [],
        'status': 'published',
        'created_at': '2026-11-15T10:00:00Z',
      },
      {
        'id': 'review-2',
        'rating': 3,
        'comment': 'Trois étoiles',
        'tags': const [],
        'status': 'published',
        'created_at': '2026-11-14T10:00:00Z',
      },
    ]);
    await _pump(tester, _page(repo));

    await tester.tap(find.text('5 ★'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Cinq étoiles'), findsOneWidget);
    expect(find.text('Trois étoiles'), findsNothing);

    await tester.tap(find.text('3 ★ et moins'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Trois étoiles'), findsOneWidget);
    expect(find.text('Cinq étoiles'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche un état vide explicite', (tester) async {
    await _pump(tester, _page(_ReviewsRepository([])));

    expect(find.text('Aucun avis pour le moment'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _page(
        _ReviewsRepository([
          {
            'id': 'review-1',
            'rating': 5,
            'comment': 'Travail très soigné, je recommande.',
            'tags': const ['Ponctuel', 'Soigné', 'Recommandé'],
            'status': 'published',
            'created_at': '2026-11-15T10:00:00Z',
          },
        ]),
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
