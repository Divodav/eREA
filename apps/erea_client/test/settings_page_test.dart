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

Widget _page({Product product = Product.client, TextScaler? textScaler}) {
  final controller = AppController(product, _Repo());
  controller.emit(const AppState(ready: true, onboardingSeen: true));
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
      home: const SettingsPage(),
    ),
  );
}

void main() {
  testWidgets('affiche les réglages essentiels', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pump();

    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('PRÉFÉRENCES'), findsOneWidget);
    expect(find.text('Activer les notifications'), findsOneWidget);
    expect(find.text('Autorisations du téléphone'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('Changer le mot de passe'), findsOneWidget);
    expect(find.text('Conditions et confidentialité'), findsOneWidget);
    expect(find.text('Se déconnecter'), findsOneWidget);
    expect(find.text('Supprimer mon compte'), findsOneWidget);
    expect(find.textContaining('2.0.0'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le pied de page est adapté au produit', (tester) async {
    await tester.pumpWidget(_page(product: Product.pro));
    await tester.pump();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pump();

    expect(find.text('eREA Pro · Kinshasa'), findsOneWidget);
    expect(find.textContaining('Mise à jour '), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_page(textScaler: const TextScaler.linear(1.8)));
    await tester.pump();

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
