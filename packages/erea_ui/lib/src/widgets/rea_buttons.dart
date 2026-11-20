import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/rea_colors.dart';
import '../theme/rea_text_styles.dart';

/// Bouton tactile moderne avec micro-interaction de pression et gestion fluide du chargement.
class ReaButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final bool isSecondary;
  final bool isDestructive;
  final bool isLoading;
  final double height;
  final double? width;
  final Color? customBackground;
  final Color? customForeground;

  const ReaButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.leading,
    this.isSecondary = false,
    this.isDestructive = false,
    this.isLoading = false,
    this.height = 54,
    this.width = double.infinity,
    this.customBackground,
    this.customForeground,
  });

  @override
  State<ReaButton> createState() => _ReaButtonState();
}

class _ReaButtonState extends State<ReaButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
      HapticFeedback.lightImpact();
    }
  }

  void _onTapUp(TapUpDetails _) {
    _controller.reverse();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onPressed != null && !widget.isLoading;

    Color bg;
    Color fg;
    BorderSide? border;

    if (widget.isDestructive) {
      bg = widget.isSecondary ? Colors.transparent : ReaColors.error;
      fg = widget.isSecondary ? ReaColors.error : ReaColors.white;
      if (widget.isSecondary) {
        border = const BorderSide(color: ReaColors.error, width: 1.5);
      }
    } else if (widget.isSecondary) {
      bg = widget.customBackground ?? Colors.transparent;
      fg =
          widget.customForeground ??
          (isDarkTheme ? ReaColors.white : ReaColors.black);
      border = BorderSide(
        color: isDarkTheme ? ReaColors.darkBorder : ReaColors.greyBorder,
        width: 1.5,
      );
    } else {
      bg = widget.customBackground ?? ReaColors.yellow;
      fg = widget.customForeground ?? ReaColors.black;
    }

    if (!enabled && !widget.isLoading) {
      bg = isDarkTheme ? const Color(0xFF282828) : const Color(0xFFE5E7EB);
      fg = isDarkTheme ? const Color(0xFF71717A) : const Color(0xFF9CA3AF);
      border = null;
    }

    Widget content = widget.isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.leading != null || widget.icon != null) ...[
                widget.leading ?? Icon(widget.icon, size: 20, color: fg),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ReaTextStyles.labelLarge.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          );

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) =>
          Transform.scale(scale: _scaleAnimation.value, child: child),
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: border ?? BorderSide.none,
            ),
            elevation: (!widget.isSecondary && enabled && !isDarkTheme)
                ? 1.5
                : 0,
            shadowColor: ReaColors.yellow.withValues(alpha: 0.3),
            child: InkWell(
              onTap: enabled ? widget.onPressed : null,
              borderRadius: BorderRadius.circular(14),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
