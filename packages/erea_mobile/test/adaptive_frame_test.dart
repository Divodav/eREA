import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app() => MaterialApp(
  builder: (context, child) => ReaAdaptiveFrame(child: child!),
  home: Builder(
    builder: (context) => Scaffold(
      body: SizedBox.expand(
        key: const Key('page'),
        child: Text('${MediaQuery.sizeOf(context).width.round()}'),
      ),
    ),
  ),
);

void main() {
  Future<void> sized(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
  }

  testWidgets('téléphone : plein écran, rien ne change', (tester) async {
    await sized(tester, const Size(393, 852));
    expect(tester.getSize(find.byKey(const Key('page'))).width, 393);
    expect(find.text('393'), findsOneWidget);
  });

  testWidgets('tablette portrait : colonne centrée de 480', (tester) async {
    await sized(tester, const Size(800, 1280));
    final rect = tester.getRect(find.byKey(const Key('page')));
    expect(rect.width, ReaAdaptiveFrame.columnWidth);
    expect(rect.left, (800 - 480) / 2);
    // Les écrans voient la largeur de la colonne, pas celle de la tablette.
    expect(find.text('480'), findsOneWidget);
  });

  testWidgets('iPad / tablette en paysage : colonne centrée', (tester) async {
    await sized(tester, const Size(1366, 1024));
    final rect = tester.getRect(find.byKey(const Key('page')));
    expect(rect.width, 480);
    expect(rect.height, 1024);
    expect(rect.center.dx, 683);
  });
}
