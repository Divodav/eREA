import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/rea_button.dart';
import '../../../core/widgets/star_rating.dart';
import 'package:erea_models/erea_models.dart';
import '../bloc/provider_profile_cubit.dart';
import '../bloc/provider_profile_state.dart';

class ProviderProfilePage extends StatelessWidget {
  final String providerId;
  const ProviderProfilePage({super.key, required this.providerId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProviderProfileCubit()..loadProvider(providerId),
      child: const _ProviderProfileView(),
    );
  }
}

class _ProviderProfileView extends StatefulWidget {
  const _ProviderProfileView();

  @override
  State<_ProviderProfileView> createState() => _ProviderProfileViewState();
}

class _ProviderProfileViewState extends State<_ProviderProfileView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      body: BlocBuilder<ProviderProfileCubit, ProviderProfileState>(
        builder: (context, state) {
          if (state is ProviderProfileLoading) {
            return const Center(
              child: CircularProgressIndicator(color: ReaColors.yellow),
            );
          }
          if (state is ProviderProfileError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('❌', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(state.message, style: ReaTextStyles.bodyMedium),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Retour'),
                  ),
                ],
              ),
            );
          }
          if (state is ProviderProfileLoaded) {
            return NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  backgroundColor: ReaColors.white,
                  leading: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: ReaColors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.arrow_back_ios_rounded,
                          size: 18, color: ReaColors.black),
                    ),
                    onPressed: () => context.pop(),
                  ),
                  actions: [
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: ReaColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          state.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color:
                              state.isFavorite ? Colors.red : ReaColors.black,
                        ),
                      ),
                      onPressed: () =>
                          context.read<ProviderProfileCubit>().toggleFavorite(),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: _ProviderHeader(state: state),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    TabBar(
                      controller: _tabController,
                      labelColor: ReaColors.black,
                      unselectedLabelColor: const Color(0xFF9CA3AF),
                      indicatorColor: ReaColors.yellow,
                      indicatorWeight: 3,
                      labelStyle: ReaTextStyles.labelLarge,
                      unselectedLabelStyle: ReaTextStyles.bodySmall,
                      tabs: const [
                        Tab(text: 'Services'),
                        Tab(text: 'Réalisations'),
                        Tab(text: 'Avis'),
                        Tab(text: 'Horaires'),
                      ],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                controller: _tabController,
                children: [
                  _ServicesTab(
                      services: state.services, providerId: state.provider.id),
                  _PortfolioTab(images: state.portfolioImages),
                  _ReviewsTab(reviews: state.reviews, provider: state),
                  const _HoursTab(),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      bottomNavigationBar:
          BlocBuilder<ProviderProfileCubit, ProviderProfileState>(
        builder: (context, state) {
          if (state is! ProviderProfileLoaded) return const SizedBox.shrink();
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(
              color: ReaColors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 20,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: ReaButton(
              text: 'Réserver maintenant',
              onPressed: () => context.push(
                '/booking/${state.provider.id}/${state.services.isNotEmpty ? state.services.first.id : "default"}',
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── HEADER ────────────────────────────────────────────────────────────────────

class _ProviderHeader extends StatelessWidget {
  final ProviderProfileLoaded state;
  const _ProviderHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final p = state.provider;
    return Container(
      color: ReaColors.white,
      padding: const EdgeInsets.fromLTRB(20, 80, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: ReaColors.grey,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(child: Text(p.initials, style: ReaTextStyles.h2)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(p.fullName, style: ReaTextStyles.h3)),
                        if (p.isVerified)
                          const Icon(Icons.verified_rounded,
                              color: ReaColors.yellow, size: 20),
                      ],
                    ),
                    const SizedBox(height: 4),
                    StarRating(rating: p.rating, reviewCount: p.reviewCount),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 14, color: Color(0xFF9CA3AF)),
                        const SizedBox(width: 4),
                        Text(
                          state.distanceKm != null
                              ? '${state.distanceKm!.toStringAsFixed(1)} km'
                              : p.address ?? '',
                          style: ReaTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (p.bio != null) ...[
            const SizedBox(height: 12),
            Text(
              p.bio!,
              style: ReaTextStyles.bodySmall
                  .copyWith(color: const Color(0xFF4B5563)),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (p.offersHomeService)
                _InfoChip(
                  icon: Icons.home_rounded,
                  label:
                      'Déplacement jusqu\'à ${p.homeServiceRadius?.toInt() ?? 5} km',
                ),
              const SizedBox(width: 8),
              if (p.isVerified)
                const _InfoChip(
                  icon: Icons.verified_rounded,
                  label: 'Vérifié REA',
                  isHighlighted: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isHighlighted;
  const _InfoChip(
      {required this.icon, required this.label, this.isHighlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isHighlighted
            ? ReaColors.yellow.withValues(alpha: 0.15)
            : ReaColors.grey,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 12,
              color: isHighlighted ? ReaColors.black : const Color(0xFF4B5563)),
          const SizedBox(width: 4),
          Text(label,
              style: ReaTextStyles.caption.copyWith(
                fontWeight: FontWeight.w500,
                color:
                    isHighlighted ? ReaColors.black : const Color(0xFF4B5563),
              )),
        ],
      ),
    );
  }
}

// ── ONGLET SERVICES ───────────────────────────────────────────────────────────

class _ServicesTab extends StatelessWidget {
  final List<ServiceEntity> services;
  final String providerId;
  const _ServicesTab({required this.services, required this.providerId});

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return const Center(
          child: Text('Aucun service disponible',
              style: ReaTextStyles.bodyMedium));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final s = services[i];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: ReaColors.white, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: ReaTextStyles.labelLarge),
                    if (s.description != null) ...[
                      const SizedBox(height: 4),
                      Text(s.description!,
                          style: ReaTextStyles.bodySmall
                              .copyWith(color: const Color(0xFF6B7280)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded,
                            size: 13, color: Color(0xFF9CA3AF)),
                        const SizedBox(width: 4),
                        Text(s.formattedDuration, style: ReaTextStyles.caption),
                        if (s.availableAtHome) ...[
                          const SizedBox(width: 10),
                          const Icon(Icons.home_rounded,
                              size: 13, color: Color(0xFF9CA3AF)),
                          const SizedBox(width: 4),
                          const Text('À domicile',
                              style: ReaTextStyles.caption),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${s.price.toStringAsFixed(0)} \$',
                      style: ReaTextStyles.h4),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => context.push('/booking/$providerId/${s.id}'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: ReaColors.yellow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('Réserver',
                          style: ReaTextStyles.caption
                              .copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── ONGLET RÉALISATIONS ───────────────────────────────────────────────────────

class _PortfolioTab extends StatelessWidget {
  final List<String> images;
  const _PortfolioTab({required this.images});

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('📷', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text('Aucune réalisation pour le moment',
                style: ReaTextStyles.bodyMedium),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: images.length,
      itemBuilder: (context, i) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: images[i],
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: ReaColors.grey),
          errorWidget: (_, __, ___) => Container(
            color: ReaColors.grey,
            child: const Icon(Icons.image_not_supported_outlined,
                color: Color(0xFF9CA3AF)),
          ),
        ),
      ),
    );
  }
}

// ── ONGLET AVIS ───────────────────────────────────────────────────────────────

class _ReviewsTab extends StatelessWidget {
  final List<ReviewEntity> reviews;
  final ProviderProfileLoaded provider;
  const _ReviewsTab({required this.reviews, required this.provider});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: ReaColors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Column(
                children: [
                  Text(provider.provider.rating.toStringAsFixed(1),
                      style: ReaTextStyles.h1.copyWith(fontSize: 42)),
                  StarRating(
                      rating: provider.provider.rating,
                      reviewCount: 0,
                      showCount: false),
                  const SizedBox(height: 4),
                  Text('${provider.provider.reviewCount} avis',
                      style: ReaTextStyles.bodySmall),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: List.generate(5, (i) {
                    final star = 5 - i;
                    final frac = star == 5
                        ? 0.7
                        : star == 4
                            ? 0.2
                            : 0.1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Text('$star', style: ReaTextStyles.caption),
                          const SizedBox(width: 4),
                          const Icon(Icons.star_rounded,
                              size: 10, color: ReaColors.yellow),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: frac.toDouble(),
                                backgroundColor: ReaColors.grey,
                                valueColor: const AlwaysStoppedAnimation(
                                    ReaColors.yellow),
                                minHeight: 6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...reviews.map((r) => _ReviewCard(review: r)),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ReviewEntity review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: ReaColors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: ReaColors.grey,
                child: Text(
                  review.clientName.isNotEmpty
                      ? review.clientName[0].toUpperCase()
                      : 'C',
                  style: ReaTextStyles.labelLarge,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.clientName, style: ReaTextStyles.labelLarge),
                    Text(
                      '${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
                      style: ReaTextStyles.caption,
                    ),
                  ],
                ),
              ),
              StarRating(rating: review.rating, showCount: false, size: 13),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(review.comment!,
                style: ReaTextStyles.bodySmall
                    .copyWith(color: const Color(0xFF4B5563))),
          ],
        ],
      ),
    );
  }
}

// ── ONGLET HORAIRES ───────────────────────────────────────────────────────────

class _HoursTab extends StatelessWidget {
  const _HoursTab();

  static const _schedule = [
    ('Lundi', '08:00 – 18:00', true),
    ('Mardi', '08:00 – 18:00', true),
    ('Mercredi', '08:00 – 18:00', true),
    ('Jeudi', '08:00 – 18:00', true),
    ('Vendredi', '08:00 – 19:00', true),
    ('Samedi', '09:00 – 17:00', true),
    ('Dimanche', 'Fermé', false),
  ];

  @override
  Widget build(BuildContext context) {
    final days = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche'
    ];
    final today = days[DateTime.now().weekday - 1];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: ReaColors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: _schedule.map((day) {
              final isToday = day.$1 == today;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(day.$1,
                          style: ReaTextStyles.bodySmall.copyWith(
                            fontWeight:
                                isToday ? FontWeight.w700 : FontWeight.w400,
                            color: isToday
                                ? ReaColors.black
                                : const Color(0xFF6B7280),
                          )),
                    ),
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: ReaColors.yellow,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('Aujourd\'hui',
                            style: ReaTextStyles.caption
                                .copyWith(fontWeight: FontWeight.w700)),
                      ),
                    const Spacer(),
                    Text(day.$2,
                        style: ReaTextStyles.bodySmall.copyWith(
                          color: day.$3
                              ? ReaColors.black
                              : const Color(0xFF9CA3AF),
                          fontWeight:
                              isToday ? FontWeight.w600 : FontWeight.w400,
                        )),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ── TAB BAR DELEGATE ──────────────────────────────────────────────────────────

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: ReaColors.white, child: tabBar);
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate old) => tabBar != old.tabBar;
}
