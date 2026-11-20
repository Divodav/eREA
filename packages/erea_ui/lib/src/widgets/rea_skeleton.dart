import 'package:flutter/material.dart';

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
    final base = widget.baseColor ??
        (dark ? const Color(0xFF23252B) : const Color(0xFFE8E4DA));
    final highlight = widget.highlightColor ??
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
