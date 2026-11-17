import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:erea_ui/erea_ui.dart';

void main() {
  testWidgets('GoogleLogo renders and paints without exceptions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: GoogleLogo(size: 24))),
      ),
    );

    expect(find.byType(GoogleLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GoogleLogo painter renders all 4 colored segments', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: GoogleLogo(size: 48))),
      ),
    );

    final customPaint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(GoogleLogo),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(customPaint.painter, isNotNull);

    final canvas = TestRecordingCanvas();
    customPaint.painter!.paint(canvas, const Size(48, 48));

    final pathPaints = canvas.invocations
        .where((call) => call.invocation.memberName == #drawPath)
        .map((call) => call.invocation.positionalArguments[1] as Paint)
        .toList();
    expect(pathPaints, hasLength(4));
    expect(
      pathPaints.map((paint) => paint.color.toARGB32()),
      orderedEquals([0xFF4285F4, 0xFF34A853, 0xFFFBBC05, 0xFFEA4335]),
    );
  });
}
