import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:erea_models/erea_models.dart';
import 'package:erea_ui/erea_ui.dart';

class ProviderCard extends StatelessWidget {
  final ProviderEntity provider;
  final ServiceEntity? featuredService;
  final double? distanceKm;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;
  final VoidCallback? onBookTap;

  const ProviderCard({
    super.key,
    required this.provider,
    this.featuredService,
    this.distanceKm,
    this.onTap,
    this.onFavoriteTap,
    this.isFavorite = false,
    this.onBookTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ReaColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Photo
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: provider.photoUrl != null
                      ? CachedNetworkImage(
                          imageUrl: provider.photoUrl!,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              _AvatarPlaceholder(provider.initials),
                          errorWidget: (_, __, ___) =>
                              _AvatarPlaceholder(provider.initials),
                        )
                      : _AvatarPlaceholder(provider.initials),
                ),
                if (provider.isVerified)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: ReaColors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: ReaColors.yellow,
                        size: 14,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            // Infos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    provider.fullName,
                    style: ReaTextStyles.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: ReaColors.yellow, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        '${provider.rating.toStringAsFixed(1)} · ${provider.reviewCount} avis',
                        style: ReaTextStyles.bodySmall,
                      ),
                      if (distanceKm != null) ...[
                        const Text(' · ', style: ReaTextStyles.bodySmall),
                        Text(
                          _formatDistance(distanceKm!),
                          style: ReaTextStyles.bodySmall,
                        ),
                      ],
                    ],
                  ),
                  if (featuredService != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${featuredService!.name} — ${featuredService!.price.toStringAsFixed(0)} \$',
                      style: ReaTextStyles.bodySmall.copyWith(
                        color: const Color(0xFF4B5563),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (provider.offersHomeService) ...[
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(Icons.home_rounded,
                            size: 12, color: Color(0xFF9CA3AF)),
                        SizedBox(width: 4),
                        Text(
                          'Déplacement possible',
                          style: ReaTextStyles.caption,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Actions
            Column(
              children: [
                if (onFavoriteTap != null)
                  GestureDetector(
                    onTap: onFavoriteTap,
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? Colors.red : const Color(0xFF9CA3AF),
                      size: 20,
                    ),
                  ),
                const SizedBox(height: 8),
                if (onBookTap != null)
                  GestureDetector(
                    onTap: onBookTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: ReaColors.yellow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Réserver',
                        style: ReaTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ReaColors.black,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  final String initials;
  const _AvatarPlaceholder(this.initials);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: ReaColors.grey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          initials,
          style: ReaTextStyles.h4.copyWith(color: ReaColors.dark),
        ),
      ),
    );
  }
}
