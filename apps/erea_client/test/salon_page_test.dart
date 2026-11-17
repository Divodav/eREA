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

class _SalonRepository extends EreaRepository {
  _SalonRepository(this.entries) : super(_FakeSupabase());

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

Widget _page({
  required _SalonRepository repo,
  Json? currentOrder,
  TextScaler? textScaler,
}) {
  final controller = AppController(Product.pro, repo);
  controller.emit(
    AppState(
      ready: true,
      onboardingSeen: true,
      professional: const {
        'active_currency': 'CDF',
        'verification_status': 'approved',
      },
      orders: currentOrder == null ? const [] : [currentOrder],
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
      home: const SalonPage(),
    ),
  );
}

Json _salon({bool active = true}) => {
  'id': 'salon-1',
  'name': 'Salon Aïcha',
  'address': '12, avenue de la Paix, Gombe',
  'lat': -4.325,
  'lng': 15.3222,
  'photos': const [],
  'share_opening': true,
  'is_active': active,
  'hours': {
    'Lun': {'open': true, 'start': '08:00', 'end': '17:00'},
    'Dim': {'open': false, 'start': '09:00', 'end': '18:00'},
  },
};

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  testWidgets('affiche le salon et ses horaires', (tester) async {
    await _pump(tester, _page(repo: _SalonRepository([_salon()])));

    expect(find.text('Mon salon'), findsOneWidget);
    expect(find.text('Salon actif'), findsOneWidget);
    expect(find.text('Salon Aïcha'), findsOneWidget);
    expect(find.text('12, avenue de la Paix, Gombe'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('HORAIRES'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('HORAIRES'), findsOneWidget);
    expect(find.text('Lundi'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('17:00'), findsOneWidget);
    expect(find.text('Enregistrer le salon'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sans salon, affiche le mode domicile', (tester) async {
    await _pump(tester, _page(repo: _SalonRepository([])));

    expect(find.text('Salon actif'), findsOneWidget);
    expect(
      find.text('Sans salon, vous recevez uniquement les demandes à domicile.'),
      findsOneWidget,
    );
    expect(find.text('Enregistrer sans salon'), findsOneWidget);
    expect(find.text('Nom du salon'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bloque l’enregistrement pendant une mission', (tester) async {
    await _pump(
      tester,
      _page(
        repo: _SalonRepository([_salon()]),
        currentOrder: {
          'id': 'order-1',
          'status': 'in_progress',
          'service_type': 'coiffure_homme',
        },
      ),
    );

    expect(
      find.text('Le salon ne peut pas être modifié pendant une mission.'),
      findsOneWidget,
    );
    final button = tester.widget<ReaButton>(find.byType(ReaButton).last);
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('valide le nom du salon', (tester) async {
    await _pump(tester, _page(repo: _SalonRepository([_salon()])));

    final name = find.byType(TextFormField).first;
    await tester.enterText(name, '');
    await tester.pump();
    await tester.tap(find.byType(ReaButton).last);
    await tester.pumpAndSettle();

    expect(find.text('Indiquez le nom du salon.'), findsOneWidget);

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
        repo: _SalonRepository([_salon()]),
        textScaler: const TextScaler.linear(1.8),
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
