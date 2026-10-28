import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_mobile/src/common_pages.dart';
import 'package:erea_mobile/src/controller.dart';
import 'package:erea_mobile/src/domain.dart';
import 'package:erea_mobile/src/repository.dart';
import 'package:erea_mobile/src/ui.dart';

class _NoNetworkSupabase extends Fake implements SupabaseClient {}

void main() {
  testWidgets(
    'auth and manual map remain usable on narrow phones with enlarged text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = _NoNetworkSupabase();
      final controller = AppController(Product.client, EreaRepository(db));
      Widget wrap(Widget child) => BlocProvider.value(
        value: controller,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: child,
        ),
      );
      await tester.pumpWidget(wrap(const AuthPage(register: true)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Nom complet'), findsOneWidget);
      await tester.pumpWidget(
        wrap(const Scaffold(body: EreaMap(lat: -4.3, lng: 15.3))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await controller.close();
      });
    },
  );
}
