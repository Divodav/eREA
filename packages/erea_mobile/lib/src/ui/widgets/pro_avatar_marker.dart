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

/// Construit un [BitmapDescriptor] circulaire compact pour un pro sur la carte.
///
/// La taille par défaut (30 px) est volontairement alignée sur l'échelle des
/// icônes d'intérêt de Google Maps : le marqueur ne doit pas écraser la carte.
///
/// - Ombre portée discrète et anneau blanc
/// - Photo de profil rognée en cercle ; sinon initiale, sinon silhouette
/// - Disque ambre eREA si en ligne, gris sinon
/// - Pastille verte « en ligne » en bas-droite (uniquement si [isOnline])
///
/// Le rendu réseau est entièrement fait hors écran : aucun widget n'est monté,
/// et toute erreur (URL, réseau, décodage) retombe sur les initiales.
Future<BitmapDescriptor> buildProAvatarMarker({
  required String? avatarUrl,
  required String fallbackInitial,
  required bool isOnline,
  double size = 30.0,
}) async {
  final photo = await loadAvatarImage(avatarUrl);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final totalSize = size + 4; // marge pour l'ombre, l'anneau et la pastille
  final center = Offset(totalSize / 2, totalSize / 2);
  final outerRadius = size / 2;
  final innerRadius = outerRadius - 2.0;
  final initial = fallbackInitial.trim();
  final hasInitial = initial.isNotEmpty && initial != '?';

  // ── Ombre portée ────────────────────────────────────────────────────────
  canvas.drawCircle(
    center + Offset(0, size * 0.04),
    outerRadius,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.06),
  );

  // ── Anneau extérieur blanc ──────────────────────────────────────────────
  canvas.drawCircle(center, outerRadius, Paint()..color = Colors.white);

  // ── Disque intérieur (ambre en ligne, gris sinon) ───────────────────────
  final innerColor = isOnline ? ReaColors.yellow : const Color(0xFF9CA3AF);
  canvas.drawCircle(center, innerRadius, Paint()..color = innerColor);

  if (photo != null) {
    // Photo rognée en cercle, mise à l'échelle en mode « cover ».
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: innerRadius)),
    );
    final diameter = innerRadius * 2;
    final scale = math.max(diameter / photo.width, diameter / photo.height);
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
  } else if (hasInitial) {
    // Initiale centrée, contraste adapté au disque ambre.
    final textPainter = TextPainter(
      text: TextSpan(
        text: initial[0].toUpperCase(),
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w900,
          fontSize: size * 0.4,
          color: isOnline ? ReaColors.black : Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  } else {
    // Silhouette neutre : aucun « ? » affiché sur la carte.
    _paintPersonSilhouette(canvas, center, innerRadius, isOnline);
  }

  // ── Pastille « en ligne » ───────────────────────────────────────────────
  if (isOnline) {
    final badgeRadius = size * 0.1;
    final badgeBorder = size * 0.06;
    final badgeCenter = Offset(
      center.dx + innerRadius * 0.72,
      center.dy + innerRadius * 0.72,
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

/// Dessine une silhouette (tête + épaules) lorsqu'aucun prénom n'est connu.
void _paintPersonSilhouette(
  Canvas canvas,
  Offset center,
  double radius,
  bool isOnline,
) {
  final color = isOnline ? ReaColors.black : Colors.white;
  final paint = Paint()
    ..color = color.withValues(alpha: 0.75)
    ..style = PaintingStyle.fill;

  canvas.save();
  canvas.clipPath(
    Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
  );
  // Tête
  canvas.drawCircle(center + Offset(0, -radius * 0.22), radius * 0.28, paint);
  // Épaules (cercle large rogné par le clip circulaire)
  canvas.drawCircle(center + Offset(0, radius * 0.78), radius * 0.62, paint);
  canvas.restore();
}

/// Avatar circulaire d'un professionnel pour les listes de l'interface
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
    this.size = 32,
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
        initial.isNotEmpty ? initial[0].toUpperCase() : '',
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
                      cacheWidth:
                          (size * MediaQuery.devicePixelRatioOf(context))
                              .round(),
                      cacheHeight:
                          (size * MediaQuery.devicePixelRatioOf(context))
                              .round(),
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
                width: size * 0.32,
                height: size * 0.32,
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
