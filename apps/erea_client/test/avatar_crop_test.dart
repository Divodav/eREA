import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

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

const _square =
    'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAAAIklEQVR4nGP8f4SBJMBEmnKGUQ1EASbilCHAqAZiAMmhBACXBAHjI4HzYAAAAABJRU5ErkJggg==';
const _wide =
    'iVBORw0KGgoAAAANSUhEUgAAACAAAAAQCAIAAAD4YuoOAAAAJklEQVR4nGP8f4SBpoCJtsYzjFpAGIzGAUEwGkQEwWgQEQRDP4gAE14B4yeQ7/QAAAAASUVORK5CYII=';

Widget _page(Uint8List bytes, void Function(Uint8List?) onResult) {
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
                final result = await Navigator.of(context).push<Uint8List>(
                  MaterialPageRoute(
                    builder: (_) => AvatarCropPage(imageBytes: bytes),
                  ),
                );
                onResult(result);
              },
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<Uint8List> _crop(WidgetTester tester, Uint8List bytes) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  Uint8List? result;
  await tester.pumpWidget(_page(bytes, (value) => result = value));
  await tester.tap(find.text('Ouvrir'));
  await tester.pump();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  });
  await tester.pump(const Duration(milliseconds: 800));

  expect(find.text('Recadrer la photo'), findsOneWidget);
  await tester.tap(find.text('Suivant'));
  await tester.pump();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(seconds: 1));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));

  expect(find.text('Votre photo de profil'), findsOneWidget);
  await tester.tap(find.text('Utiliser cette photo'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));

  expect(result, isNotNull);
  expect(result!.isNotEmpty, isTrue);
  return result!;
}

Future<(int, int)> _expectSquare(WidgetTester tester, Uint8List bytes) async {
  late int width, height;
  await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    width = frame.image.width;
    height = frame.image.height;
    frame.image.dispose();
    codec.dispose();
  });
  expect(width, height);
  return (width, height);
}

void main() {
  testWidgets('une photo carrée produit un avatar 1:1', (tester) async {
    final source = Uint8List.fromList(base64Decode(_square));
    final cropped = await _crop(tester, source);
    final size = await _expectSquare(tester, cropped);
    expect(size.$1, 16);
    expect(size.$2, 16);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('une photo paysage est recadrée en carré', (tester) async {
    final source = Uint8List.fromList(base64Decode(_wide));
    final cropped = await _crop(tester, source);
    final size = await _expectSquare(tester, cropped);
    expect(size.$1, 16);
    expect(size.$2, 16);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
