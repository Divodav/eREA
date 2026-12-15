import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Cadre adaptatif des apps eREA.
///
/// Les écrans sont conçus pour un téléphone en portrait. Sur un grand écran
/// (tablette Android, pliable ouvert, iPad), Android 16 ignore le verrouillage
/// en portrait : plutôt que d'étirer les écrans sur toute la largeur, le
/// contenu s'affiche dans une colonne centrée de la largeur d'un grand
/// téléphone. Les dialogues, feuilles et messages restent dans cette colonne.
/// Sur téléphone, rien ne change.
class ReaAdaptiveFrame extends StatelessWidget {
  const ReaAdaptiveFrame({super.key, required this.child});

  final Widget child;

  /// Au-delà de cette largeur (points logiques), on centre le contenu.
  static const breakpoint = 600.0;

  /// Largeur de la colonne : celle d'un grand téléphone.
  static const columnWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    if (width < breakpoint) return child;

    final column = math.min(columnWidth, width);
    final side = (width - column) / 2;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return ColoredBox(
      color: dark ? const Color(0xFF050505) : const Color(0xFFEDEAE3),
      child: Center(
        child: SizedBox(
          width: column,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.6 : 0.12),
                  blurRadius: 24,
                ),
              ],
            ),
            child: ClipRect(
              child: MediaQuery(
                // La colonne se comporte comme l'écran d'un téléphone : les
                // marges système latérales sont absorbées par le cadre.
                data: media.copyWith(
                  size: Size(column, media.size.height),
                  padding: media.padding.copyWith(
                    left: math.max(0, media.padding.left - side),
                    right: math.max(0, media.padding.right - side),
                  ),
                  viewPadding: media.viewPadding.copyWith(
                    left: math.max(0, media.viewPadding.left - side),
                    right: math.max(0, media.viewPadding.right - side),
                  ),
                  viewInsets: media.viewInsets.copyWith(left: 0, right: 0),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
