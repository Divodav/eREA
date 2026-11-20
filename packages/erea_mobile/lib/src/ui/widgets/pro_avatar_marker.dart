import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:erea_ui/erea_ui.dart';

/// Construit un [BitmapDescriptor] représentant l'avatar circulaire d'un pro
/// sur la carte Google Maps.
///
/// - Cercle extérieur blanc (bordure 3 px)
/// - Cercle intérieur couleur [ReaColors.yellow] (isOnline) ou gris (#9CA3AF)
/// - Initiale centrée (Montserrat bold blanc) — le rendu d'image réseau n'est
///   pas possible en Canvas off-screen sans package externe, donc l'initiale
///   est utilisée dans tous les cas
/// - Pastille verte [ReaColors.success] en bas-droite (rayon 7, bordure 2 px)
Future<BitmapDescriptor> buildProAvatarMarker({
  required String? avatarUrl,
  required String fallbackInitial,
  required bool isOnline,
  double size = 60.0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final totalSize = size + 6; // espace pour la bordure et la pastille
  final center = Offset(totalSize / 2, totalSize / 2);
  final outerRadius = size / 2;
  final innerRadius = outerRadius - 3.0; // bordure 3 px

  // ── Cercle extérieur blanc ──────────────────────────────────────────────
  final outerPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;
  canvas.drawCircle(center, outerRadius, outerPaint);

  // ── Cercle intérieur coloré ─────────────────────────────────────────────
  final innerColor = isOnline ? ReaColors.yellow : const Color(0xFF9CA3AF);
  final innerPaint = Paint()
    ..color = innerColor
    ..style = PaintingStyle.fill;
  canvas.drawCircle(center, innerRadius, innerPaint);

  // ── Initiale centrée ────────────────────────────────────────────────────
  final initial =
      (avatarUrl != null && avatarUrl.isNotEmpty)
          ? (fallbackInitial.isNotEmpty
              ? fallbackInitial[0].toUpperCase()
              : '?')
          : (fallbackInitial.isNotEmpty
              ? fallbackInitial[0].toUpperCase()
              : '?');

  final fontSize = size * 0.35;
  final textPainter = TextPainter(
    text: TextSpan(
      text: initial,
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontWeight: FontWeight.w800,
        fontSize: fontSize,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  textPainter.paint(
    canvas,
    center - Offset(textPainter.width / 2, textPainter.height / 2),
  );

  // ── Pastille verte bas-droite ────────────────────────────────────────────
  const badgeRadius = 7.0;
  const badgeBorder = 2.0;
  final badgeCenter = Offset(
    center.dx + innerRadius * 0.68,
    center.dy + innerRadius * 0.68,
  );

  final badgeBorderPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;
  canvas.drawCircle(badgeCenter, badgeRadius + badgeBorder, badgeBorderPaint);

  final badgeFillPaint = Paint()
    ..color = ReaColors.success
    ..style = PaintingStyle.fill;
  canvas.drawCircle(badgeCenter, badgeRadius, badgeFillPaint);

  // ── Rendu PNG ────────────────────────────────────────────────────────────
  final picture = recorder.endRecording();
  final image = await picture.toImage(totalSize.toInt(), totalSize.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final Uint8List pngBytes = byteData!.buffer.asUint8List();

  return BitmapDescriptor.bytes(pngBytes);
}
