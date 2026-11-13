import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'quote_page.dart';
import 'search_salon_map_page.dart';

/// Page plein-écran style Yango — recherche d'un artisan disponible.
/// S'ouvre dès que le client tape "Voir l'estimation" (mode pro_moves).
class SearchProMapPage extends StatefulWidget {
  final String service;
  final String currency;
  final double clientLat;
  final double clientLng;

  const SearchProMapPage({
    super.key,
    required this.service,
    required this.currency,
    required this.clientLat,
    required this.clientLng,
  });

  @override
  State<SearchProMapPage> createState() => _SearchProMapPageState();
}

class _SearchProMapPageState extends State<SearchProMapPage>
    with SingleTickerProviderStateMixin {
  _SearchState _state = _SearchState.searching;
  Json? _quote;
  late AnimationController _spinCtrl;
  GoogleMapController? _mapCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  // ── Logique métier ─────────────────────────────────────────────────────────

  Future<void> _search() async {
    setState(() => _state = _SearchState.searching);
    final controller = app(context);
    try {
      final result = await controller.perform(
        () => controller.repository.edge('quote-order', {
          'service_type': widget.service,
          'travel_option': 'pro_moves',
          'currency': widget.currency,
          'lat': widget.clientLat,
          'lng': widget.clientLng,
          'address': null,
          'landmark': null,
          'salon_id': null,
        }),
      );
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _quote = Json.from(result as Map);
          _state = _SearchState.found;
        });
      } else {
        final err = controller.state.error ?? '';
        if (err.isNotEmpty) controller.dismissError();
        setState(() => _state = _SearchState.notFound);
      }
    } catch (_) {
      if (mounted) setState(() => _state = _SearchState.notFound);
    }
  }

  void _goToSalonMap() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: app(context),
          child: SearchSalonMapPage(
            service: widget.service,
            currency: widget.currency,
            clientLat: widget.clientLat,
            clientLng: widget.clientLng,
          ),
        ),
      ),
    );
  }

  void _confirmQuote() {
    if (_quote == null) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: app(context),
          child: QuotePage(_quote!),
        ),
      ),
    );
  }

  // ── Build principal ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const mapsConfigured = bool.fromEnvironment('GOOGLE_MAPS_ENABLED');
    const iosMapsConfigured = bool.fromEnvironment('GOOGLE_MAPS_IOS_ENABLED');
    final mapsEnabled = mapsConfigured &&
        (defaultTargetPlatform != TargetPlatform.iOS || iosMapsConfigured);
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final safeTop = MediaQuery.of(context).padding.top;

    // Markers Google Maps
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('client'),
        position: LatLng(widget.clientLat, widget.clientLng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
      ),
      if (_state == _SearchState.found && _quote != null)
        if (_quote!['pro_lat'] != null && _quote!['pro_lng'] != null)
          Marker(
            markerId: const MarkerId('pro'),
            position: LatLng(
              (_quote!['pro_lat'] as num).toDouble(),
              (_quote!['pro_lng'] as num).toDouble(),
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          ),
    };

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0E0E10) : const Color(0xFFE8EEF5),
      body: Stack(
        children: [
          // ── Fond carte ─────────────────────────────────────────────────────
          Positioned.fill(
            child: mapsEnabled
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(widget.clientLat, widget.clientLng),
                      zoom: 13.5,
                    ),
                    onMapCreated: (c) => _mapCtrl = c,
                    zoomControlsEnabled: false,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    markers: markers,
                  )
                : _FallbackMapBg(isDark: isDark),
          ),

          // ── Logo eREA en haut à gauche ─────────────────────────────────────
          Positioned(
            top: safeTop + 14,
            left: 16,
            child: ReaLogo(height: 28, isDark: false),
          ),

          // ── Cloche notif haut droite ───────────────────────────────────────
          Positioned(
            top: safeTop + 10,
            right: 16,
            child: _CircleBtn(
              icon: Icons.notifications_outlined,
              onTap: () {},
              isDark: isDark,
            ),
          ),

          // ── Badge statut central (pill) ────────────────────────────────────
          Positioned(
            top: safeTop + 14,
            left: 0,
            right: 0,
            child: Center(child: _buildStatusPill(isDark)),
          ),

          // ── Bouton recentrer (droite milieu) ──────────────────────────────
          Positioned(
            right: 16,
            bottom: _bottomSheetEstimatedHeight(safeBottom) + 24,
            child: _CircleBtn(
              icon: Icons.my_location_rounded,
              onTap: () {},
              isDark: isDark,
            ),
          ),

          // ── Bottom sheet selon l'état ──────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomSheet(isDark, safeBottom),
          ),
        ],
      ),
    );
  }

  double _bottomSheetEstimatedHeight(double safeBottom) {
    switch (_state) {
      case _SearchState.searching:
        return 360 + safeBottom;
      case _SearchState.notFound:
        return 420 + safeBottom;
      case _SearchState.found:
        return 500 + safeBottom;
    }
  }

  // ── Pill statut (au-dessus de la carte) ───────────────────────────────────

  Widget _buildStatusPill(bool isDark) {
    switch (_state) {
      case _SearchState.searching:
        return _StatusPill(
          spin: true,
          spinCtrl: _spinCtrl,
          label: 'Recherche d\'un pro disponible...',
          isDark: isDark,
        );
      case _SearchState.notFound:
        return const SizedBox.shrink();
      case _SearchState.found:
        return const SizedBox.shrink();
    }
  }

  // ── Bottom sheet principal ─────────────────────────────────────────────────

  Widget _buildBottomSheet(bool isDark, double safeBottom) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + safeBottom),
            child: switch (_state) {
              _SearchState.searching => _buildSearchingContent(isDark),
              _SearchState.notFound  => _buildNotFoundContent(isDark),
              _SearchState.found     => _buildFoundContent(isDark),
            },
          ),
        ],
      ),
    );
  }

  // ── État SEARCHING ─────────────────────────────────────────────────────────

  Widget _buildSearchingContent(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête service
        _ServiceHeader(service: widget.service, isDark: isDark),
        const SizedBox(height: 20),

        // "Recherche en cours" avec icône tournante
        Row(
          children: [
            AnimatedBuilder(
              animation: _spinCtrl,
              builder: (_, child) => Transform.rotate(
                angle: _spinCtrl.value * 2 * math.pi,
                child: child,
              ),
              child: const Icon(Icons.sync_rounded, color: ReaColors.yellow, size: 28),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recherche en cours',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Text(
                  'Nous cherchons le pro le plus proche autour de vous.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Localisation détectée
        _LocationDetectedTile(isDark: isDark),
        const SizedBox(height: 20),

        // Stepper : Localisation → Recherche → Estimation
        _ProSearchStepper(
          activeStep: 1, // Recherche active
          steps: const [
            _StepData(label: 'Localisation', sub: 'Détectée',        done: true,  active: false),
            _StepData(label: 'Recherche',    sub: 'Pros à proximité', done: false, active: true),
            _StepData(label: 'Estimation',   sub: 'Bientôt disponible', done: false, active: false),
          ],
          isDark: isDark,
        ),
        const SizedBox(height: 20),

        // Bouton désactivé
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: null,
            icon: AnimatedBuilder(
              animation: _spinCtrl,
              builder: (_, child) => Transform.rotate(
                angle: _spinCtrl.value * 2 * math.pi,
                child: child,
              ),
              child: const Icon(Icons.sync_rounded, size: 18),
            ),
            label: const Text(
              'Recherche en cours...',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: ReaColors.yellow,
              foregroundColor: Colors.black,
              disabledBackgroundColor: ReaColors.yellow,
              disabledForegroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'La carte reste ouverte pendant la recherche.',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
            ),
          ),
        ),
      ],
    );
  }

  // ── État NOT FOUND ─────────────────────────────────────────────────────────

  Widget _buildNotFoundContent(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête aucun pro
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.group_remove_rounded, color: Color(0xFFB45309), size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aucun professionnel disponible',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Nous n\'avons trouvé aucun pro disponible autour de vous pour le moment.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 3 tuiles d'action
        _ActionTile(
          icon: Icons.refresh_rounded,
          title: 'Réessayer',
          subtitle: 'Relancer la recherche maintenant.',
          onTap: _search,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.location_on_outlined,
          title: 'Élargir la zone',
          subtitle: 'Rechercher des pros dans une zone plus large autour de vous.',
          onTap: _search,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.apps_rounded,
          title: 'Changer de service',
          subtitle: 'Explorer d\'autres prestations disponibles.',
          onTap: () => Navigator.pop(context),
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _ActionTile(
          icon: Icons.storefront_rounded,
          title: 'Aller dans un salon partenaire',
          subtitle: 'Réserver directement en salon, sans frais de déplacement.',
          onTap: _goToSalonMap,
          isDark: isDark,
        ),
        const SizedBox(height: 16),

        // Bannière info
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF9C3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'La carte reste ouverte pour continuer la recherche.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF92400E) : const Color(0xFF92400E),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Stepper : Localisation ✓ → Recherche ✓ → Estimation ✗
        _ProSearchStepper(
          activeStep: 2,
          steps: const [
            _StepData(label: 'Localisation', sub: 'Terminée',    done: true,  active: false),
            _StepData(label: 'Recherche',    sub: 'Terminée',    done: true,  active: false),
            _StepData(label: 'Estimation',   sub: 'Indisponible', done: false, active: false, failed: true),
          ],
          isDark: isDark,
        ),
      ],
    );
  }

  // ── État FOUND ─────────────────────────────────────────────────────────────

  Widget _buildFoundContent(bool isDark) {
    final q = _quote!;
    final proName = (q['pro_name'] as String?) ?? 'Professionnel';
    final rating  = (q['pro_rating'] as num?)?.toDouble() ?? 4.8;
    final reviews = (q['pro_review_count'] as num?)?.toInt() ?? 0;
    final distKm  = (q['distance_km'] as num?)?.toDouble();
    final etaMin  = distKm != null ? (distKm * 3).round() : null;
    final base    = q['base_price'];
    final travel  = q['travel_price'] ?? 0;
    final total   = q['total'];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête service
        _ServiceHeader(service: widget.service, isDark: isDark),
        const SizedBox(height: 16),

        // Stepper : Recherche ✓ → Estimation (en cours) → Confirmation
        _ProSearchStepper(
          activeStep: 1,
          steps: const [
            _StepData(label: 'Recherche',    sub: 'Terminé',   done: true,  active: false),
            _StepData(label: 'Estimation',   sub: 'En cours',  done: false, active: true),
            _StepData(label: 'Confirmation', sub: 'À venir',   done: false, active: false),
          ],
          isDark: isDark,
        ),
        const SizedBox(height: 16),

        // Carte pro
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF28282E) : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
            ),
          ),
          child: Row(
            children: [
              // Avatar avec initiales
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: ReaColors.yellow, width: 2),
                ),
                child: Center(
                  child: Text(
                    proName.isNotEmpty ? proName[0].toUpperCase() : 'P',
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.yellow,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      proName,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: ReaColors.yellow, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          '${rating.toStringAsFixed(1)}${reviews > 0 ? ' ($reviews avis)' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        _MicroBadge(label: 'Pro certifié', icon: Icons.verified_rounded, isDark: isDark),
                        _MicroBadge(label: 'Intervention rapide', icon: Icons.bolt_rounded, isDark: isDark),
                      ],
                    ),
                  ],
                ),
              ),
              // Distance / ETA
              if (distKm != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(Icons.directions_car_rounded, size: 20, color: ReaColors.textMuted),
                    const SizedBox(height: 4),
                    Text(
                      'à ${distKm.toStringAsFixed(1)} km',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    if (etaMin != null)
                      Text(
                        '$etaMin min d\'arrivée',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Détail estimation
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt_long_rounded, color: ReaColors.yellow, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  'Détail de l\'estimation',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ReaColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, color: ReaColors.success, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    'Prix garanti',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ReaColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Lignes de prix
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF28282E) : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
            ),
          ),
          child: Column(
            children: [
              _PriceRow(
                label: 'Service (${serviceName(widget.service)})',
                value: money(base, widget.currency),
                isDark: isDark,
              ),
              if ((travel as num? ?? 0) > 0) ...[
                const SizedBox(height: 8),
                _PriceRow(
                  label: 'Déplacement',
                  value: money(travel, widget.currency),
                  isDark: isDark,
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _PriceRow(
                label: 'Total',
                value: money(total, widget.currency),
                isDark: isDark,
                isTotal: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 3 badges réassurance
        Row(
          children: [
            Expanded(
              child: _ReaBadge(
                icon: Icons.bolt_rounded,
                title: 'Pros certifiés',
                sub: '100% vérifiés',
                isDark: isDark,
              ),
            ),
            Expanded(
              child: _ReaBadge(
                icon: Icons.verified_rounded,
                title: 'Prix transparents',
                sub: 'Aucun frais caché',
                isDark: isDark,
              ),
            ),
            Expanded(
              child: _ReaBadge(
                icon: Icons.groups_2_rounded,
                title: 'Intervention rapide',
                sub: 'À domicile, chez vous',
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Bouton principal
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _confirmQuote,
            style: ElevatedButton.styleFrom(
              backgroundColor: ReaColors.yellow,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text(
              'Confirmer la réservation →',
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // "Voir un autre pro"
        Center(
          child: GestureDetector(
            onTap: _search,
            child: Text(
              'Voir un autre pro',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Enum état
// ─────────────────────────────────────────────────────────────────────────────

enum _SearchState { searching, found, notFound }

// ─────────────────────────────────────────────────────────────────────────────
// Widgets utilitaires
// ─────────────────────────────────────────────────────────────────────────────

/// Données d'une étape du stepper
class _StepData {
  final String label, sub;
  final bool done, active, failed;

  const _StepData({
    required this.label,
    required this.sub,
    required this.done,
    required this.active,
    this.failed = false,
  });
}

/// Pill de statut flottant sur la carte
class _StatusPill extends StatelessWidget {
  final bool spin;
  final AnimationController spinCtrl;
  final String label;
  final bool isDark;

  const _StatusPill({
    required this.spin,
    required this.spinCtrl,
    required this.label,
    required this.isDark,
  });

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
          if (spin)
            AnimatedBuilder(
              animation: spinCtrl,
              builder: (_, child) => Transform.rotate(
                angle: spinCtrl.value * 2 * math.pi,
                child: child,
              ),
              child: const Icon(Icons.sync_rounded, color: ReaColors.yellow, size: 16),
            )
          else
            const Icon(Icons.check_circle_rounded, color: ReaColors.success, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

/// En-tête service (icône ciseaux + nom + tagline)
class _ServiceHeader extends StatelessWidget {
  final String service;
  final bool isDark;

  const _ServiceHeader({required this.service, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: ReaColors.yellow.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.content_cut_rounded, color: ReaColors.yellow, size: 26),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              serviceName(service),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            Text(
              'Intervention express à Kinshasa',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tuile "Localisation détectée automatiquement"
class _LocationDetectedTile extends StatelessWidget {
  final bool isDark;
  const _LocationDetectedTile({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF28282E) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_rounded, color: ReaColors.yellow, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Localisation détectée automatiquement',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Text(
                  'Nous trouvons les pros disponibles autour de vous.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: ReaColors.success,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
          ),
        ],
      ),
    );
  }
}

/// Stepper horizontal 3 étapes
class _ProSearchStepper extends StatelessWidget {
  final int activeStep;
  final List<_StepData> steps;
  final bool isDark;

  const _ProSearchStepper({
    required this.activeStep,
    required this.steps,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Connecteur
          final leftDone = steps[i ~/ 2].done;
          return Expanded(
            child: Container(
              height: 2,
              color: leftDone ? ReaColors.yellow : const Color(0xFFE5E7EB),
            ),
          );
        }
        final idx = i ~/ 2;
        final step = steps[idx];
        return _StepDot(step: step, number: idx + 1, isDark: isDark);
      }),
    );
  }
}

class _StepDot extends StatelessWidget {
  final _StepData step;
  final int number;
  final bool isDark;

  const _StepDot({required this.step, required this.number, required this.isDark});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Widget child;

    if (step.failed) {
      bgColor = const Color(0xFFE5E7EB);
      child = const Icon(Icons.more_horiz_rounded, color: Color(0xFF9CA3AF), size: 14);
    } else if (step.done) {
      bgColor = ReaColors.yellow;
      child = const Icon(Icons.check_rounded, color: Colors.white, size: 14);
    } else if (step.active) {
      bgColor = ReaColors.yellow;
      child = Text(
        '$number',
        style: const TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.black,
        ),
      );
    } else {
      bgColor = const Color(0xFFE5E7EB);
      child = Text(
        '$number',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF9CA3AF),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Center(child: child),
        ),
        const SizedBox(height: 4),
        Text(
          step.label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: (step.done || step.active)
                ? (isDark ? ReaColors.white : ReaColors.black)
                : const Color(0xFF9CA3AF),
          ),
        ),
        Text(
          step.sub,
          style: const TextStyle(fontSize: 9, color: Color(0xFF9CA3AF)),
        ),
      ],
    );
  }
}

/// Tuile d'action (Réessayer / Élargir la zone / Changer de service)
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool isDark;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF28282E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: ReaColors.yellow, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

/// Petit badge "Pro certifié" / "Intervention rapide"
class _MicroBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isDark;

  const _MicroBadge({required this.label, required this.icon, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: ReaColors.yellow.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: ReaColors.yellow, size: 10),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: ReaColors.yellow,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne de prix (service / déplacement / total)
class _PriceRow extends StatelessWidget {
  final String label, value;
  final bool isDark, isTotal;

  const _PriceRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 14 : 13,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
            color: isDark ? (isTotal ? ReaColors.white : const Color(0xFFD4D4D8)) : (isTotal ? ReaColors.black : ReaColors.textMuted),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: isTotal ? 16 : 13,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
            color: isTotal ? (isDark ? ReaColors.white : ReaColors.black) : (isDark ? const Color(0xFFD4D4D8) : ReaColors.black),
          ),
        ),
      ],
    );
  }
}

/// Badge réassurance (icône + titre + sous-titre)
class _ReaBadge extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final bool isDark;

  const _ReaBadge({
    required this.icon,
    required this.title,
    required this.sub,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: ReaColors.yellow, size: 20),
        const SizedBox(height: 4),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
        ),
        Text(
          sub,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9, color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted),
        ),
      ],
    );
  }
}

/// Bouton circulaire (carte)
class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;

  const _CircleBtn({required this.icon, required this.onTap, required this.isDark});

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

/// Fond de carte fallback (Kinshasa stylisé)
class _FallbackMapBg extends StatelessWidget {
  final bool isDark;
  const _FallbackMapBg({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _KinshasaBgPainter(isDark: isDark));
  }
}

class _KinshasaBgPainter extends CustomPainter {
  final bool isDark;
  const _KinshasaBgPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = isDark ? const Color(0xFF141820) : const Color(0xFFE8EEF5),
    );
    final riverPaint = Paint()
      ..color = isDark
          ? const Color(0xFF1E3A5F).withValues(alpha: 0.45)
          : const Color(0xFFBFDBFE).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;
    final riverPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.18)
      ..quadraticBezierTo(size.width * 0.48, size.height * 0.28, 0, size.height * 0.14)
      ..close();
    canvas.drawPath(riverPath, riverPaint);

    final road = Paint()
      ..color = isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.42), road);
    canvas.drawLine(Offset(size.width * 0.3, size.height * 0.2), Offset(size.width * 0.44, size.height), road);
    canvas.drawLine(Offset(size.width * 0.65, size.height * 0.24), Offset(size.width * 0.78, size.height), road);
  }

  @override
  bool shouldRepaint(_KinshasaBgPainter old) => old.isDark != isDark;
}
