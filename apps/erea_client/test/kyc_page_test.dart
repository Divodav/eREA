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

class _KycRepository extends EreaRepository {
  _KycRepository({this.documents = const [], this.services = const []})
    : super(_FakeSupabase());

  final List<Json> documents;
  final List<Json> services;

  @override
  String get uid => 'pro-1';

  @override
  Future<List<Json>> rows(
    String table, {
    String? field,
    dynamic value,
    int limit = 100,
  }) async {
    if (table == 'pro_documents') return documents;
    if (table == 'pro_services') return services;
    return const [];
  }
}

Widget _page({
  required _KycRepository repo,
  String status = 'draft',
  String? reason,
  Json? profile,
  TextScaler? textScaler,
}) {
  final controller = AppController(Product.pro, repo);
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      profile:
          profile ??
          const {
            'full_name': 'Awa Kanku',
            'phone_number': '+243810000000',
            'avatar_path': 'pro-1/avatar.jpg',
          },
      professional: {
        'document_type': 'voter_card',
        'verification_status': status,
        'verification_reason': reason,
      },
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
      home: const KycPage(),
    ),
  );
}

Json _doc(String kind) => {'kind': kind, 'object_path': 'pro-1/$kind.jpg'};

const _service = {'service_type': 'coiffure_homme', 'is_active': true};

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('brouillon : documents et prérequis', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _KycRepository(
          documents: [_doc('front')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Vérification d’identité'), findsOneWidget);
    expect(find.text('Brouillon'), findsOneWidget);
    expect(find.text('Recto'), findsOneWidget);
    expect(find.text('Document ajouté'), findsOneWidget);
    // La carte de progression décale la liste : on compte aussi hors écran.
    expect(find.text('Photo requise', skipOffstage: false), findsNWidgets(2));
    expect(find.text('Photo de profil', skipOffstage: false), findsOneWidget);
    expect(find.text('Nom et téléphone', skipOffstage: false), findsOneWidget);
    expect(
      find.text('Au moins un service actif', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Soumettre mon dossier'), findsOneWidget);

    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('brouillon complet : soumission disponible', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dossier en attente : lecture seule', (tester) async {
    await _pump(
      tester,
      _page(
        status: 'pending',
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Dossier en cours d’examen'), findsOneWidget);
    expect(find.byType(ReaButton), findsNothing);
    expect(find.text('Contacter le support'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('identité validée : lecture seule', (tester) async {
    await _pump(
      tester,
      _page(
        status: 'approved',
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Identité validée'), findsOneWidget);
    expect(find.byType(ReaButton), findsNothing);
    expect(find.text('Soumettre mon dossier'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dossier rejeté : motif et nouvelle soumission', (tester) async {
    await _pump(
      tester,
      _page(
        status: 'rejected',
        reason: 'La photo du verso est illisible.',
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Dossier à corriger'), findsOneWidget);
    expect(find.text('La photo du verso est illisible.'), findsOneWidget);
    expect(find.text('Soumettre mon dossier'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('service manquant : action Ajouter', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
        ),
      ),
    );

    expect(find.text('Ajouter', skipOffstage: false), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNull);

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
        repo: _KycRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
