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
  controller.emit(
    const AppState(
      ready: true,
      onboardingSeen: true,
      settings: {'support_phone': '+243900000000'},
    ),
  );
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
      home: const HelpPage(),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(page);
  await tester.pump();
}

void main() {
  testWidgets('affiche le support et la FAQ client', (tester) async {
    await _pump(tester, _page());

    expect(find.text('Un problème ? Parlons-en.'), findsOneWidget);
    expect(find.text('Discuter sur WhatsApp'), findsOneWidget);
    expect(find.text('Questions fréquentes'), findsOneWidget);
    expect(find.text('Comment se passe le paiement ?'), findsOneWidget);
    expect(find.text('Signaler un problème'), findsOneWidget);
    expect(find.textContaining('7j/7'), findsNothing);
    expect(find.textContaining('24 communes'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('la FAQ client peut être ouverte', (tester) async {
    await _pump(tester, _page());

    await tester.tap(find.text('Comment se passe le paiement ?'));
    await tester.pump();

    expect(
      find.textContaining('Vous réglez directement le professionnel'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le support Pro affiche ses questions', (tester) async {
    await _pump(tester, _page(product: Product.pro));

    expect(find.text('Espace Pro'), findsOneWidget);
    expect(
      find.text('Pourquoi ne puis-je pas passer en Live ?'),
      findsOneWidget,
    );
    expect(
      find.text('Comment fonctionne la commission eREA ?'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reste lisible en grand texte sur petit écran', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(tester, _page(textScaler: const TextScaler.linear(1.8)));

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
