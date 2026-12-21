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
  final List<int> requestedOffsets = [];

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> publishedReviewsPage({
    required int offset,
    int size = 100,
  }) async {
    requestedOffsets.add(offset);
    if (offset >= entries.length) return [];
    final end = offset + size < entries.length ? offset + size : entries.length;
    return entries.sublist(offset, end);
  }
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
  testWidgets('calcule la synthèse au-delà de 100 avis', (tester) async {
    final repo = _ReviewsRepository([
      for (var i = 0; i < 205; i++)
        {
          'id': 'review-$i',
          'rating': i < 100 ? 5 : 3,
          'comment': '',
          'tags': const [],
          'status': 'published',
          'created_at': '2026-11-15T10:00:00Z',
        },
    ]);
    await _pump(tester, _page(repo));

    expect(repo.requestedOffsets, [0, 100, 200]);
    expect(find.text('205 avis'), findsOneWidget);
    expect(find.text('4,0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    // Synthèse : moyenne des seuls avis publiés (5 + 3) / 2.
    expect(find.text('4,0'), findsOneWidget);
    expect(find.text('2 avis'), findsOneWidget);
    expect(find.text('Ce que vos clients apprécient'), findsOneWidget);
    expect(find.text('Travail soigné · 1'), findsOneWidget);
    // Cartes : commentaire cité, tags, sans texte de remplissage.
    expect(
      find.text('« Travail très soigné, je recommande. »'),
      findsOneWidget,
    );
    expect(find.text('Travail soigné'), findsOneWidget);
    expect(find.text('Je recommande'), findsOneWidget);
    expect(find.text('Aucun commentaire'), findsNothing);
    expect(find.text('Prestation vérifiée'), findsNWidgets(2));
    expect(find.textContaining('Avis masqué'), findsNothing);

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

    expect(find.textContaining('Cinq étoiles'), findsOneWidget);
    expect(find.textContaining('Trois étoiles'), findsNothing);

    await tester.tap(find.text('3 ★ et moins'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Trois étoiles'), findsOneWidget);
    expect(find.textContaining('Cinq étoiles'), findsNothing);

    await tester.tap(find.text('Avec commentaire'));
    await tester.pump();
    expect(find.textContaining('Cinq étoiles'), findsOneWidget);
    expect(find.textContaining('Trois étoiles'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('filtre précisément la note choisie dans la répartition', (
    tester,
  ) async {
    final repo = _ReviewsRepository([
      for (final rating in [2, 3])
        {
          'id': 'review-$rating',
          'rating': rating,
          'comment': 'Avis $rating étoiles',
          'tags': const [],
          'status': 'published',
          'created_at': '2026-11-15T10:00:00Z',
        },
    ]);
    await _pump(tester, _page(repo));

    final row = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == '2 étoiles : 1 avis',
    );
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('2 ★'), findsOneWidget);
    expect(find.textContaining('« Avis 2 étoiles »'), findsOneWidget);
    expect(find.textContaining('« Avis 3 étoiles »'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche un état vide explicite', (tester) async {
    await _pump(tester, _page(_ReviewsRepository([])));

    expect(find.text('Aucun avis pour le moment'), findsOneWidget);
    expect(find.text('Tous'), findsNothing);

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
