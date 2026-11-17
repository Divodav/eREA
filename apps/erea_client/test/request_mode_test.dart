import 'package:erea_mobile/src/client_pages.dart';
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

class _NoNetworkSupabase extends Fake implements SupabaseClient {}

Widget _request() {
  final controller = AppController(
    Product.client,
    EreaRepository(_NoNetworkSupabase()),
  );
  controller.emit(const AppState(ready: true, onboardingSeen: true));
  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      home: const RequestPage(service: 'coiffure_homme'),
    ),
  );
}

void main() {
  testWidgets('le choix du mode ne demande aucune adresse', (tester) async {
    await tester.pumpWidget(_request());
    await tester.pump();

    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Le professionnel vient chez moi'), findsOneWidget);
    expect(find.text('Je me rends au salon'), findsOneWidget);
    expect(find.text('Voir l’estimation'), findsOneWidget);
  });

  testWidgets('le mode salon peut être sélectionné', (tester) async {
    await tester.pumpWidget(_request());
    await tester.pump();

    await tester.tap(find.text('Je me rends au salon'));
    await tester.pump();

    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Voir l’estimation'), findsOneWidget);
  });
}
