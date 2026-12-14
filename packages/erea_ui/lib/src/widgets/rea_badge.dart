import 'package:flutter/material.dart';

import '../theme/rea_colors.dart';

/// Badge de statut moderne et épuré avec puce de couleur et texte contrasté.
class ReaBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool isPulsing;
  final IconData? icon;

  const ReaBadge({
    super.key,
    required this.label,
    required this.color,
    this.isPulsing = false,
    this.icon,
  });

  factory ReaBadge.status(String status, {String? customLabel}) {
    Color color;
    switch (status.toLowerCase()) {
      case 'completed':
      case 'approved':
      case 'success':
      case 'done':
        color = ReaColors.success;
        break;
      case 'cancelled':
      case 'rejected':
      case 'failed':
        color = ReaColors.error;
        break;
      case 'in_progress':
      case 'live':
        color = ReaColors.yellow;
        break;
      case 'accepted':
      case 'en_route':
        color = ReaColors.info;
        break;
      default:
        color = ReaColors.statusPending;
    }

    return ReaBadge(
      label: customLabel ?? status,
      color: color,
      isPulsing:
          status.toLowerCase() == 'live' ||
          status.toLowerCase() == 'in_progress',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPulsing) ...[
            _PulsingDot(color: color),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_controller),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.5),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}
