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

Widget _app(
  Widget page, {
  Product product = Product.client,
  TextScaler? textScaler,
}) {
  final controller = AppController(product, _Repo());
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: product == Product.pro ? ReaTheme.dark : ReaTheme.light,
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: page,
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(widget);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  testWidgets('onboarding client : première slide et navigation', (
    tester,
  ) async {
    await _pump(tester, _app(const OnboardingPage()));

    expect(find.text('La beauté vient à vous'), findsOneWidget);
    expect(find.text('Passer'), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Suivez chaque étape'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('onboarding Pro affiche son propre parcours', (tester) async {
    await _pump(tester, _app(const OnboardingPage(), product: Product.pro));

    expect(find.text('Plus de clients, moins de recherche'), findsOneWidget);
    expect(find.textContaining('ESPACE PROFESSIONNEL'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('onboarding lisible en grand texte sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _app(const OnboardingPage(), textScaler: const TextScaler.linear(1.8)),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('auth : connexion et bascule inscription', (tester) async {
    await _pump(tester, _app(const AuthPage()));

    expect(find.text('Bon retour'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Inscription'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);

    await tester.tap(find.text('Inscription'));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Créer votre compte'), findsOneWidget);
    expect(find.text('Nom complet'), findsOneWidget);
    // Numéro WhatsApp obligatoire aussi pour le client.
    expect(find.text('Téléphone WhatsApp (+243)'), findsOneWidget);
    expect(find.text('Créer mon compte'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('inscription client refusée sans numéro WhatsApp', (
    tester,
  ) async {
    await _pump(tester, _app(const AuthPage()));
    await tester.tap(find.text('Inscription'));
    await tester.pump(const Duration(milliseconds: 250));

    await tester.ensureVisible(find.text('Créer mon compte'));
    await tester.tap(find.text('Créer mon compte'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Numéro invalide'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('auth lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _app(const AuthPage(), textScaler: const TextScaler.linear(1.8)),
    );

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
