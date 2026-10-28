import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/rea_colors.dart';

/// Animation fluide d'ondes radar concentriques pour la recherche de prestataires (C-06)
/// et le mode LIVE (P-08).
class ReaRadarWave extends StatefulWidget {
  final double size;
  final Widget? centerChild;
  final Color waveColor;

  const ReaRadarWave({
    super.key,
    this.size = 220,
    this.centerChild,
    this.waveColor = ReaColors.yellow,
  });

  @override
  State<ReaRadarWave> createState() => _ReaRadarWaveState();
}

class _ReaRadarWaveState extends State<ReaRadarWave>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RadarWavePainter(
                  progress: _controller.value,
                  color: widget.waveColor,
                ),
              );
            },
          ),
          if (widget.centerChild != null)
            widget.centerChild!
          else
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: widget.waveColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.waveColor.withValues(alpha: 0.5),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.search,
                color: ReaColors.black,
                size: 26,
              ),
            ),
        ],
      ),
    );
  }
}

class _RadarWavePainter extends CustomPainter {
  final double progress;
  final Color color;

  _RadarWavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2;

    const ringCount = 3;
    for (int i = 0; i < ringCount; i++) {
      final ringProgress = (progress + (i / ringCount)) % 1.0;
      final radius = 25.0 + (maxRadius - 25.0) * ringProgress;
      final opacity = (1.0 - ringProgress).clamp(0.0, 1.0) * 0.45;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      final fillPaint = Paint()
        ..color = color.withValues(alpha: opacity * 0.15)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(center, radius, fillPaint);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RadarWavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
