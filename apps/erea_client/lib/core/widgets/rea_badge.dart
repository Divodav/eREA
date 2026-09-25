import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

enum BadgeStyle { yellow, black, success, error, warning, neutral }

class ReaBadge extends StatelessWidget {
  final String text;
  final BadgeStyle style;
  final Widget? prefixIcon;

  const ReaBadge({
    super.key,
    required this.text,
    this.style = BadgeStyle.yellow,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (prefixIcon != null) ...[
            prefixIcon!,
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: ReaTextStyles.caption.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color get _bgColor {
    switch (style) {
      case BadgeStyle.yellow:
        return ReaColors.yellow;
      case BadgeStyle.black:
        return ReaColors.black;
      case BadgeStyle.success:
        return const Color(0xFFDCFCE7);
      case BadgeStyle.error:
        return const Color(0xFFFEE2E2);
      case BadgeStyle.warning:
        return const Color(0xFFFFF7ED);
      case BadgeStyle.neutral:
        return ReaColors.grey;
    }
  }

  Color get _textColor {
    switch (style) {
      case BadgeStyle.yellow:
        return ReaColors.black;
      case BadgeStyle.black:
        return ReaColors.white;
      case BadgeStyle.success:
        return const Color(0xFF166534);
      case BadgeStyle.error:
        return const Color(0xFF991B1B);
      case BadgeStyle.warning:
        return const Color(0xFF9A3412);
      case BadgeStyle.neutral:
        return const Color(0xFF4B5563);
    }
  }
}
