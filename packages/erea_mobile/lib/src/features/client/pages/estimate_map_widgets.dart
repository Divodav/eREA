part of 'estimate_map_page.dart';

class _TopBar extends StatelessWidget {
  final String service;
  final String mode;
  final VoidCallback onBack;

  const _TopBar({
    required this.service,
    required this.mode,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: [
              _RoundButton(icon: Icons.arrow_back, onPressed: onBack),
              const SizedBox(width: 10),
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 8),
                      ],
                    ),
                    child: Text(
                      '$service · $mode',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 54),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  const _RoundButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black26,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        tooltip: tooltip,
        color: ReaColors.black,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  const _Notice({
    required this.icon,
    required this.color,
    required this.text,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(text),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.35,
                color: ReaColors.textMuted,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                tr(action!),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Searching extends StatelessWidget {
  const _Searching();

  @override
  Widget build(BuildContext context) {
    // Squelette compact : ligne de compte + bloc d'estimation + bouton,
    // c'est-à-dire exactement ce que le panneau affichera une fois prêt.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            ReaSkeleton(width: 14, height: 14, circle: true),
            SizedBox(width: 8),
            Expanded(child: ReaSkeleton(height: 13)),
          ],
        ),
        const SizedBox(height: 8),
        const ReaSkeleton(width: 220, height: 10),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ReaColors.warmSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ReaSkeleton(width: 84, height: 9),
                  Spacer(),
                  ReaSkeleton(width: 28, height: 9),
                ],
              ),
              SizedBox(height: 12),
              ReaSkeleton(height: 24),
              SizedBox(height: 10),
              ReaSkeleton(width: 190, height: 9),
              SizedBox(height: 14),
              ReaSkeleton(height: 48, radius: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyResult extends StatelessWidget {
  final String message;
  final dynamic onRetry; // VoidCallback | Future<void> Function()

  const _EmptyResult({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReaColors.warmSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 26,
            color: ReaColors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            tr(message),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: ReaColors.textMuted,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                final r = onRetry;
                if (r is VoidCallback) r();
                if (r is Future<void> Function()) unawaited(r());
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 48),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                tr('Réessayer'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SalonTile extends StatelessWidget {
  final Json salon;
  final String currency;
  final bool selected;
  final VoidCallback onTap;

  const _SalonTile({
    required this.salon,
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final available = salon['available'] == true;
    final open = salon['_open_now'] as bool?;
    final selectable = available && open != false;
    final distance = (salon['_distance_km'] as num?)?.toDouble() ?? 0;

    return Opacity(
      opacity: selectable ? 1 : 0.58,
      child: Material(
        color: selected ? const Color(0xFFFFF8E1) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: selectable ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? ReaColors.yellow : ReaColors.hairline,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: ReaColors.warmSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 21,
                    color: ReaColors.accentInk,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        salon['name']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            '${distance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: ReaColors.textMuted,
                            ),
                          ),
                          _MiniBadge(
                            label: open == null
                                ? 'Horaires inconnus'
                                : open
                                ? 'Ouvert'
                                : 'Fermé',
                            color: open == null
                                ? ReaColors.textMuted
                                : open
                                ? ReaColors.success
                                : ReaColors.error,
                          ),
                          _MiniBadge(
                            label: available ? 'Disponible' : 'Indisponible',
                            color: available
                                ? ReaColors.success
                                : ReaColors.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          // Tarif eREA de la prestation (identique pour tous).
                          tr('Prestation'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: ReaColors.textMuted,
                          ),
                        ),
                        Text(
                          money(salon['base_price'], currency),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        tr(label),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FallbackMap extends StatelessWidget {
  const _FallbackMap();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FallbackMapPainter(),
      child: const Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Aperçu cartographique',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: ReaColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _FallbackMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8EEF5),
    );
    final river = Paint()..color = const Color(0xFFBFDBFE);
    final path = Path()
      ..moveTo(0, size.height * 0.08)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.22,
        size.width,
        size.height * 0.05,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(path, river);

    final road = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (final p in [
      [Offset(0.18, 0), Offset(0.36, 1)],
      [Offset(0.76, 0), Offset(0.58, 1)],
      [Offset(0, 0.72), Offset(1, 0.66)],
      [Offset(0.06, 0.32), Offset(0.92, 0.44)],
    ]) {
      canvas.drawLine(
        Offset(p[0].dx * size.width, p[0].dy * size.height),
        Offset(p[1].dx * size.width, p[1].dy * size.height),
        road,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
