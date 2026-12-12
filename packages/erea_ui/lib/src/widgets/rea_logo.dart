import 'package:flutter/material.dart';

import '../theme/rea_colors.dart';

/// Composant officiel du logo eREA.
/// Affiche la version claire (sur fond blanc/gris) ou sombre (sur fond noir/anthracite).
class ReaLogo extends StatelessWidget {
  final double height;
  final double? width;
  final bool isDark;
  final bool animated;
  final String? heroTag;

  const ReaLogo({
    super.key,
    this.height = 48,
    this.width,
    this.isDark = false,
    this.animated = false,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final assetPath = isDark
        ? 'assets/images/logo_dark.png'
        : 'assets/images/logo.png';

    Widget imageWidget = Image.asset(
      assetPath,
      package: 'erea_ui',
      height: height,
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          assetPath,
          height: height,
          width: width,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            // Repli typographique élégant si l'asset binaire n'est pas encore disponible
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'REA',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: ReaColors.black,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'VOTRE STYLE, EN UN CLIC.',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (heroTag != null) {
      imageWidget = Hero(tag: heroTag!, child: imageWidget);
    }

    if (!animated) return imageWidget;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.85, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Opacity(
          opacity: ((scale - 0.85) / 0.15).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: imageWidget,
    );
  }
}
