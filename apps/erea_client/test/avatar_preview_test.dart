import 'dart:convert';
import 'dart:typed_data';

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

final _avatarBytes = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAE0lEQVR4nGP8f4QBK2DCLjxYJQBk6AHT+eEc4QAAAABJRU5ErkJggg==',
  ),
);

Widget _page() {
  final controller = AppController(Product.client, _Repo());
  controller.emit(const AppState(ready: true, onboardingSeen: true));

  return BlocProvider.value(
    value: controller,
    child: MaterialApp(
      theme: ReaTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AvatarPreviewPage(
                      imageBytes: _avatarBytes,
                    ),
                  ),
                );
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('aperçu avatar : confirmation', (tester) async {
    await tester.pumpWidget(_page());
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Aperçu de la photo'), findsOneWidget);
    expect(find.text('Votre photo de profil'), findsOneWidget);
    expect(find.text('Utiliser cette photo'), findsOneWidget);
    expect(find.text('Reprendre le cadrage'), findsOneWidget);

    await tester.tap(find.text('Utiliser cette photo'));
    await tester.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
  });

  testWidgets('aperçu avatar : retour au cadrage', (tester) async {
    await tester.pumpWidget(_page());
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reprendre le cadrage'));
    await tester.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
  });
}
