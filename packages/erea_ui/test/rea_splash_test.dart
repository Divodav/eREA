import 'package:erea_ui/erea_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('la vue de chargement garde son état et montre le message', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ReaAnimatedSplash(title: 'eREA Client')),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    final state = tester.state(find.byType(ReaAnimatedSplash));

    await tester.pumpWidget(
      MaterialApp(
        home: ReaAnimatedSplash(
          title: 'eREA Client',
          message: 'Préparation de votre espace…',
          onSignOut: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    // Même état : l'animation d'entrée ne repart pas de zéro.
    expect(tester.state(find.byType(ReaAnimatedSplash)), same(state));
    expect(find.text('Préparation de votre espace…'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le lien de déconnexion attend avant de devenir utilisable', (
    tester,
  ) async {
    var signedOut = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ReaAnimatedSplash(
          message: 'Préparation de votre espace…',
          onSignOut: () => signedOut++,
          signOutDelay: const Duration(seconds: 8),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Se déconnecter'), warnIfMissed: false);
    expect(signedOut, 0);

    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Se déconnecter'));
    expect(signedOut, 1);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
