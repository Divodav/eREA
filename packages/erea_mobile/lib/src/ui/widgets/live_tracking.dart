import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:erea_ui/erea_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../helpers.dart';
import 'pro_avatar_marker.dart' show loadAvatarImage;

// ─────────────────────────────────────────────────────────────────────────────
// Suivi en direct des deux parties d'une commande (client ↔ professionnel).
//
// Partagé par la carte du client (estimation → suivi) et l'écran
// « Ma prestation » / « Suivi de commande » : mêmes marqueurs, même
// interpolation, même indicateur de fraîcheur dans les deux apps.
// ─────────────────────────────────────────────────────────────────────────────

/// En deçà, la position est « en direct ».
const liveFreshFor = Duration(seconds: 45);

/// Au-delà, le signal est considéré comme perdu (marqueur estompé).
const liveStaleAfter = Duration(minutes: 3);

/// Couleur de « moi » sur toutes les cartes de suivi.
const liveMeColor = ReaColors.info;

/// Couleur de « l'autre partie » (accent eREA).
const liveOtherColor = ReaColors.yellow;

/// Distance géodésique (haversine) en mètres.
double liveMetersBetween(LatLng a, LatLng b) {
  const earth = 6371000.0;
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(a.latitude)) *
          math.cos(_rad(b.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earth * math.asin(math.min(1, math.sqrt(h.toDouble())));
}

/// Cap de [a] vers [b], en degrés (0 = nord, sens horaire).
double liveBearing(LatLng a, LatLng b) {
  final lat1 = _rad(a.latitude);
  final lat2 = _rad(b.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final y = math.sin(dLng) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double _rad(double degrees) => degrees * math.pi / 180;

/// « 350 m », « 1,2 km ».
String liveDistanceText(double meters) {
  if (meters < 1000) return '${(meters / 10).round() * 10} m';
  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Âge lisible d'une position : « il y a 40 s », « il y a 3 min ».
String liveAgeText(Duration age) {
  if (age.inSeconds < 60) return 'il y a ${math.max(age.inSeconds, 1)} s';
  if (age.inMinutes < 60) return 'il y a ${age.inMinutes} min';
  return 'il y a ${age.inHours} h';
}

DateTime? _parseTime(Object? raw) =>
    raw == null ? null : DateTime.tryParse('$raw')?.toUtc();

LatLng? _point(Object? lat, Object? lng) {
  final a = (lat as num?)?.toDouble();
  final b = (lng as num?)?.toDouble();
  if (a == null || b == null) return null;
  return LatLng(a, b);
}

// ─────────────────────────────────────────────────────────────────────────────
// Qui est où ?
// ─────────────────────────────────────────────────────────────────────────────

/// Positions utiles d'une commande, lues dans `orders`, `order_locations`
/// et `salons` (les seules données visibles des deux parties via la RLS).
class LiveOrderPositions {
  /// Lieu du rendez-vous : domicile du client ou salon.
  final LatLng? destination;

  /// Le client se rend au salon.
  final bool clientMoves;

  /// Position live du professionnel (null hors prestation active).
  final LatLng? pro;
  final DateTime? proAt;

  /// Position live du client qui se rend au salon (null sinon).
  final LatLng? client;
  final DateTime? clientAt;

  const LiveOrderPositions({
    required this.destination,
    required this.clientMoves,
    this.pro,
    this.proAt,
    this.client,
    this.clientAt,
  });

  /// Le client partage-t-il (ou doit-il partager) sa position ?
  static bool clientTravels(Map<String, dynamic>? order) =>
      order?['travel_option'] == 'client_moves' &&
      order?['status'] == 'accepted';

  factory LiveOrderPositions.of({
    required Map<String, dynamic> order,
    Map<String, dynamic>? location,
    Map<String, dynamic>? salon,
  }) {
    final status = '${order['status']}';
    final active = status == 'accepted' || status == 'in_progress';
    final clientMoves = order['travel_option'] == 'client_moves';
    final destination = clientMoves
        ? _point(salon?['lat'], salon?['lng'])
        : _point(location?['origin_lat'], location?['origin_lng']);
    final pro = active
        ? _point(location?['pro_lat'], location?['pro_lng'])
        : null;
    final client = clientTravels(order) && location?['client_sharing'] == true
        ? _point(location?['client_lat'], location?['client_lng'])
        : null;
    return LiveOrderPositions(
      destination: destination,
      clientMoves: clientMoves,
      pro: pro,
      proAt: pro == null ? null : _parseTime(location?['pro_updated_at']),
      client: client,
      clientAt: client == null
          ? null
          : _parseTime(location?['client_updated_at']),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Interpolation d'un point mobile
// ─────────────────────────────────────────────────────────────────────────────

/// Un point qui glisse d'un relevé GPS au suivant au lieu de sauter.
///
/// La durée du glissement suit le rythme des relevés (écart entre leurs
/// horodatages serveur) : le marqueur atteint la nouvelle position à peu près
/// quand la suivante arrive, d'où un déplacement continu à vitesse régulière.
class GlidingPoint {
  static const minGlide = Duration(milliseconds: 1000);
  static const maxGlide = Duration(milliseconds: 4500);

  /// Au-delà, on téléporte (relevé aberrant, reprise après longue coupure).
  static const teleportMeters = 5000.0;
  static const _trailLength = 40;

  LatLng? _from;
  LatLng? _to;
  LatLng? _rendered;
  Duration _start = Duration.zero;
  Duration _duration = Duration.zero;
  DateTime? _lastFixAt;
  bool _linear = false;
  final List<LatLng> _trail = [];

  /// Cap du dernier déplacement significatif (degrés), null à l'arrêt initial.
  double? bearing;

  /// Dernier relevé reçu.
  LatLng? get target => _to;

  /// Position affichée (interpolée).
  LatLng? get position => _rendered ?? _to;

  bool get hasPoint => _to != null;

  /// Trace parcourue : relevés récents puis position affichée.
  List<LatLng> get trail {
    final head = position;
    return [..._trail, ?head];
  }

  bool isMoving(Duration now) =>
      _from != null && _to != null && now - _start < _duration;

  /// Nouveau relevé, horodaté [fixedAt] s'il est connu. Retourne vrai si la
  /// cible a changé.
  bool moveTo(LatLng next, Duration now, {DateTime? fixedAt}) {
    final to = _to;
    if (to != null &&
        to.latitude == next.latitude &&
        to.longitude == next.longitude) {
      return false;
    }
    final current = position;
    if (current == null || liveMetersBetween(current, next) > teleportMeters) {
      _from = null;
      _to = next;
      _rendered = next;
      _trail
        ..clear()
        ..add(next);
      _lastFixAt = fixedAt;
      return true;
    }
    final interrupted = isMoving(now);
    final previous = _lastFixAt;
    final since = previous == null || fixedAt == null
        ? minGlide
        : fixedAt.difference(previous);
    _lastFixAt = fixedAt ?? previous;
    final glide = since * 0.95;
    _duration = glide < minGlide
        ? minGlide
        : glide > maxGlide
        ? maxGlide
        : glide;
    _from = current;
    _to = next;
    _start = now;
    // Glissement continu enchaîné : vitesse constante ; sinon départ doux.
    _linear = interrupted;
    if (liveMetersBetween(current, next) > 3) {
      bearing = liveBearing(current, next);
    }
    if (_trail.isEmpty || liveMetersBetween(_trail.last, next) > 6) {
      _trail.add(next);
      if (_trail.length > _trailLength) _trail.removeAt(0);
    }
    return true;
  }

  /// Avance l'animation ; vrai tant qu'elle est en cours.
  bool advance(Duration now) {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return false;
    final elapsed = now - _start;
    if (elapsed >= _duration || _duration == Duration.zero) {
      _rendered = to;
      _from = null;
      return false;
    }
    final raw = elapsed.inMicroseconds / _duration.inMicroseconds;
    final t = _linear ? raw : Curves.easeInOutSine.transform(raw);
    _rendered = LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
    return true;
  }

  void clear() {
    _from = null;
    _to = null;
    _rendered = null;
    _lastFixAt = null;
    bearing = null;
    _trail.clear();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Apparence des repères
// ─────────────────────────────────────────────────────────────────────────────

/// Apparence d'un repère : avatar (photo, initiale) ou épingle à icône.
class LivePeerStyle {
  /// Étiquette affichée sous le repère (« Vous », prénom, nom du salon).
  final String label;
  final Color color;
  final String? avatarUrl;
  final String initial;

  /// Si renseignée : épingle avec cette icône (salon, domicile) au lieu
  /// d'un avatar.
  final IconData? icon;

  const LivePeerStyle({
    required this.label,
    required this.color,
    this.avatarUrl,
    this.initial = '',
    this.icon,
  });

  String get key =>
      '$label|${color.toARGB32()}|${avatarUrl ?? ''}|$initial|${icon?.codePoint ?? ''}';

  @override
  bool operator ==(Object other) => other is LivePeerStyle && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Géométrie commune des repères (pixels logiques).
const _avatarDiameter = 44.0;
const _labelHeight = 20.0;
const _halo = 6.0;

/// Ancre (centre du cercle) d'un repère avatar, en fraction de l'image.
const _avatarAnchor = Offset(
  0.5,
  (_halo + _avatarDiameter / 2) / (_halo * 2 + _avatarDiameter + _labelHeight),
);

/// Ancre (pointe) d'une épingle.
const _pinAnchor = Offset(
  0.5,
  (_avatarDiameter + 10) / (_avatarDiameter + 10 + _labelHeight + 4),
);

Future<BitmapDescriptor> _toDescriptor(
  ui.Picture picture,
  Size logical,
  double dpr,
) async {
  final image = await picture.toImage(
    (logical.width * dpr).ceil(),
    (logical.height * dpr).ceil(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(
    data!.buffer.asUint8List(),
    imagePixelRatio: dpr,
  );
}

TextPainter _labelPainter(String text, Color foreground) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: foreground,
    ),
  ),
  maxLines: 1,
  ellipsis: '…',
  textDirection: TextDirection.ltr,
)..layout(maxWidth: 96);

Color _onColor(Color background) =>
    background.computeLuminance() > 0.5 ? ReaColors.black : Colors.white;

void _paintLabelPill(
  Canvas canvas,
  String text,
  Color color,
  double centerX,
  double top,
) {
  final painter = _labelPainter(text, _onColor(color));
  final width = painter.width + 14;
  final rect = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: Offset(centerX, top + _labelHeight / 2),
      width: width,
      height: _labelHeight - 2,
    ),
    const Radius.circular(99),
  );
  canvas.drawRRect(
    rect.shift(const Offset(0, 1)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );
  canvas.drawRRect(rect, Paint()..color = color);
  canvas.drawRRect(
    rect,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
  painter.paint(
    canvas,
    Offset(centerX - painter.width / 2, top + (_labelHeight - painter.height) / 2),
  );
}

/// Avatar rond cerclé de la couleur de la partie, étiquette dessous.
Future<BitmapDescriptor> buildLivePeerMarker(
  LivePeerStyle style, {
  bool stale = false,
  double devicePixelRatio = 3,
}) async {
  final photo = await loadAvatarImage(style.avatarUrl);
  final color = stale ? ReaColors.textSubtle : style.color;
  final width = math.max(_avatarDiameter + _halo * 2, 110.0);
  final height = _halo * 2 + _avatarDiameter + _labelHeight;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(devicePixelRatio);
  final center = Offset(width / 2, _halo + _avatarDiameter / 2);
  const radius = _avatarDiameter / 2;

  // Halo coloré : le repère se détache nettement des icônes de la carte.
  canvas.drawCircle(
    center,
    radius + _halo,
    Paint()..color = color.withValues(alpha: 0.28),
  );
  canvas.drawCircle(
    center + const Offset(0, 1.5),
    radius,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawCircle(center, radius, Paint()..color = Colors.white);
  canvas.drawCircle(center, radius - 2, Paint()..color = color);
  final inner = radius - 5;
  canvas.drawCircle(center, inner, Paint()..color = ReaColors.warmSurface);

  if (photo != null) {
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: inner)),
    );
    final diameter = inner * 2;
    final scale = math.max(diameter / photo.width, diameter / photo.height);
    final w = photo.width * scale;
    final h = photo.height * scale;
    canvas.drawImageRect(
      photo,
      Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
      Rect.fromLTWH(center.dx - w / 2, center.dy - h / 2, w, h),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  } else {
    final initial = style.initial.trim();
    final glyph = initial.isEmpty ? null : initial[0].toUpperCase();
    final painter = TextPainter(
      text: glyph == null
          ? TextSpan(
              text: String.fromCharCode(Icons.person_rounded.codePoint),
              style: TextStyle(
                fontFamily: Icons.person_rounded.fontFamily,
                package: Icons.person_rounded.fontPackage,
                fontSize: inner * 1.3,
                color: ReaColors.textMuted,
              ),
            )
          : TextSpan(
              text: glyph,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w900,
                fontSize: inner * 0.95,
                color: ReaColors.black,
              ),
            ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  _paintLabelPill(
    canvas,
    style.label,
    color,
    width / 2,
    _halo * 2 + _avatarDiameter - 4,
  );
  return _toDescriptor(
    recorder.endRecording(),
    Size(width, height),
    devicePixelRatio,
  );
}

/// Épingle (goutte) avec icône — salon ou domicile.
Future<BitmapDescriptor> buildLivePinMarker(
  LivePeerStyle style, {
  double devicePixelRatio = 3,
}) async {
  final width = math.max(_avatarDiameter + 10, 110.0);
  final pinHeight = _avatarDiameter + 10;
  final height = pinHeight + _labelHeight + 4;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(devicePixelRatio);
  final cx = width / 2;
  const r = 17.0;
  final head = Offset(cx, r + 2);
  final path = Path()
    ..moveTo(cx, pinHeight)
    ..quadraticBezierTo(cx - r * 0.55, head.dy + r * 1.25, cx - r, head.dy)
    ..arcToPoint(
      Offset(cx + r, head.dy),
      radius: const Radius.circular(r),
    )
    ..quadraticBezierTo(cx + r * 0.55, head.dy + r * 1.25, cx, pinHeight)
    ..close();
  canvas.drawPath(
    path.shift(const Offset(0, 1.5)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawPath(path, Paint()..color = style.color);
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  final icon = style.icon ?? Icons.place_rounded;
  final painter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: 18,
        color: _onColor(style.color),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, head - Offset(painter.width / 2, painter.height / 2));
  _paintLabelPill(canvas, style.label, style.color, cx, pinHeight + 4);
  return _toDescriptor(
    recorder.endRecording(),
    Size(width, height),
    devicePixelRatio,
  );
}

/// Flèche de cap, posée à plat sous l'avatar et tournée vers la direction
/// de déplacement.
Future<BitmapDescriptor> buildLiveHeadingMarker(
  Color color, {
  double devicePixelRatio = 3,
}) async {
  const side = _avatarDiameter + _halo * 2 + 26;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(devicePixelRatio);
  const c = Offset(side / 2, side / 2);
  const tip = 4.0;
  const base = _avatarDiameter / 2 + _halo - 2;
  final path = Path()
    ..moveTo(c.dx, tip)
    ..lineTo(c.dx - 10, c.dy - base)
    ..lineTo(c.dx, c.dy - base + 5)
    ..lineTo(c.dx + 10, c.dy - base)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawPath(path, Paint()..color = color);
  return _toDescriptor(
    recorder.endRecording(),
    const Size(side, side),
    devicePixelRatio,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Scène : interpolation + rendu Google Maps des deux parties
// ─────────────────────────────────────────────────────────────────────────────

/// État animé de la carte de suivi. Les hôtes (carte client, écran de
/// prestation) l'alimentent avec les positions reçues et dessinent
/// [markers] / [polylines] dans leur `GoogleMap`.
class LiveTrackingScene extends ChangeNotifier {
  LiveTrackingScene({required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_onTick);
  }

  late final Ticker _ticker;
  Duration _now = Duration.zero;
  Duration _base = Duration.zero;
  Duration _lastNotify = Duration.zero;
  bool _disposed = false;

  final GlidingPoint me = GlidingPoint();
  final GlidingPoint other = GlidingPoint();
  LatLng? destination;
  DateTime? meUpdatedAt;
  DateTime? otherUpdatedAt;

  LivePeerStyle? _meStyle;
  LivePeerStyle? _otherStyle;
  LivePeerStyle? _destinationStyle;
  double _dpr = 3;
  final Map<String, BitmapDescriptor> _icons = {};
  final Set<String> _building = {};

  /// Une animation est en cours (utile aux tests et aux hôtes).
  bool get animating => _ticker.isActive;

  /// Met à jour les positions connues. `null` retire le repère.
  void update({
    LatLng? destination,
    LatLng? me,
    DateTime? meAt,
    LatLng? other,
    DateTime? otherAt,
  }) {
    var changed = false;
    if (destination != this.destination) {
      this.destination = destination;
      changed = true;
    }
    changed |= _apply(this.me, me, meAt);
    changed |= _apply(this.other, other, otherAt);
    if (meAt != meUpdatedAt || otherAt != otherUpdatedAt) {
      meUpdatedAt = meAt;
      otherUpdatedAt = otherAt;
      changed = true;
    }
    if (this.me.isMoving(_now) || this.other.isMoving(_now)) {
      if (!_ticker.isActive) {
        _base = _now;
        _ticker.start();
      }
    }
    if (changed) notifyListeners();
  }

  bool _apply(GlidingPoint point, LatLng? next, DateTime? fixedAt) {
    if (next == null) {
      if (!point.hasPoint) return false;
      point.clear();
      return true;
    }
    return point.moveTo(next, _now, fixedAt: fixedAt);
  }

  void _onTick(Duration elapsed) {
    _now = _base + elapsed;
    final a = me.advance(_now);
    final b = other.advance(_now);
    if (!a && !b) {
      _ticker.stop();
      notifyListeners();
      return;
    }
    // ~30 images/s suffisent sur une carte et ménagent le canal natif.
    if (_now - _lastNotify >= const Duration(milliseconds: 32)) {
      _lastNotify = _now;
      notifyListeners();
    }
  }

  /// Apparence des repères (avatars construits une fois, mis en cache).
  void setStyles({
    LivePeerStyle? me,
    LivePeerStyle? other,
    LivePeerStyle? destination,
    double? devicePixelRatio,
  }) {
    if (devicePixelRatio != null) _dpr = devicePixelRatio;
    _meStyle = me;
    _otherStyle = other;
    _destinationStyle = destination;
    for (final style in [me, other, destination]) {
      if (style == null) continue;
      if (style.icon != null) {
        _ensureIcon('pin:${style.key}', () {
          return buildLivePinMarker(style, devicePixelRatio: _dpr);
        });
      } else {
        _ensureIcon('peer:${style.key}', () {
          return buildLivePeerMarker(style, devicePixelRatio: _dpr);
        });
        _ensureIcon('stale:${style.key}', () {
          return buildLivePeerMarker(
            style,
            stale: true,
            devicePixelRatio: _dpr,
          );
        });
        final color = style.color.toARGB32();
        _ensureIcon('heading:$color', () {
          return buildLiveHeadingMarker(style.color, devicePixelRatio: _dpr);
        });
      }
    }
  }

  void _ensureIcon(String key, Future<BitmapDescriptor> Function() build) {
    if (_icons.containsKey(key) || _building.contains(key)) return;
    _building.add(key);
    build()
        .then((icon) {
          _icons[key] = icon;
          if (!_disposed) notifyListeners();
        })
        .catchError((Object error) {
          debugPrint('[LiveTracking] Marker unavailable: ${error.runtimeType}');
        })
        .whenComplete(() => _building.remove(key));
  }

  static bool isStale(DateTime? at) =>
      at != null && DateTime.now().toUtc().difference(at) > liveStaleAfter;

  BitmapDescriptor? _peerIcon(LivePeerStyle? style, {required bool stale}) {
    if (style == null) return null;
    if (style.icon != null) return _icons['pin:${style.key}'];
    return _icons['${stale ? 'stale' : 'peer'}:${style.key}'] ??
        _icons['peer:${style.key}'];
  }

  /// Repères Google Maps : destination, l'autre partie, moi (au-dessus).
  Set<Marker> markers() {
    final result = <Marker>{};
    final dest = destination;
    if (dest != null) {
      result.add(
        Marker(
          markerId: const MarkerId('live-destination'),
          position: dest,
          anchor: _destinationStyle?.icon != null
              ? _pinAnchor
              : _destinationStyle != null
              ? _avatarAnchor
              : const Offset(0.5, 1),
          zIndexInt: 1,
          icon:
              _peerIcon(_destinationStyle, stale: false) ??
              BitmapDescriptor.defaultMarkerWithHue(45),
        ),
      );
    }
    void peer(
      String id,
      GlidingPoint point,
      LivePeerStyle? style,
      DateTime? at,
      int z,
      double fallbackHue,
    ) {
      final position = point.position;
      if (position == null) return;
      final stale = isStale(at);
      final bearing = point.bearing;
      final heading = style == null
          ? null
          : _icons['heading:${style.color.toARGB32()}'];
      if (bearing != null && heading != null && !stale) {
        result.add(
          Marker(
            markerId: MarkerId('$id-heading'),
            position: position,
            anchor: const Offset(0.5, 0.5),
            flat: true,
            rotation: bearing,
            zIndexInt: z,
            consumeTapEvents: true,
            icon: heading,
          ),
        );
      }
      result.add(
        Marker(
          markerId: MarkerId(id),
          position: position,
          anchor: style == null ? const Offset(0.5, 1) : _avatarAnchor,
          zIndexInt: z + 1,
          alpha: stale ? 0.6 : 1,
          icon:
              _peerIcon(style, stale: stale) ??
              BitmapDescriptor.defaultMarkerWithHue(fallbackHue),
        ),
      );
    }

    peer(
      'live-other',
      other,
      _otherStyle,
      otherUpdatedAt,
      3,
      BitmapDescriptor.hueOrange,
    );
    peer('live-me', me, _meStyle, meUpdatedAt, 5, BitmapDescriptor.hueAzure);
    return result;
  }

  /// Traces parcourues et ligne pointillée jusqu'au rendez-vous.
  Set<Polyline> polylines() {
    final result = <Polyline>{};
    final dest = destination;
    void lines(String id, GlidingPoint point, Color color, DateTime? at) {
      final position = point.position;
      if (position == null) return;
      final stale = isStale(at);
      final trail = point.trail;
      if (trail.length >= 2 && !stale) {
        result.add(
          Polyline(
            polylineId: PolylineId('$id-trail'),
            points: trail,
            color: color.withValues(alpha: 0.55),
            width: 5,
            jointType: JointType.round,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            zIndex: 1,
          ),
        );
      }
      if (dest != null && liveMetersBetween(position, dest) > 60) {
        result.add(
          Polyline(
            polylineId: PolylineId('$id-route'),
            points: [position, dest],
            color: (stale ? ReaColors.textSubtle : color).withValues(
              alpha: 0.9,
            ),
            width: 3,
            geodesic: true,
            patterns: [PatternItem.dash(18), PatternItem.gap(10)],
            zIndex: 2,
          ),
        );
      }
    }

    lines('live-other', other, _otherStyle?.color ?? liveOtherColor, otherUpdatedAt);
    lines('live-me', me, _meStyle?.color ?? liveMeColor, meUpdatedAt);
    return result;
  }

  /// Points à garder visibles (cibles, pas positions intermédiaires).
  List<LatLng> framePoints() => [?destination, ?me.target, ?other.target];

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Caméra
// ─────────────────────────────────────────────────────────────────────────────

/// Cadre tous les [points] ; zoom de quartier s'ils sont confondus.
CameraUpdate? liveFrameUpdate(List<LatLng> points, {double padding = 64}) {
  if (points.isEmpty) return null;
  var south = points.first.latitude;
  var north = south;
  var west = points.first.longitude;
  var east = west;
  for (final p in points.skip(1)) {
    south = math.min(south, p.latitude);
    north = math.max(north, p.latitude);
    west = math.min(west, p.longitude);
    east = math.max(east, p.longitude);
  }
  final spread = liveMetersBetween(LatLng(south, west), LatLng(north, east));
  if (spread < 120) {
    return CameraUpdate.newLatLngZoom(
      LatLng((south + north) / 2, (west + east) / 2),
      16,
    );
  }
  return CameraUpdate.newLatLngBounds(
    LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    ),
    padding,
  );
}

/// Vrai si tous les [points] sont dans [region] réduite d'une marge
/// (les repères ne doivent pas coller aux bords).
bool liveAllVisible(
  LatLngBounds region,
  List<LatLng> points, {
  double margin = 0.12,
}) {
  final dLat = (region.northeast.latitude - region.southwest.latitude) * margin;
  final dLng =
      (region.northeast.longitude - region.southwest.longitude) * margin;
  for (final p in points) {
    if (p.latitude < region.southwest.latitude + dLat ||
        p.latitude > region.northeast.latitude - dLat ||
        p.longitude < region.southwest.longitude + dLng ||
        p.longitude > region.northeast.longitude - dLng) {
      return false;
    }
  }
  return true;
}

// ─────────────────────────────────────────────────────────────────────────────
// Indicateur de fraîcheur
// ─────────────────────────────────────────────────────────────────────────────

/// Pastille « En direct · à 1,2 km » / « Position il y a 3 min ».
class LiveStatusChip extends StatefulWidget {
  /// Complément du nom « Position » : « du professionnel », « du client ».
  final String who;
  final DateTime? updatedAt;

  /// Distance restante jusqu'au rendez-vous, en mètres.
  final double? distanceMeters;

  const LiveStatusChip({
    super.key,
    required this.who,
    required this.updatedAt,
    this.distanceMeters,
  });

  @override
  State<LiveStatusChip> createState() => _LiveStatusChipState();
}

class _LiveStatusChipState extends State<LiveStatusChip>
    with SingleTickerProviderStateMixin {
  Timer? _clock;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _syncPulse();
    // L'âge affiché vieillit même sans nouvelle position.
    _clock = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      _syncPulse();
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant LiveStatusChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  bool get _fresh {
    final at = widget.updatedAt;
    return at != null && DateTime.now().toUtc().difference(at) <= liveFreshFor;
  }

  /// Le point ne pulse que lorsque la position est réellement en direct.
  void _syncPulse() {
    if (_fresh) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else if (_pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.updatedAt;
    final age = at == null ? null : DateTime.now().toUtc().difference(at);
    final fresh = age != null && age <= liveFreshFor;
    final lost = age != null && age > liveStaleAfter;
    final Color dot;
    final String text;
    final distance = widget.distanceMeters;
    if (age == null) {
      dot = ReaColors.textSubtle;
      text = '${tr('Position')} ${widget.who} ${tr('en attente')}';
    } else if (fresh) {
      dot = ReaColors.success;
      text = distance == null
          ? tr('En direct')
          : '${tr('En direct')} · ${tr('à')} ${liveDistanceText(distance)}';
    } else if (lost) {
      dot = ReaColors.error;
      text = '${tr('Signal perdu')} · ${liveAgeText(age)}';
    } else {
      dot = ReaColors.warning;
      text = '${tr('Position')} ${liveAgeText(age)}';
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      label: text,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
          decoration: BoxDecoration(
            color: (dark ? ReaColors.darkCard : Colors.white).withValues(
              alpha: 0.95,
            ),
            borderRadius: BorderRadius.circular(99),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) => CustomPaint(
                    painter: _PulseDotPainter(
                      color: dot,
                      progress: fresh && _pulse.isAnimating
                          ? _pulse.value
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: dark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulseDotPainter extends CustomPainter {
  final Color color;
  final double? progress;

  const _PulseDotPainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = progress;
    if (p != null) {
      canvas.drawCircle(
        c,
        3.5 + 3.5 * p,
        Paint()..color = color.withValues(alpha: 0.35 * (1 - p)),
      );
    }
    canvas.drawCircle(c, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PulseDotPainter old) =>
      old.color != color || old.progress != progress;
}
