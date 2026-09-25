import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';
import '../../../core/widgets/rea_logo.dart';
import '../../../core/widgets/provider_card.dart';
import '../../../core/widgets/category_chip.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/provider_entity.dart';
import '../bloc/home_cubit.dart';
import '../bloc/home_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(LocationService())..initialize(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      body: CustomScrollView(
        slivers: [
          _ReaAppBar(),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          _CategoriesSection(),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          _NearbySection(),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          _TopRatedSection(),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────
// APP BAR
// ───────────────────────────────────────────────
class _ReaAppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 160,
      floating: false,
      pinned: true,
      backgroundColor: ReaColors.black,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: ReaColors.black,
          padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const ReaLogo(fontSize: 32, inverted: true),
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: ReaColors.white,
                    ),
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Barre de recherche rapide
              GestureDetector(
                onTap: () => context.go(AppRoutes.search),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: ReaColors.dark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded,
                          color: Color(0xFF9CA3AF), size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'Rechercher un service ou un pro...',
                        style: ReaTextStyles.bodyMedium
                            .copyWith(color: const Color(0xFF9CA3AF)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// SECTION CATÉGORIES
// ───────────────────────────────────────────────
class _CategoriesSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state is HomeLoading) {
              return _ShimmerRow(count: 3, height: 100);
            }
            if (state is HomeLoaded) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Que recherchez-vous ?', style: ReaTextStyles.h4),
                  const SizedBox(height: 12),
                  Row(
                    children: state.categories
                        .map((cat) => Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: cat == state.categories.last ? 0 : 12,
                                ),
                                child: CategoryCard(
                                  category: cat,
                                  isSelected:
                                      state.selectedCategory?.id == cat.id,
                                  onTap: () {
                                    context.read<HomeCubit>().selectCategory(
                                          state.selectedCategory?.id == cat.id
                                              ? null
                                              : cat,
                                        );
                                  },
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// SECTION PRESTATAIRES PROCHES
// ───────────────────────────────────────────────
class _NearbySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state is HomeLoading) {
              return _ShimmerList(count: 2);
            }
            if (state is HomeLoaded) {
              final providers = state.selectedCategory != null
                  ? state.nearbyProviders
                      .where((p) =>
                          p.categoryIds.contains(state.selectedCategory!.id))
                      .toList()
                  : state.nearbyProviders;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text('Près de vous', style: ReaTextStyles.h4),
                          const SizedBox(width: 6),
                          const Text('📍',
                              style: TextStyle(fontSize: 16)),
                        ],
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.search),
                        child: Text('Voir tout',
                            style: ReaTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (providers.isEmpty)
                    _EmptyProviders()
                  else
                    ...providers.map((p) => ProviderCard(
                          provider: p,
                          distanceKm: state.userPosition != null &&
                                  p.latitude != null &&
                                  p.longitude != null
                              ? LocationService().distanceBetween(
                                  state.userPosition!.latitude,
                                  state.userPosition!.longitude,
                                  p.latitude!,
                                  p.longitude!,
                                )
                              : null,
                          onTap: () => context.push(
                            AppRoutes.providerProfile
                                .replaceAll(':id', p.id),
                          ),
                          onFavoriteTap: () {},
                          onBookTap: () {},
                        )),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// SECTION MIEUX NOTÉS
// ───────────────────────────────────────────────
class _TopRatedSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state is HomeLoaded && state.topRatedProviders.isNotEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Les mieux notés', style: ReaTextStyles.h4),
                      const SizedBox(width: 6),
                      const Text('⭐', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: state.topRatedProviders.length,
                      itemBuilder: (context, i) {
                        final p = state.topRatedProviders[i];
                        return _TopRatedCard(
                          provider: p,
                          onTap: () => context.push(
                            AppRoutes.providerProfile
                                .replaceAll(':id', p.id),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _TopRatedCard extends StatelessWidget {
  final ProviderEntity provider;
  final VoidCallback? onTap;
  const _TopRatedCard({required this.provider, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ReaColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: ReaColors.grey,
              child: Text(
                provider.initials,
                style: ReaTextStyles.h3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              provider.fullName,
              style: ReaTextStyles.labelLarge,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star_rounded,
                    color: ReaColors.yellow, size: 14),
                const SizedBox(width: 3),
                Text(
                  provider.rating.toStringAsFixed(1),
                  style: ReaTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (provider.isVerified)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.verified_rounded,
                      color: ReaColors.yellow, size: 12),
                  const SizedBox(width: 4),
                  Text('Vérifié', style: ReaTextStyles.caption),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// ÉTAT VIDE
// ───────────────────────────────────────────────
class _EmptyProviders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Text('📍', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            'Aucun prestataire trouvé dans cette zone',
            style: ReaTextStyles.bodyMedium
                .copyWith(color: const Color(0xFF9CA3AF)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────
// SHIMMER LOADERS
// ───────────────────────────────────────────────
class _ShimmerList extends StatelessWidget {
  final int count;
  const _ShimmerList({required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (_) => Shimmer.fromColors(
          baseColor: const Color(0xFFE5E7EB),
          highlightColor: const Color(0xFFF9FAFB),
          child: Container(
            height: 88,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: ReaColors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShimmerRow extends StatelessWidget {
  final int count;
  final double height;
  const _ShimmerRow({required this.count, required this.height});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        count,
        (i) => Expanded(
          child: Shimmer.fromColors(
            baseColor: const Color(0xFFE5E7EB),
            highlightColor: const Color(0xFFF9FAFB),
            child: Container(
              height: height,
              margin: EdgeInsets.only(right: i < count - 1 ? 12 : 0),
              decoration: BoxDecoration(
                color: ReaColors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
