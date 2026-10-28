import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';

class Info extends StatelessWidget {
  final String title, message;
  final IconData icon;
  final Widget? action;

  const Info(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.info_outline,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 42, color: ReaColors.yellow),
          ),
          const SizedBox(height: 24),
          Text(
            tr(title),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr(message),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.5,
              color: isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 28), action!],
        ],
      ),
    );
  }
}
