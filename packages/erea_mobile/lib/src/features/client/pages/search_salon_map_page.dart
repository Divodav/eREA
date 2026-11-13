import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'quote_page.dart';

/// Page plein-écran style Yango — carte des salons partenaires.
/// S'ouvre quand le client choisit "Je me rends au salon".
class SearchSalonMapPage extends StatefulWidget {
  final String service;
  final String currency;
  final double clientLat;
  final double clientLng;

  const SearchSalonMapPage({
    super.key,
    required this.service,
    required this.currency,
    required this.clientLat,
    required this.clientLng,
  });

  @override
  State<SearchSalonMapPage> createState() => _SearchSalonMapPageState();
}

class _SearchSalonMapPageState extends State<SearchSalonMapPage> {
  List<Json> _salons = [];
  bool _loading = true;
  Json? _selected; // salon sélectionné par tap sur marqueur
  bool _quoting = false;

  GoogleMapController? _mapCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSalons());
  }

  @override
  void dispose() {
    _mapCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadSalons() async {
    setState(() => _loading = true);
    final controller = app(context);
    try {
      final result = await controller.repository.rpc('discover_salons', {
        'p_service': widget.service,
        'p_currency': widget.currency,
      });
      if (!mounted) return;
      setState(() {
        _salons = (result as List).map((v) => Json.from(v as Map)).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestQuote(Json salon) async {
    setState(() {
      _quoting = true;
      _selected = salon;
    });
    final controller = app(context);
    try {
      final result = await controller.perform(
        () => controller.repository.edge('quote-order', {
          'service_type': widget.service,
          'travel_option': 'client_moves',
          'currency': widget.currency,
          'lat': salon['lat'] is num ? (salon['lat'] as num).toDouble() : widget.clientLat,
          'lng': salon['lng'] is num ? (salon['lng'] as num).toDouble() : widget.clientLng,
          'address': salon['address'],
          'landmark': null,
          'salon_id': salon['id'],
        }),
      );
      if (!mounted) return;
      setState(() => _quoting = false);
      if (result != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: app(context),
              child: QuotePage(Json.from(result as Map)),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _quoting = false);
    }
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};
    // Marqueur position client
    markers.add(
      Marker(
        markerId: const MarkerId('client'),
        position: LatLng(widget.clientLat, widget.clientLng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
        infoWindow: InfoWindow(title: tr('Vous êtes ici')),
      ),
    );
    // Marqueurs salons
    for (final s in _salons) {
      final sLat = s['lat'] is num ? (s['lat'] as num).toDouble() : null;
      final sLng = s['lng'] is num ? (s['lng'] as num).toDouble() : null;
      if (sLat == null || sLng == null) continue;
      final isSelected = _selected?['id'] == s['id'];
      markers.add(
        Marker(
          markerId: MarkerId(s['id']?.toString() ?? s.hashCode.toString()),
          position: LatLng(sLat, sLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            isSelected ? BitmapDescriptor.hueOrange : BitmapDescriptor.hueCyan,
          ),
          infoWindow: InfoWindow(
            title: s['name']?.toString() ?? '',
            snippet: s['address']?.toString() ?? '',
          ),
          onTap: () => setState(() => _selected = s),
        ),
      );
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const mapsConfigured = bool.fromEnvironment('GOOGLE_MAPS_ENABLED');
    const iosMapsConfigured = bool.fromEnvironment('GOOGLE_MAPS_IOS_ENABLED');
    final mapsEnabled = mapsConfigured &&
        (defaultTargetPlatform != TargetPlatform.iOS || iosMapsConfigured);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0E0E10) : const Color(0xFFF0F0F0),
      body: Stack(
        children: [
          // ── Fond : carte plein écran ────────────────────────────────────
          Positioned.fill(
            child: mapsEnabled
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(widget.clientLat, widget.clientLng),
                      zoom: 13,
                    ),
                    onMapCreated: (c) => _mapCtrl = c,
                    zoomControlsEnabled: false,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    markers: _buildMarkers(),
                    onTap: (_) => setState(() => _selected = null),
                  )
                : _FallbackSalonMap(
                    isDark: isDark,
                    salons: _salons,
                    selected: _selected,
                    clientLat: widget.clientLat,
                    clientLng: widget.clientLng,
                    onSalonTap: (s) => setState(() => _selected = s),
                  ),
          ),

          // ── Bouton retour ──────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: _MapCircleButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.pop(context),
              isDark: isDark,
            ),
          ),

          // ── Badge titre ────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 64,
            right: 16,
            child: _StatusBadge(
              label: _loading
                  ? tr('Chargement des salons…')
                  : '${_salons.length} ${tr('salon(s) partenaire(s)')}',
              icon: _loading ? Icons.hourglass_top_rounded : Icons.storefront_rounded,
              isDark: isDark,
            ),
          ),

          // ── Spinner de chargement initial ──────────────────────────────
          if (_loading)
            const Center(child: CircularProgressIndicator(color: ReaColors.yellow)),

          // ── Message si 0 salons ────────────────────────────────────────
          if (!_loading && _salons.isEmpty)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1C1C1E).withValues(alpha: 0.97)
                      : Colors.white.withValues(alpha: 0.97),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storefront_outlined, size: 48, color: ReaColors.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      tr('Aucun salon partenaire disponible pour ce service.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Bottom sheet : salon sélectionné ───────────────────────────
          if (_selected != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildSalonSheet(isDark),
            ),
        ],
      ),
    );
  }

  Widget _buildSalonSheet(bool isDark) {
    final s = _selected!;
    final isOpen = s['available'] == true;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Nom + statut
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            s['name']?.toString() ?? '',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 16, color: ReaColors.yellow),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 13, color: ReaColors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s['address']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isOpen
                      ? ReaColors.success.withValues(alpha: 0.12)
                      : const Color(0xFF6B7280).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isOpen ? ReaColors.success : const Color(0xFF6B7280),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr(isOpen ? 'Ouvert' : 'Fermé'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isOpen ? ReaColors.success : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Tarif
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star, size: 15, color: ReaColors.yellow),
                  const SizedBox(width: 4),
                  Text(
                    s['rating'] == null
                        ? tr('Nouveau salon')
                        : '${s['rating']} (${s['review_count']} avis)',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    tr('Dès '),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                    ),
                  ),
                  Text(
                    money(s['base_price'], widget.currency),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.yellow,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isOpen && !_quoting ? () => _requestQuote(s) : null,
              icon: _quoting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : Icon(isOpen ? Icons.check_circle_outline : Icons.schedule, size: 18),
              label: Text(
                tr(_quoting
                    ? 'Calcul de l\'estimation…'
                    : isOpen
                        ? 'Choisir ce salon'
                        : 'Actuellement fermé'),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isOpen ? ReaColors.yellow : const Color(0xFFE5E7EB),
                foregroundColor: isOpen ? Colors.black : const Color(0xFF6B7280),
                padding: const EdgeInsets.symmetric(vertical: 15),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widgets utilitaires ────────────────────────────────────────────────────────

class _MapCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;

  const _MapCircleButton({required this.icon, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1C1C1E).withValues(alpha: 0.95)
              : Colors.white.withValues(alpha: 0.96),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: isDark ? ReaColors.white : ReaColors.black),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isDark;

  const _StatusBadge({required this.label, required this.icon, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1C1C1E).withValues(alpha: 0.95)
            : Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: ReaColors.yellow, size: 16),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13,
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

/// Fallback carte Kinshasa avec des pins salons positionnés proportionnellement
class _FallbackSalonMap extends StatelessWidget {
  final bool isDark;
  final List<Json> salons;
  final Json? selected;
  final double clientLat, clientLng;
  final void Function(Json) onSalonTap;

  const _FallbackSalonMap({
    required this.isDark,
    required this.salons,
    required this.selected,
    required this.clientLat,
    required this.clientLng,
    required this.onSalonTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Référence de la zone visible (rayon ~5 km autour du client)
        const double span = 0.045; // degrés

        return Stack(
          children: [
            // Fond de carte
            CustomPaint(
              size: Size(w, h),
              painter: _KinshasaFullPainter(isDark: isDark),
            ),

            // Pin client (centre)
            Positioned(
              left: w / 2 - 14,
              top: h / 2 - 14,
              child: _PinIcon(
                icon: Icons.my_location_rounded,
                color: ReaColors.yellow,
                size: 28,
              ),
            ),

            // Pins salons
            ...salons.map((s) {
              final sLat = s['lat'] is num ? (s['lat'] as num).toDouble() : null;
              final sLng = s['lng'] is num ? (s['lng'] as num).toDouble() : null;
              if (sLat == null || sLng == null) return const SizedBox.shrink();

              final dx = ((sLng - clientLng) / span) * (w / 2);
              final dy = -((sLat - clientLat) / span) * (h / 2);
              final cx = w / 2 + dx;
              final cy = h / 2 + dy;
              if (cx < 0 || cx > w || cy < 0 || cy > h) return const SizedBox.shrink();

              final isSelected = selected?['id'] == s['id'];
              return Positioned(
                left: cx - 18,
                top: cy - 18,
                child: GestureDetector(
                  onTap: () => onSalonTap(s),
                  child: _PinIcon(
                    icon: Icons.storefront_rounded,
                    color: isSelected ? ReaColors.yellow : ReaColors.info,
                    size: isSelected ? 36 : 28,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _PinIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const _PinIcon({required this.icon, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

class _KinshasaFullPainter extends CustomPainter {
  final bool isDark;
  const _KinshasaFullPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..color = isDark ? const Color(0xFF141820) : const Color(0xFFE8EEF5),
    );
    final river = Paint()
      ..color = isDark
          ? const Color(0xFF1E3A5F).withValues(alpha: 0.4)
          : const Color(0xFFBFDBFE).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    final rp = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.15)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.25, 0, size.height * 0.12)
      ..close();
    canvas.drawPath(rp, river);

    final road = Paint()
      ..color = isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, size.height * 0.52), Offset(size.width, size.height * 0.44), road);
    canvas.drawLine(Offset(size.width * 0.32, size.height * 0.2), Offset(size.width * 0.45, size.height), road);
    canvas.drawLine(Offset(size.width * 0.62, size.height * 0.22), Offset(size.width * 0.76, size.height), road);
  }

  @override
  bool shouldRepaint(_KinshasaFullPainter old) => old.isDark != isDark;
}
