import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';
import '../../../core/widgets/provider_card.dart';
import '../../../core/widgets/star_rating.dart';
import '../../../domain/entities/provider_entity.dart';
import '../../../core/router/app_router.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  // Mock favorites — TODO: charger depuis Supabase favorites table
  final List<ProviderEntity> _favorites = [
    ProviderEntity(
      id: '1', firstName: 'Kevin', lastName: 'Barber',
      rating: 4.8, reviewCount: 142, isVerified: true,
      offersHomeService: true, categoryIds: ['1'],
    ),
    ProviderEntity(
      id: '3', firstName: 'Naomi', lastName: 'Nails',
      rating: 4.9, reviewCount: 203, isVerified: true,
      offersHomeService: true, categoryIds: ['3'],
    ),
    ProviderEntity(
      id: '4', firstName: 'Sandra', lastName: 'Beauty',
      rating: 5.0, reviewCount: 314, isVerified: true,
      offersHomeService: false, categoryIds: ['2'],
    ),
  ];

  void _removeFavorite(String providerId) {
    setState(() => _favorites.removeWhere((p) => p.id == providerId));
    // TODO: DELETE from Supabase favorites table
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      appBar: AppBar(
        title: const Text('Mes favoris'),
        actions: [
          if (_favorites.isNotEmpty)
            TextButton(
              onPressed: () {},
              child: Text(
                '${_favorites.length} pro${_favorites.length > 1 ? "s" : ""}',
                style: ReaTextStyles.bodySmall
                    .copyWith(color: const Color(0xFF6B7280)),
              ),
            ),
        ],
      ),
      body: _favorites.isEmpty
          ? _EmptyFavorites()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _favorites.length,
              itemBuilder: (context, i) {
                final provider = _favorites[i];
                return ProviderCard(
                  provider: provider,
                  isFavorite: true,
                  onFavoriteTap: () => _removeFavorite(provider.id),
                  onTap: () => context.push(
                    AppRoutes.providerProfile.replaceAll(':id', provider.id),
                  ),
                  onBookTap: () => context.push(
                    '/booking/${provider.id}/default',
                  ),
                );
              },
            ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('❤️', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text('Aucun favori', style: ReaTextStyles.h4),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des prestataires à vos favoris pour les retrouver facilement.',
              style: ReaTextStyles.bodyMedium
                  .copyWith(color: const Color(0xFF9CA3AF)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go(AppRoutes.search),
              child: const Text('Trouver un prestataire'),
            ),
          ],
        ),
      ),
    );
  }
}
