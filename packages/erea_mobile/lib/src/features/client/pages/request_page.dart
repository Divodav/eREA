import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'search_pro_map_page.dart';
import 'search_salon_map_page.dart';

class RequestPage extends StatefulWidget {
  final String service;
  const RequestPage({super.key, required this.service});

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  String travel = 'pro_moves', currency = 'CDF';
  bool _isSearching = false;

  /// Lance la recherche Yango-like
  Future<void> quote() async {
    final controller = app(context);
    setState(() => _isSearching = true);

    if (travel == 'pro_moves') {
      final position = await controller.perform(() => controller.position());
      if (!mounted) return;
      setState(() => _isSearching = false);

      if (position == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFB45309),
            content: Text(
              tr('Activez la localisation pour continuer.'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: controller,
            child: SearchProMapPage(
              service: widget.service,
              currency: currency,
              clientLat: position.latitude,
              clientLng: position.longitude,
            ),
          ),
        ),
      );
    } else {
      final position = await controller.perform(() => controller.position());
      if (!mounted) return;
      setState(() => _isSearching = false);

      final lat = position?.latitude ?? -4.3250;
      final lng = position?.longitude ?? 15.3222;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: controller,
            child: SearchSalonMapPage(
              service: widget.service,
              currency: currency,
              clientLat: lat,
              clientLng: lng,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0E0E10) : const Color(0xFFF0F0F0),
        body: Stack(
          children: [
            // ── Carte plein écran (fond) ──────────────────────────
            const Positioned.fill(child: _FallbackMapBg()),

            // ── AppBar flottant ───────────────────────────────────
            Positioned(
              top: topPad + 8,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _CircleBtn(
                      icon: Icons.arrow_back_rounded,
                      isDark: true,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    // Logo eREA
                    ReaLogo(height: 28, isDark: false, heroTag: null),
                    const Spacer(),
                    _CircleBtn(
                      icon: Icons.notifications_none_outlined,
                      isDark: true,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),

            // ── Badge position ────────────────────────────────────
            Positioned(
              top: topPad + 60,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: ReaColors.yellow.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.my_location_rounded,
                          size: 14,
                          color: ReaColors.yellow,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('Votre position actuelle'),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            tr('Localisation automatique'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.info_outline,
                          size: 14, color: Color(0xFF9CA3AF)),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bouton recenter ───────────────────────────────────
            Positioned(
              right: 16,
              bottom: 340 + bottomPad,
              child: _CircleBtn(
                icon: Icons.my_location_rounded,
                isDark: isDark,
                onTap: () {},
              ),
            ),

            // ── Bottom sheet ──────────────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _BottomSheet(
                service: widget.service,
                travel: travel,
                isSearching: _isSearching,
                isDark: isDark,
                bottomPad: bottomPad,
                onTravelChanged: (v) => setState(() => travel = v),
                onSubmit: quote,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Bottom sheet contenu
// ─────────────────────────────────────────────────────────────────
class _BottomSheet extends StatelessWidget {
  final String service;
  final String travel;
  final bool isSearching;
  final bool isDark;
  final double bottomPad;
  final ValueChanged<String> onTravelChanged;
  final VoidCallback onSubmit;

  const _BottomSheet({
    required this.service,
    required this.travel,
    required this.isSearching,
    required this.isDark,
    required this.bottomPad,
    required this.onTravelChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF1C1C1E) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: bg,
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
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF3A3A3C)
                  : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Entête service
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: ReaColors.yellow.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _serviceIcon(service),
                        color: ReaColors.yellow,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(serviceName(service)),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                        Text(
                          tr('Intervention express a Kinshasa'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF9CA3AF)
                                : ReaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                Text(
                  tr('Ou souhaitez-vous la prestation ?'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 12),

                // Modalités — 2 cartes côte à côte
                Row(
                  children: [
                    Expanded(
                      child: _ModalityCard(
                        value: 'pro_moves',
                        currentValue: travel,
                        icon: Icons.home_outlined,
                        title: 'Le pro vient\nchez moi',
                        subtitle: 'A votre domicile ou bureau\nPrix de base + deplacement',
                        badge: 'Populaire',
                        isDark: isDark,
                        onTap: () => onTravelChanged('pro_moves'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModalityCard(
                        value: 'client_moves',
                        currentValue: travel,
                        icon: Icons.storefront_outlined,
                        title: 'Je vais\nau salon',
                        subtitle: 'Dans un salon partenaire\nSans frais kilometriques',
                        badge: null,
                        isDark: isDark,
                        onTap: () => onTravelChanged('client_moves'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Localisation détectée
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF27272A)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? ReaColors.darkBorder
                          : ReaColors.greyBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: ReaColors.yellow, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Localisation detectee automatiquement'),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? ReaColors.white
                                    : ReaColors.black,
                              ),
                            ),
                            Text(
                              tr('Nous trouvons les pros disponibles autour de vous.'),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: ReaColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check,
                            size: 14, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 3 badges réassurance
                Row(
                  children: [
                    _Badge(
                        icon: Icons.electric_bolt_rounded,
                        label: 'Pros certifies',
                        sub: '100% verifies',
                        isDark: isDark),
                    _Badge(
                        icon: Icons.shield_outlined,
                        label: 'Intervention rapide',
                        sub: 'Pres de chez vous',
                        isDark: isDark),
                    _Badge(
                        icon: Icons.people_alt_outlined,
                        label: 'Prix transparents',
                        sub: 'En FC uniquement',
                        isDark: isDark),
                  ],
                ),
                const SizedBox(height: 16),

                // Bouton CTA
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isSearching ? null : onSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ReaColors.yellow,
                      foregroundColor: ReaColors.black,
                      elevation: 0,
                      disabledBackgroundColor:
                          ReaColors.yellow.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isSearching
                              ? tr('Recherche en cours...')
                              : tr('Voir l\'estimation'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (!isSearching) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 8 + bottomPad),

                Center(
                  child: Text(
                    tr('Paiement en especes a la fin - Devis garanti sans surprise'),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF71717A)
                          : ReaColors.textSubtle,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _serviceIcon(String s) => switch (s) {
        'coiffure_homme' => Icons.content_cut,
        'nails' => Icons.back_hand_outlined,
        _ => Icons.brush_outlined,
      };
}

// ─────────────────────────────────────────────────────────────────
// Carte modalité
// ─────────────────────────────────────────────────────────────────
class _ModalityCard extends StatelessWidget {
  final String value;
  final String currentValue;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final bool isDark;
  final VoidCallback onTap;

  const _ModalityCard({
    required this.value,
    required this.currentValue,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == currentValue;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? ReaColors.yellow.withValues(alpha: isDark ? 0.15 : 0.08)
              : (isDark ? const Color(0xFF27272A) : const Color(0xFFF9FAFB)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? ReaColors.yellow
                : (isDark ? ReaColors.darkBorder : ReaColors.greyBorder),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? ReaColors.yellow
                        : (isDark
                            ? const Color(0xFF3F3F46)
                            : const Color(0xFFE4E4E7)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected ? ReaColors.black : (isDark ? Colors.white : const Color(0xFF6B7280)),
                  ),
                ),
                const Spacer(),
                // Radio
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? ReaColors.yellow
                          : (isDark
                              ? const Color(0xFF6B7280)
                              : const Color(0xFFD1D5DB)),
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: ReaColors.yellow,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              tr(title),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              tr(subtitle),
              style: TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Badge réassurance compact
// ─────────────────────────────────────────────────────────────────
class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final bool isDark;

  const _Badge({
    required this.icon,
    required this.label,
    required this.sub,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: ReaColors.yellow),
          const SizedBox(height: 4),
          Text(
            tr(label),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          Text(
            tr(sub),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.5,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Bouton rond carte
// ─────────────────────────────────────────────────────────────────
class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _CircleBtn({
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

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
              : Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDark ? ReaColors.white : ReaColors.black,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Fond carte fallback (même style que SearchProMapPage)
// ─────────────────────────────────────────────────────────────────
class _FallbackMapBg extends StatelessWidget {
  const _FallbackMapBg();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: _KinshasaMapPainter(isDark: isDark),
      child: const SizedBox.expand(),
    );
  }
}

class _KinshasaMapPainter extends CustomPainter {
  final bool isDark;
  _KinshasaMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = isDark ? const Color(0xFF1A1A2E) : const Color(0xFFE8F4F8);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = bg);

    // Route principale horizontale
    final roadPaint = Paint()
      ..color = isDark ? const Color(0xFF2A2A4A) : Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.38),
      Offset(size.width, size.height * 0.42),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.45, size.height * 0.5),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.6, size.height * 0.1),
      Offset(size.width * 0.7, size.height * 0.6),
      roadPaint,
    );

    // Routes secondaires
    roadPaint
      ..color = (isDark ? const Color(0xFF222244) : const Color(0xFFDDE8ED))
      ..strokeWidth = 6;
    canvas.drawLine(
      Offset(0, size.height * 0.55),
      Offset(size.width, size.height * 0.58),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.2, 0),
      Offset(size.width * 0.22, size.height * 0.4),
      roadPaint,
    );

    // Point client (bleu centré)
    final cx = size.width * 0.45;
    final cy = size.height * 0.38;

    // Pulse jaune
    canvas.drawCircle(
      Offset(cx, cy),
      32,
      Paint()
        ..color = const Color(0xFFFFD60A).withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      20,
      Paint()
        ..color = const Color(0xFFFFD60A).withValues(alpha: 0.2)
        ..style = PaintingStyle.fill,
    );
    // Dot bleu
    canvas.drawCircle(
        Offset(cx, cy), 10, Paint()..color = const Color(0xFF2563EB));
    canvas.drawCircle(
      Offset(cx, cy),
      10,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Marqueurs artisans (cercles jaunes avec avatar placeholder)
    _drawProMarker(canvas, Offset(size.width * 0.25, size.height * 0.18));
    _drawProMarker(canvas, Offset(size.width * 0.65, size.height * 0.12));
    _drawProMarker(canvas, Offset(size.width * 0.72, size.height * 0.32));
    _drawProMarker(canvas, Offset(size.width * 0.55, size.height * 0.55));
  }

  void _drawProMarker(Canvas canvas, Offset center) {
    // Ombre
    canvas.drawCircle(
      center.translate(0, 3),
      20,
      Paint()..color = Colors.black.withValues(alpha: 0.15),
    );
    // Fond blanc
    canvas.drawCircle(center, 20, Paint()..color = Colors.white);
    // Bordure jaune
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = const Color(0xFFFFD60A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // Avatar circle gris
    canvas.drawCircle(
      center,
      15,
      Paint()..color = const Color(0xFFE4E4E7),
    );
    // Point noir bas
    canvas.drawCircle(
      center.translate(0, 22),
      4,
      Paint()..color = const Color(0xFF1C1C1E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
