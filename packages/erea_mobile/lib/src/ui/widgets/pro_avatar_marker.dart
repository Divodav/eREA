import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:erea_ui/erea_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show NetworkAssetBundle;
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Cache mémoire des avatars réseau : évite de retélécharger la photo à chaque
/// reconstruction de marqueur ou de carte.
final Map<String, ui.Image> _photoCache = {};

/// Charge l'image d'avatar depuis [avatarUrl] (réseau) avec repli silencieux.
Future<ui.Image?> loadAvatarImage(String? avatarUrl) async {
  final url = avatarUrl?.trim();
  if (url == null || url.isEmpty) return null;
  final cached = _photoCache[url];
  if (cached != null) return cached;
  try {
    final data = await NetworkAssetBundle(Uri.parse(url)).load(url);
    final bytes = data.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    _photoCache[url] = frame.image;
    return frame.image;
  } catch (_) {
    // URL invalide, réseau coupé, format non supporté : repli sur l'initiale.
    return null;
  }
}

/// Construit un [BitmapDescriptor] représentant l'avatar circulaire d'un pro
/// sur la carte Google Maps.
///
/// - Ombre portée discrète
/// - Cercle extérieur blanc (bordure 3 px)
/// - Photo de profil rognée en cercle ; repli sur l'initiale Montserrat
/// - Disque ambre eREA lorsque le pro est en ligne, gris sinon
/// - Pastille verte « en ligne » en bas-droite (uniquement si [isOnline])
///
/// Le rendu réseau est entièrement fait hors écran : aucun widget n'est monté,
/// et toute erreur (URL, réseau, décodage) retombe sur l'initiale.
Future<BitmapDescriptor> buildProAvatarMarker({
  required String? avatarUrl,
  required String fallbackInitial,
  required bool isOnline,
  double size = 60.0,
}) async {
  final photo = await loadAvatarImage(avatarUrl);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final totalSize = size + 6; // espace pour l'ombre, la bordure et la pastille
  final center = Offset(totalSize / 2, totalSize / 2);
  final outerRadius = size / 2;
  final innerRadius = outerRadius - 3.0;

  // ── Ombre portée ────────────────────────────────────────────────────────
  canvas.drawCircle(
    center + const Offset(0, 2),
    outerRadius,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // ── Cercle extérieur blanc ──────────────────────────────────────────────
  canvas.drawCircle(
    center,
    outerRadius,
    Paint()..color = Colors.white,
  );

  // ── Disque intérieur (ambre en ligne, gris sinon) ───────────────────────
  final innerColor = isOnline ? ReaColors.yellow : const Color(0xFF9CA3AF);
  canvas.drawCircle(
    center,
    innerRadius,
    Paint()..color = innerColor,
  );

  final initial = fallbackInitial.trim().isNotEmpty
      ? fallbackInitial.trim()[0].toUpperCase()
      : '?';

  if (photo != null) {
    // Photo rognée en cercle, mise à l'échelle en mode « cover ».
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: innerRadius)),
    );
    final diameter = innerRadius * 2;
    final scale = math.max(
      diameter / photo.width,
      diameter / photo.height,
    );
    final drawWidth = photo.width * scale;
    final drawHeight = photo.height * scale;
    canvas.drawImageRect(
      photo,
      Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
      Rect.fromLTWH(
        center.dx - drawWidth / 2,
        center.dy - drawHeight / 2,
        drawWidth,
        drawHeight,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  } else {
    // Initiale centrée, contraste adapté au disque ambre.
    final textPainter = TextPainter(
      text: TextSpan(
        text: initial,
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w900,
          fontSize: size * 0.36,
          color: isOnline ? ReaColors.black : Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  // ── Pastille « en ligne » ───────────────────────────────────────────────
  if (isOnline) {
    const badgeRadius = 7.0;
    const badgeBorder = 2.0;
    final badgeCenter = Offset(
      center.dx + innerRadius * 0.68,
      center.dy + innerRadius * 0.68,
    );
    canvas.drawCircle(
      badgeCenter,
      badgeRadius + badgeBorder,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      badgeCenter,
      badgeRadius,
      Paint()..color = ReaColors.success,
    );
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(totalSize.toInt(), totalSize.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final Uint8List pngBytes = byteData!.buffer.asUint8List();
  return BitmapDescriptor.bytes(pngBytes);
}

/// Avatar circulaire d'un professionnel pour les cartes de l'interface
/// (photo réseau avec repli sur l'initiale si l'image est absente ou en échec).
class ProAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String initial;
  final double size;
  final Color background;
  final Color foreground;
  final bool showOnlineBadge;

  const ProAvatar({
    super.key,
    required this.avatarUrl,
    required this.initial,
    this.size = 38,
    this.background = ReaColors.yellow,
    this.foreground = ReaColors.black,
    this.showOnlineBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = avatarUrl?.trim();
    final hasPhoto = trimmed != null && trimmed.isNotEmpty;

    final fallback = Container(
      alignment: Alignment.center,
      color: background,
      child: Text(
        initial.isNotEmpty ? initial[0].toUpperCase() : '?',
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: size * 0.42,
          fontWeight: FontWeight.w900,
          color: foreground,
        ),
      ),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: hasPhoto
                  ? Image.network(
                      trimmed,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback,
                      loadingBuilder: (context, child, progress) =>
                          progress == null ? child : fallback,
                    )
                  : fallback,
            ),
          ),
          if (showOnlineBadge)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: ReaColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
