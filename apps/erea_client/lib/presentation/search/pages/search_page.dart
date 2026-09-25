import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';
import '../../../core/widgets/provider_card.dart';
import '../../../core/widgets/category_chip.dart';
import '../../../core/router/app_router.dart';
import '../bloc/search_cubit.dart';
import '../bloc/search_state.dart';
import '../widgets/filter_sheet.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SearchCubit()..initialize(),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      body: SafeArea(
        child: Column(
          children: [
            _SearchHeader(searchCtrl: _searchCtrl),
            _CategoryFilters(),
            _FilterBar(),
            Expanded(child: _ResultsList()),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// HEADER AVEC BARRE DE RECHERCHE
// ───────────────────────────────────────────────
class _SearchHeader extends StatelessWidget {
  final TextEditingController searchCtrl;
  const _SearchHeader({required this.searchCtrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ReaColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: searchCtrl,
              autofocus: false,
              style: ReaTextStyles.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Rechercher un service, un pro...',
                hintStyle: ReaTextStyles.bodyMedium
                    .copyWith(color: const Color(0xFF9CA3AF)),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: Color(0xFF9CA3AF)),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: searchCtrl,
                  builder: (_, value, __) => value.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            searchCtrl.clear();
                            context.read<SearchCubit>().search('');
                          },
                        )
                      : const SizedBox.shrink(),
                ),
                filled: true,
                fillColor: ReaColors.grey,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
              ),
              onChanged: (v) => context.read<SearchCubit>().search(v),
            ),
          ),
          const SizedBox(width: 10),
          // Toggle carte / liste
          BlocBuilder<SearchCubit, SearchState>(
            builder: (context, state) {
              final isMap =
                  state is SearchLoaded && state.isMapView;
              return GestureDetector(
                onTap: () => context.read<SearchCubit>().toggleMapView(),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isMap ? ReaColors.black : ReaColors.grey,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isMap ? Icons.list_rounded : Icons.map_rounded,
                    color: isMap ? ReaColors.white : ReaColors.black,
                    size: 20,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────
// FILTRES CATÉGORIES
// ───────────────────────────────────────────────
class _CategoryFilters extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        if (state is! SearchLoaded) return const SizedBox.shrink();
        return Container(
          color: ReaColors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // "Tous"
                GestureDetector(
                  onTap: () => context
                      .read<SearchCubit>()
                      .applyFilters(state.filters.copyWith(categoryId: null)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: state.filters.categoryId == null
                          ? ReaColors.black
                          : ReaColors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: state.filters.categoryId == null
                            ? ReaColors.black
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Text(
                      'Tous',
                      style: ReaTextStyles.bodySmall.copyWith(
                        color: state.filters.categoryId == null
                            ? ReaColors.white
                            : ReaColors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                ...state.categories.map((cat) => CategoryFilterChip(
                      category: cat,
                      isSelected: state.filters.categoryId == cat.id,
                      onTap: () {
                        final newId =
                            state.filters.categoryId == cat.id ? null : cat.id;
                        context
                            .read<SearchCubit>()
                            .applyFilters(state.filters.copyWith(categoryId: newId));
                      },
                    )),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────────────────────────────
// BARRE DE FILTRES AVANCÉS
// ───────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        if (state is! SearchLoaded) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // Bouton Filtres
              GestureDetector(
                onTap: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (sheetCtx) => FilterSheet(
                    initialFilters: state.filters,
                    onApply: (filters) =>
                        context.read<SearchCubit>().applyFilters(filters),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: state.filters.hasActiveFilters
                        ? ReaColors.yellow
                        : ReaColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: state.filters.hasActiveFilters
                          ? ReaColors.yellow
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.tune_rounded, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        state.filters.hasActiveFilters
                            ? 'Filtres (${state.filters.activeFilterCount})'
                            : 'Filtres',
                        style: ReaTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Résultats count
              Expanded(
                child: Text(
                  '${state.results.length} résultat${state.results.length > 1 ? "s" : ""}',
                  style: ReaTextStyles.bodySmall
                      .copyWith(color: const Color(0xFF6B7280)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ───────────────────────────────────────────────
// LISTE DES RÉSULTATS
// ───────────────────────────────────────────────
class _ResultsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        if (state is SearchLoading) {
          return _SearchShimmer();
        }

        if (state is SearchLoaded) {
          if (state.isLoadingMore) {
            return _SearchShimmer();
          }

          if (state.results.isEmpty) {
            return _EmptyResults();
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            itemCount: state.results.length,
            itemBuilder: (context, i) {
              final provider = state.results[i];
              return ProviderCard(
                provider: provider,
                onTap: () => context.push(
                  AppRoutes.providerProfile.replaceAll(':id', provider.id),
                ),
                onFavoriteTap: () {},
                onBookTap: () {},
              );
            },
          );
        }

        if (state is SearchError) {
          return Center(
            child: Text(state.message, style: ReaTextStyles.bodyMedium),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _EmptyResults extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text('Aucun résultat', style: ReaTextStyles.h4),
            const SizedBox(height: 8),
            Text(
              'Essayez de modifier vos filtres ou votre recherche.',
              style: ReaTextStyles.bodyMedium
                  .copyWith(color: const Color(0xFF9CA3AF)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => context.read<SearchCubit>().resetFilters(),
              child: Text(
                'Réinitialiser les filtres',
                style: ReaTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ReaColors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      itemCount: 5,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: const Color(0xFFE5E7EB),
        highlightColor: const Color(0xFFF9FAFB),
        child: Container(
          height: 88,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
