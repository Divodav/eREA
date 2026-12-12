import 'package:flutter/material.dart';

import '../theme/rea_colors.dart';

/// Squelette de chargement animé (effet « shimmer ») du design system eREA.
///
/// Utilisé à la place des indicateurs circulaires pour donner un aperçu de la
/// structure à venir pendant les chargements réseau (recherche de pros, devis).
/// Respecte la préférence système de réduction des animations.
class ReaSkeleton extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;
  final bool circle;
  final Color? baseColor;
  final Color? highlightColor;

  const ReaSkeleton({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 8,
    this.circle = false,
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<ReaSkeleton> createState() => _ReaSkeletonState();
}

class _ReaSkeletonState extends State<ReaSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base =
        widget.baseColor ??
        (dark ? const Color(0xFF23252B) : const Color(0xFFE8E4DA));
    final highlight =
        widget.highlightColor ??
        (dark ? const Color(0xFF2F323B) : const Color(0xFFF7F4EC));
    final radius = widget.circle ? widget.height / 2 : widget.radius;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Bande lumineuse qui balaie le squelette de gauche à droite.
          final shift = -2.0 + 4.0 * _controller.value;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment(shift - 1, 0),
                end: Alignment(shift + 1, 0),
                colors: [base, highlight, base],
                stops: const [0.32, 0.5, 0.68],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Ligne de texte squelettée prête à l'emploi.
class ReaSkeletonLine extends StatelessWidget {
  final double width;
  final double height;

  const ReaSkeletonLine({
    super.key,
    this.width = double.infinity,
    this.height = 11,
  });

  @override
  Widget build(BuildContext context) {
    return ReaSkeleton(width: width, height: height, radius: height / 2);
  }
}

/// Surface partagée pour composer des squelettes qui gardent la géométrie des cartes eREA.
class ReaSkeletonPanel extends StatelessWidget {
  final Widget child;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry padding;

  const ReaSkeletonPanel({
    super.key,
    required this.child,
    this.height,
    this.radius = 18,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
      ),
      child: child,
    );
  }
}

/// Liste de remplacement pour le premier chargement d'une liste distante.
class ReaSkeletonList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  final bool showLeading;

  const ReaSkeletonList({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 82,
    this.padding = const EdgeInsets.all(16),
    this.showLeading = true,
  });

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: padding,
    itemCount: itemCount,
    separatorBuilder: (_, _) => const SizedBox(height: 12),
    itemBuilder: (context, index) => ReaSkeletonPanel(
      height: itemHeight,
      child: Row(
        children: [
          if (showLeading) ...[
            const ReaSkeleton(width: 42, height: 42, circle: true),
            const SizedBox(width: 12),
          ],
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReaSkeletonLine(width: 128, height: 12),
                SizedBox(height: 9),
                ReaSkeletonLine(width: 178, height: 9),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Formulaire générique pendant le premier chargement de données distantes.
class ReaSkeletonForm extends StatelessWidget {
  final int fieldCount;
  final EdgeInsetsGeometry padding;

  const ReaSkeletonForm({
    super.key,
    this.fieldCount = 4,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 28),
  });

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: padding,
    children: [
      const ReaSkeletonLine(width: 176, height: 18),
      const SizedBox(height: 18),
      for (var index = 0; index < fieldCount; index++) ...[
        ReaSkeletonPanel(
          // 14 + 14 de marge, 2 de bordure et 53 de contenu.
          height: 84,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ReaSkeletonLine(width: 92 + (index % 3) * 24, height: 9),
              const SizedBox(height: 11),
              const ReaSkeleton(height: 33, radius: 10),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      const ReaSkeleton(height: 50, radius: 12),
    ],
  );
}
