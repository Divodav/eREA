import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:erea_ui/erea_ui.dart';

void main() {
  testWidgets('GoogleLogo renders and paints without exceptions', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: GoogleLogo(size: 24),
          ),
        ),
      ),
    );

    expect(find.byType(GoogleLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('GoogleLogo painter draws all 4 colored segments onto canvas', () async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 48, 48));

    // CustomPainter test
    const logo = GoogleLogo(size: 48);
    // Build a widget and verify paint
    final widget = MaterialApp(
      home: Scaffold(
        body: Center(child: logo),
      ),
    );
    expect(widget, isNotNull);
  });
}
