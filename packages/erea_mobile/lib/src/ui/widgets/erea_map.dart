import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';

class EreaMap extends StatefulWidget {
  final double? lat, lng;
  final double? otherLat, otherLng;
  final void Function(LatLng)? onTap;
  final String? label;
  final String? otherLabel;
  final double height;
  final bool showOpenMaps;

  /// Rayon des coins. 0 pour une carte « plein cadre » (haut d'écran).
  final double borderRadius;

  /// Affiche un bouton qui recadre la carte sur les deux points.
  final bool showRecenter;

  /// Marge à laisser libre en bas lors du cadrage (boutons posés sur la carte).
  final double fitBottomPadding;

  const EreaMap({
    super.key,
    this.lat,
    this.lng,
    this.otherLat,
    this.otherLng,
    this.onTap,
    this.label,
    this.otherLabel,
    this.height = 260,
    this.showOpenMaps = true,
    this.borderRadius = 18,
    this.showRecenter = false,
    this.fitBottomPadding = 0,
  });

  @override
  State<EreaMap> createState() => _EreaMapState();
}

class _EreaMapState extends State<EreaMap> {
  GoogleMapController? _controller;

  double? get lat => widget.lat;
  double? get lng => widget.lng;
  double? get otherLat => widget.otherLat;
  double? get otherLng => widget.otherLng;
  void Function(LatLng)? get onTap => widget.onTap;
  String? get label => widget.label;
  double get height => widget.height;
  bool get showOpenMaps => widget.showOpenMaps;

  @override
  void didUpdateWidget(covariant EreaMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Le second point vient d'apparaître : on cadre les deux une fois.
    // Ensuite, on laisse l'utilisateur déplacer la carte librement.
    final appeared =
        (oldWidget.otherLat == null || oldWidget.otherLng == null) &&
        widget.otherLat != null &&
        widget.otherLng != null;
    if (appeared) _fit();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Cadre la destination et, s'il existe, le second point (le pro).
  Future<void> _fit({bool animate = false}) async {
    final controller = _controller;
    final a = lat == null || lng == null ? null : LatLng(lat!, lng!);
    final b = otherLat == null || otherLng == null
        ? null
        : LatLng(otherLat!, otherLng!);
    if (controller == null || (a == null && b == null)) return;
    final CameraUpdate update;
    if (a == null || b == null || _metersBetween(a, b) < 60) {
      // Un seul point, ou deux points presque confondus : zoom de quartier.
      update = CameraUpdate.newLatLngZoom(a ?? b!, 16);
    } else {
      update = CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            a.latitude < b.latitude ? a.latitude : b.latitude,
            a.longitude < b.longitude ? a.longitude : b.longitude,
          ),
          northeast: LatLng(
            a.latitude > b.latitude ? a.latitude : b.latitude,
            a.longitude > b.longitude ? a.longitude : b.longitude,
          ),
        ),
        56 + widget.fitBottomPadding / 2,
      );
    }
    try {
      if (animate) {
        await controller.animateCamera(update);
      } else {
        await controller.moveCamera(update);
      }
    } catch (_) {
      // La carte n'a pas encore de taille (premier rendu) : on réessaie.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted || _controller == null) return;
      try {
        await _controller!.moveCamera(update);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    const enabled = bool.fromEnvironment('GOOGLE_MAPS_ENABLED');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = widget.borderRadius;

    if (!enabled) {
      return Container(
        constraints: BoxConstraints(minHeight: height),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141820) : const Color(0xFFE8EEF5),
          borderRadius: BorderRadius.circular(radius),
          border: radius == 0
              ? null
              : Border.all(
                  color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                  width: 1,
                ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius == 0 ? 0 : radius - 1),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: onTap == null
                    ? null
                    : (details) {
                        final renderBox = context.findRenderObject();
                        final width =
                            renderBox is RenderBox &&
                                renderBox.hasSize &&
                                renderBox.size.width > 0
                            ? renderBox.size.width
                            : constraints.maxWidth;
                        final fallbackHeight = constraints.maxHeight.isFinite
                            ? constraints.maxHeight
                            : 220.0;
                        final height =
                            renderBox is RenderBox &&
                                renderBox.hasSize &&
                                renderBox.size.height > 0
                            ? renderBox.size.height
                            : fallbackHeight;
                        if (width <= 0 || height <= 0) return;
                        final dx = (details.localPosition.dx / width) - 0.5;
                        final dy = (details.localPosition.dy / height) - 0.5;
                        final baseLat = lat ?? -4.3250;
                        final baseLng = lng ?? 15.3222;
                        onTap!(
                          LatLng(
                            baseLat - (dy * 0.018),
                            baseLng + (dx * 0.018),
                          ),
                        );
                      },
                child: CustomPaint(
                  painter: _KinshasaStylizedMapPainter(isDark: isDark),
                  // Hauteur imposée (carte plein écran) : le contenu se
                  // découpe proprement au lieu de déborder en grand texte.
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    primary: false,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          // Carte plein cadre : la place en haut à droite est
                          // réservée au bouton « Itinéraire ».
                          margin: EdgeInsets.only(right: radius == 0 ? 128 : 0),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? ReaColors.darkCard.withValues(alpha: 0.94)
                                : Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? ReaColors.darkBorder
                                  : ReaColors.greyBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: ReaColors.yellow.withValues(
                                    alpha: 0.22,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.location_on_rounded,
                                  size: 18,
                                  color: ReaColors.yellow,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(
                                        label ?? 'Zone d’intervention · aperçu',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? ReaColors.white
                                            : ReaColors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      lat == null
                                          ? tr(
                                              onTap == null
                                                  ? 'Indiquez votre position ou utilisez le GPS.'
                                                  : 'Touchez la carte pour ajuster, ou utilisez le GPS.',
                                            )
                                          : 'Kinshasa · ${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? ReaColors.textSubtle
                                            : ReaColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        Center(
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MapPinBadge(
                                color: ReaColors.yellow,
                                icon: Icons.my_location_rounded,
                                text: lat == null
                                    ? tr(
                                        (onTap == null
                                            ? 'Position non définie'
                                            : 'Toucher la carte ou GPS'),
                                      )
                                    : tr('Point sélectionné'),
                                isDark: isDark,
                              ),
                              if (otherLat != null && otherLng != null)
                                _MapPinBadge(
                                  color: ReaColors.info,
                                  icon: Icons.directions_car_filled_rounded,
                                  text: tr(
                                    widget.otherLabel ??
                                        'Prestataire en approche',
                                  ),
                                  isDark: isDark,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (lat != null && showOpenMaps)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: isDark
                                    ? ReaColors.darkCard.withValues(alpha: 0.92)
                                    : Colors.white.withValues(alpha: 0.94),
                                foregroundColor: isDark
                                    ? ReaColors.yellow
                                    : ReaColors.black,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => launchUrl(
                                Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                                ),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(Icons.map_outlined, size: 16),
                              label: Text(
                                tr('Ouvrir dans Maps'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    final position = LatLng(lat ?? -4.325, lng ?? 15.322);
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GoogleMap(
              key: ValueKey('$lat:$lng'),
              initialCameraPosition: CameraPosition(target: position, zoom: 15),
              onMapCreated: (controller) {
                _controller = controller;
                _fit();
              },
              onTap: onTap,
              style: isDark ? ereaDarkMapStyle : null,
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
              padding: EdgeInsets.only(bottom: widget.fitBottomPadding),
              markers: {
                if (lat != null)
                  Marker(
                    markerId: const MarkerId('destination'),
                    position: position,
                    infoWindow: label == null
                        ? InfoWindow.noText
                        : InfoWindow(title: label),
                  ),
                if (otherLat != null && otherLng != null)
                  Marker(
                    markerId: const MarkerId('tracking'),
                    position: LatLng(otherLat!, otherLng!),
                    // Toujours au-dessus de la destination si les points
                    // se chevauchent.
                    zIndexInt: 1,
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueAzure,
                    ),
                    infoWindow: widget.otherLabel == null
                        ? InfoWindow.noText
                        : InfoWindow(title: widget.otherLabel),
                  ),
              },
            ),
            if (widget.showRecenter && (lat != null || otherLat != null))
              Positioned(
                right: 12,
                bottom: 12 + widget.fitBottomPadding,
                child: Material(
                  color: isDark ? ReaColors.darkCard : ReaColors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: IconButton(
                    tooltip: tr('Recentrer la carte'),
                    icon: Icon(
                      Icons.my_location_rounded,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                    onPressed: () => _fit(animate: true),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Distance approximative en mètres (suffisante pour décider du cadrage).
double _metersBetween(LatLng a, LatLng b) {
  const metersPerDegree = 111320.0;
  final dLat = (a.latitude - b.latitude) * metersPerDegree;
  final dLng =
      (a.longitude - b.longitude) *
      metersPerDegree *
      math.cos(a.latitude * math.pi / 180);
  return math.sqrt(dLat * dLat + dLng * dLng);
}

/// Style Google Maps sombre, accordé aux surfaces anthracite de l'app.
const ereaDarkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1d1d21"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#a1a1aa"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#1d1d21"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#3f3f46"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#232328"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1f2a22"}]},
  {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#2e2e34"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#18181b"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#46464f"}]},
  {"featureType":"road.highway","elementType":"labels.text.fill","stylers":[{"color":"#d4d4d8"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#26262b"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0f2133"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#4b6a8a"}]}
]
''';

class _MapPinBadge extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  final bool isDark;

  const _MapPinBadge({
    required this.color,
    required this.icon,
    required this.text,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? ReaColors.darkCard.withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KinshasaStylizedMapPainter extends CustomPainter {
  final bool isDark;
  const _KinshasaStylizedMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final riverPaint = Paint()
      ..color = isDark
          ? const Color(0xFF1E3A5F).withValues(alpha: 0.45)
          : const Color(0xFFBFDBFE).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    final riverPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.36,
        0,
        size.height * 0.18,
      )
      ..close();
    canvas.drawPath(riverPath, riverPaint);

    final majorRoad = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    final minorRoad = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.04)
          : Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    // Boulevard du 30 Juin
    canvas.drawLine(
      Offset(0, size.height * 0.56),
      Offset(size.width, size.height * 0.44),
      majorRoad,
    );
    // Avenue de la Libération / Ex-24 Novembre
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.22),
      Offset(size.width * 0.42, size.height),
      majorRoad,
    );
    // Boulevard Triomphal / Lumumba
    canvas.drawLine(
      Offset(size.width * 0.64, size.height * 0.26),
      Offset(size.width * 0.78, size.height),
      majorRoad,
    );
    // Grille secondaire
    canvas.drawLine(
      Offset(0, size.height * 0.78),
      Offset(size.width, size.height * 0.72),
      minorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.15, size.height * 0.2),
      Offset(size.width * 0.18, size.height),
      minorRoad,
    );
  }

  @override
  bool shouldRepaint(covariant _KinshasaStylizedMapPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
