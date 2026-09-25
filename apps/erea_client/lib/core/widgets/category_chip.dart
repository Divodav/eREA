import 'package:flutter/material.dart';
import '../../domain/entities/category_entity.dart';
import '../theme/rea_colors.dart';
import '../theme/rea_text_styles.dart';

class CategoryCard extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final VoidCallback? onTap;

  const CategoryCard({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? ReaColors.yellow : ReaColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? ReaColors.yellow : const Color(0xFFE5E7EB),
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: ReaColors.yellow.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              category.iconEmoji ?? '✂️',
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              style: ReaTextStyles.caption.copyWith(
                color: isSelected ? ReaColors.black : const Color(0xFF4B5563),
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryFilterChip extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final VoidCallback? onTap;

  const CategoryFilterChip({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: isSelected ? ReaColors.black : ReaColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? ReaColors.black : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (category.iconEmoji != null) ...[
              Text(category.iconEmoji!, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
            ],
            Text(
              category.name,
              style: ReaTextStyles.bodySmall.copyWith(
                color: isSelected ? ReaColors.white : ReaColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
