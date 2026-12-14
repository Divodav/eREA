part of 'salon_page.dart';

class _SalonHero extends StatelessWidget {
  final bool enabled;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _SalonHero({
    required this.enabled,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: enabled
            ? ReaColors.yellow.withValues(alpha: 0.1)
            : (isDark ? ReaColors.darkCard : Colors.white),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: enabled
              ? ReaColors.yellow.withValues(alpha: 0.45)
              : (isDark ? ReaColors.darkBorder : _SalonPageState._hairline),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              enabled ? Icons.storefront_rounded : Icons.home_work_outlined,
              size: 19,
              color: isDark ? ReaColors.yellow : _SalonPageState._accentInk,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Salon actif'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? tr('Votre salon est visible par les clients.')
                      : tr('Vous proposez uniquement à domicile.'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.35,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: ReaColors.yellow,
            activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  final bool isDark;
  final Widget child;
  final EdgeInsets padding;

  const _Surface({
    required this.isDark,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 12, 12, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _MissionWarning extends StatelessWidget {
  final bool isDark;

  const _MissionWarning({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReaColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: ReaColors.warning,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('Le salon ne peut pas être modifié pendant une mission.'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.35,
                color: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
