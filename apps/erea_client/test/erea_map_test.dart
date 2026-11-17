import 'package:erea_mobile/src/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  testWidgets('la carte indicative remonte un point au toucher', (
    tester,
  ) async {
    LatLng? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ReaTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 300,
              child: EreaMap(onTap: (point) => selected = point),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(EreaMap));
    await tester.pump();

    expect(selected, isNotNull);
    expect(selected!.latitude, closeTo(-4.325, 0.02));
    expect(selected!.longitude, closeTo(15.3222, 0.02));
  });
}
