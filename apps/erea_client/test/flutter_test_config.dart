import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Balayage multi-écrans : rejoue toute la suite sur un écran type.
///
///   flutter test --dart-define=EREA_SCREEN=375x667@3:20:0:1.0
///
/// Format : <largeur>x<hauteur>@<densité>:<encoche haut>:<barre bas>:<taille texte>
/// (dimensions en points logiques). Sans EREA_SCREEN, rien ne change.
/// Un test qui fixe lui-même sa taille d'écran garde la sienne.
const _screen = String.fromEnvironment('EREA_SCREEN');

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  if (_screen.isNotEmpty) {
    final match = RegExp(
      r'^(\d+)x(\d+)@([\d.]+):(\d+):(\d+):([\d.]+)$',
    ).firstMatch(_screen);
    if (match == null) {
      throw ArgumentError('EREA_SCREEN invalide : $_screen');
    }
    final width = double.parse(match[1]!);
    final height = double.parse(match[2]!);
    final ratio = double.parse(match[3]!);
    final top = double.parse(match[4]!) * ratio;
    final bottom = double.parse(match[5]!) * ratio;
    final textScale = double.parse(match[6]!);
    setUp(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      final view = binding.platformDispatcher.implicitView!;
      view.physicalSize = Size(width * ratio, height * ratio);
      view.devicePixelRatio = ratio;
      final insets = FakeViewPadding(top: top, bottom: bottom);
      view.padding = insets;
      view.viewPadding = insets;
      binding.platformDispatcher.textScaleFactorTestValue = textScale;
    });
    tearDown(() {
      final binding = TestWidgetsFlutterBinding.instance;
      binding.platformDispatcher.implicitView!.reset();
      binding.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }
  await testMain();
}
