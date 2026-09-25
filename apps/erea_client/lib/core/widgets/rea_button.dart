import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

enum ReaButtonStyle { primary, secondary, tertiary }

class ReaButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ReaButtonStyle style;
  final bool isLoading;
  final Widget? prefixIcon;
  final double? width;

  const ReaButton({
    super.key,
    required this.text,
    this.onPressed,
    this.style = ReaButtonStyle.primary,
    this.isLoading = false,
    this.prefixIcon,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: _buttonStyle,
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _loadingColor,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (prefixIcon != null) ...[
                    prefixIcon!,
                    const SizedBox(width: 8)
                  ],
                  Text(text, style: _textStyle),
                ],
              ),
      ),
    );
  }

  ButtonStyle get _buttonStyle {
    switch (style) {
      case ReaButtonStyle.primary:
        return ElevatedButton.styleFrom(
          backgroundColor: ReaColors.yellow,
          foregroundColor: ReaColors.black,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );
      case ReaButtonStyle.secondary:
        return ElevatedButton.styleFrom(
          backgroundColor: ReaColors.black,
          foregroundColor: ReaColors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );
      case ReaButtonStyle.tertiary:
        return ElevatedButton.styleFrom(
          backgroundColor: ReaColors.grey,
          foregroundColor: ReaColors.black,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );
    }
  }

  TextStyle get _textStyle {
    switch (style) {
      case ReaButtonStyle.primary:
        return ReaTextStyles.labelLarge.copyWith(color: ReaColors.black);
      case ReaButtonStyle.secondary:
        return ReaTextStyles.labelLarge.copyWith(color: ReaColors.white);
      case ReaButtonStyle.tertiary:
        return ReaTextStyles.labelLarge.copyWith(color: ReaColors.black);
    }
  }

  Color get _loadingColor {
    switch (style) {
      case ReaButtonStyle.primary:
        return ReaColors.black;
      case ReaButtonStyle.secondary:
        return ReaColors.white;
      case ReaButtonStyle.tertiary:
        return ReaColors.black;
    }
  }
}
