import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';

class Detail extends StatelessWidget {
  final String label, value;

  const Detail(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
