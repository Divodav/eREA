import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final int reviewCount;
  final double size;
  final bool showCount;

  const StarRating({
    super.key,
    required this.rating,
    this.reviewCount = 0,
    this.size = 16,
    this.showCount = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          final filled = i < rating.floor();
          final half = !filled && i < rating;
          return Icon(
            half
                ? Icons.star_half_rounded
                : filled
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
            color: ReaColors.yellow,
            size: size,
          );
        }),
        const SizedBox(width: 4),
        Text(
          showCount
              ? '${rating.toStringAsFixed(1)} ($reviewCount)'
              : rating.toStringAsFixed(1),
          style: ReaTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Sélecteur d'étoiles interactif pour les avis
class StarRatingPicker extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double size;

  const StarRatingPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final starValue = (i + 1).toDouble();
        return GestureDetector(
          onTap: () => onChanged(starValue),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              starValue <= value
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: ReaColors.yellow,
              size: size,
            ),
          ),
        );
      }),
    );
  }
}
