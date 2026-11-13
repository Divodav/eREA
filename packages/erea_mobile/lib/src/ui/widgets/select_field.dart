import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../helpers.dart';

class SelectOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const SelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

class SelectField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<SelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final IconData? icon;
  final String? hint;
  final String? sheetTitle;
  final String? sheetSubtitle;
  final String? emptyMessage;

  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.hint,
    this.sheetTitle,
    this.sheetSubtitle,
    this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedOption = options.cast<SelectOption<T>?>().firstWhere(
          (o) => o?.value == value,
          orElse: () => null,
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openSheet(context),
        borderRadius: BorderRadius.circular(14),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: tr(label),
            hintText: hint != null ? tr(hint!) : null,
            prefixIcon: icon != null
                ? Icon(
                    icon,
                    size: 20,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  )
                : null,
            suffixIcon: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
          isEmpty: selectedOption == null,
          child: Text(
            selectedOption != null
                ? tr(selectedOption.label)
                : (hint != null ? tr(hint!) : ''),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: selectedOption != null
                  ? (isDark ? ReaColors.white : ReaColors.black)
                  : ReaColors.textSubtle,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSheet(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final selected = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E24) : ReaColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              // Drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF3F3F46)
                        : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // En-tête
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(sheetTitle ?? label),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: isDark ? ReaColors.white : ReaColors.black,
                            ),
                          ),
                          if (sheetSubtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              tr(sheetSubtitle!),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: tr('Fermer'),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
              // Liste des options
              Flexible(
                child: options.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            tr(emptyMessage ?? 'Aucune option disponible'),
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        itemCount: options.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final opt = options[index];
                          final isSelected = opt.value == value;

                          return InkWell(
                            onTap: () =>
                                Navigator.of(sheetContext).pop(opt.value),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? ReaColors.yellow.withValues(alpha: 0.12)
                                    : (isDark
                                        ? const Color(0xFF26262B)
                                        : const Color(0xFFF9FAFB)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? ReaColors.yellow
                                      : (isDark
                                          ? const Color(0xFF3F3F46)
                                          : ReaColors.greyBorder),
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  if (opt.icon != null) ...[
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? ReaColors.yellow
                                            : (isDark
                                                ? const Color(0xFF323238)
                                                : const Color(0xFFEEF2F6)),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        opt.icon,
                                        size: 20,
                                        color: isSelected
                                            ? ReaColors.black
                                            : (isDark
                                                ? const Color(0xFFD4D4D8)
                                                : ReaColors.textMuted),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tr(opt.label),
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 14.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isDark
                                                ? ReaColors.white
                                                : ReaColors.black,
                                          ),
                                        ),
                                        if (opt.subtitle != null) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            tr(opt.subtitle!),
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              color: isDark
                                                  ? const Color(0xFF9CA3AF)
                                                  : ReaColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: ReaColors.yellow,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );

    if (selected != null && selected != value) {
      onChanged(selected);
    }
  }
}
