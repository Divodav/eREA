import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_models/erea_models.dart';
import 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(const SearchInitial());

  Future<void> initialize() async {
    emit(const SearchLoading());
    final categories = await _loadCategories();
    final results = await _search('', const SearchFilters());
    emit(SearchLoaded(categories: categories, results: results));
  }

  Future<void> search(String query) async {
    final current = state;
    if (current is! SearchLoaded) return;

    emit(current.copyWith(query: query, isLoadingMore: true));
    await Future.delayed(const Duration(milliseconds: 400)); // debounce

    final results = await _search(query, current.filters);
    if (state is SearchLoaded) {
      emit((state as SearchLoaded).copyWith(
        results: results,
        isLoadingMore: false,
      ));
    }
  }

  Future<void> applyFilters(SearchFilters filters) async {
    final current = state;
    if (current is! SearchLoaded) return;

    emit(current.copyWith(filters: filters, isLoadingMore: true));
    final results = await _search(current.query, filters);
    if (state is SearchLoaded) {
      emit((state as SearchLoaded).copyWith(
        results: results,
        isLoadingMore: false,
      ));
    }
  }

  void toggleMapView() {
    final current = state;
    if (current is SearchLoaded) {
      emit(current.copyWith(isMapView: !current.isMapView));
    }
  }

  void resetFilters() {
    applyFilters(const SearchFilters());
  }

  // --- Mock data (à remplacer par des appels Supabase) ---

  Future<List<CategoryEntity>> _loadCategories() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return const [
      CategoryEntity(id: '1', name: 'Coiffure homme', iconEmoji: '👨'),
      CategoryEntity(id: '2', name: 'Coiffure femme', iconEmoji: '👩'),
      CategoryEntity(id: '3', name: 'Onglerie', iconEmoji: '💅'),
    ];
  }

  Future<List<ProviderEntity>> _search(
      String query, SearchFilters filters) async {
    await Future.delayed(const Duration(milliseconds: 300));
    // Mock providers
    final all = [
      const ProviderEntity(
        id: '1',
        firstName: 'Kevin',
        lastName: 'Barber',
        rating: 4.8,
        reviewCount: 142,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['1'],
        latitude: 0.01,
        longitude: 0.01,
        bio: 'Barbier professionnel depuis 10 ans.',
      ),
      const ProviderEntity(
        id: '2',
        firstName: 'Marie',
        lastName: 'Style',
        rating: 4.6,
        reviewCount: 89,
        isVerified: true,
        offersHomeService: false,
        categoryIds: ['2'],
        latitude: 0.02,
        longitude: 0.02,
      ),
      const ProviderEntity(
        id: '3',
        firstName: 'Naomi',
        lastName: 'Nails',
        rating: 4.9,
        reviewCount: 203,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['3'],
        latitude: 0.015,
        longitude: 0.005,
      ),
      const ProviderEntity(
        id: '4',
        firstName: 'Sandra',
        lastName: 'Beauty',
        rating: 5.0,
        reviewCount: 314,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['2'],
        latitude: 0.03,
        longitude: 0.01,
      ),
      const ProviderEntity(
        id: '5',
        firstName: 'Marco',
        lastName: 'Coiff',
        rating: 4.9,
        reviewCount: 167,
        isVerified: false,
        offersHomeService: false,
        categoryIds: ['1'],
        latitude: 0.025,
        longitude: 0.02,
      ),
    ];

    var results = all.where((p) {
      // Filtre texte
      if (query.isNotEmpty) {
        final q = query.toLowerCase();
        if (!p.fullName.toLowerCase().contains(q)) return false;
      }
      // Filtre catégorie
      if (filters.categoryId != null) {
        if (!p.categoryIds.contains(filters.categoryId)) return false;
      }
      // Filtre note
      if (filters.minRating != null && p.rating < filters.minRating!) {
        return false;
      }
      // Filtre mode
      if (filters.modeFilter == 'at_home' && !p.offersHomeService) {
        return false;
      }
      return true;
    }).toList();

    // Tri par note
    results.sort((a, b) => b.rating.compareTo(a.rating));
    return results;
  }
}
