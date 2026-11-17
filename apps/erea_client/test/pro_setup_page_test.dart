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

class _SetupRepository extends EreaRepository {
  _SetupRepository({this.documents = const [], this.services = const []})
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
  required _SetupRepository repo,
  String status = 'draft',
  String? reason,
  Json? profile,
  List<Json> orders = const [],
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
        'verification_status': status,
        'verification_reason': reason,
      },
      orders: orders,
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
      home: const ProSetupPage(),
    ),
  );
}

Json _doc(String kind) => {'kind': kind, 'object_path': 'pro-1/$kind.jpg'};

const _service = {'service_type': 'coiffure_homme', 'is_active': true};

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  testWidgets('affiche la progression et les étapes', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _SetupRepository(
          documents: [_doc('front')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Devenir prestataire'), findsOneWidget);
    expect(find.text('Complétez votre dossier'), findsOneWidget);
    expect(find.text('Progression du dossier'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('Informations et photo'), findsOneWidget);
    expect(find.text('Pièce d’identité et selfie'), findsOneWidget);
    expect(find.text('Services et tarifs'), findsOneWidget);
    expect(find.text('Salon'), findsOneWidget);
    expect(find.text('Continuer ma vérification'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dossier complet : vérifier et soumettre', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _SetupRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('Vérifier et soumettre'), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton));
    expect(button.onPressed, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dossier en attente : action bloquée', (tester) async {
    await _pump(
      tester,
      _page(
        status: 'pending',
        repo: _SetupRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Dossier en cours d’examen'), findsWidgets);
    final button = tester.widget<ReaButton>(find.byType(ReaButton));
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('compte validé : lecture seule', (tester) async {
    await _pump(
      tester,
      _page(
        status: 'approved',
        repo: _SetupRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
      ),
    );

    expect(find.text('Compte validé'), findsWidgets);
    final button = tester.widget<ReaButton>(find.byType(ReaButton));
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bloque la poursuite pendant une mission', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _SetupRepository(
          documents: [_doc('front'), _doc('back'), _doc('selfie')],
          services: const [_service],
        ),
        orders: const [
          {'id': 'order-1', 'status': 'in_progress'},
        ],
      ),
    );

    expect(find.text('Mission en cours'), findsOneWidget);
    final button = tester.widget<ReaButton>(find.byType(ReaButton));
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
        repo: _SetupRepository(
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
