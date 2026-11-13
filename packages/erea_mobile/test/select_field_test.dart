import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:erea_mobile/src/ui.dart';

void main() {
  testWidgets('SelectField displays cleanly and opens bottom sheet selector on tap', (tester) async {
    String selected = 'opt2';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SelectField<String>(
              label: 'Motif du signalement',
              value: selected,
              icon: Icons.help_outline_rounded,
              sheetTitle: 'Choisir un motif',
              options: const [
                SelectOption(
                  value: 'opt1',
                  label: 'Prestataire absent ou en retard',
                  subtitle: 'Le professionnel ne s’est pas présenté',
                  icon: Icons.schedule_rounded,
                ),
                SelectOption(
                  value: 'opt2',
                  label: 'Montant incorrect',
                  subtitle: 'Le prix exigé ne correspond pas',
                  icon: Icons.payments_outlined,
                ),
              ],
              onChanged: (val) {
                setState(() => selected = val);
              },
            ),
          ),
        ),
      ),
    );

    // Initial state: shows "Montant incorrect"
    expect(find.text('Montant incorrect'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

    // Tap to open bottom sheet
    await tester.tap(find.text('Montant incorrect'));
    await tester.pumpAndSettle();

    // Verify modal bottom sheet content
    expect(find.text('Choisir un motif'), findsOneWidget);
    expect(find.text('Prestataire absent ou en retard'), findsOneWidget);
    expect(find.text('Le professionnel ne s’est pas présenté'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget); // opt2 is selected

    // Tap opt1 to switch selection
    await tester.tap(find.text('Prestataire absent ou en retard'));
    await tester.pumpAndSettle();

    // Bottom sheet is closed, value is now opt1
    expect(selected, equals('opt1'));
    expect(find.text('Prestataire absent ou en retard'), findsOneWidget);
  });
}
