import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';

class Field extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final bool secret, requiredField;
  final int lines;
  final IconData? icon;
  final String? hint;
  final String? Function(String?)? validator;
  final TextCapitalization textCapitalization;
  final String? helperText;
  final bool readOnly;

  const Field(
    this.label,
    this.controller, {
    super.key,
    this.keyboard,
    this.secret = false,
    this.requiredField = true,
    this.lines = 1,
    this.icon,
    this.hint,
    this.validator,
    this.textCapitalization = TextCapitalization.none,
    this.helperText,
    this.readOnly = false,
  });

  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.secret;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: widget.controller,
        keyboardType: widget.keyboard,
        readOnly: widget.readOnly,
        textCapitalization: widget.textCapitalization,
        obscureText: _obscured,
        maxLines: widget.secret ? 1 : widget.lines,
        textInputAction: widget.lines > 1
            ? TextInputAction.newline
            : TextInputAction.next,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          color: isDark ? ReaColors.white : ReaColors.black,
        ),
        decoration: InputDecoration(
          labelText: tr(widget.label),
          hintText: widget.hint,
          helperText: widget.helperText != null ? tr(widget.helperText!) : null,
          helperMaxLines: 2,
          helperStyle: TextStyle(
            fontSize: 11.5,
            color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
          ),
          prefixIcon: widget.icon != null
              ? Icon(
                  widget.icon,
                  size: 20,
                  color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                )
              : null,
          suffixIcon: widget.secret
              ? IconButton(
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                  tooltip: _obscured ? tr('Afficher') : tr('Masquer'),
                  onPressed: () => setState(() => _obscured = !_obscured),
                )
              : null,
        ),
        validator: widget.validator ??
            (v) => widget.requiredField && (v?.trim().isEmpty ?? true)
                ? tr('Ce champ est obligatoire.')
                : null,
      ),
    );
  }
}
