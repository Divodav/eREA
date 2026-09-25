import 'package:equatable/equatable.dart';
import '../../../domain/entities/provider_entity.dart';
import '../../../domain/entities/category_entity.dart';

class SearchFilters extends Equatable {
  final double maxDistanceKm;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final String? availabilityFilter; // now | today | tomorrow | custom
  final String? modeFilter;         // at_provider | at_home | both
  final String? categoryId;

  const SearchFilters({
    this.maxDistanceKm = 5.0,
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.availabilityFilter,
    this.modeFilter,
    this.categoryId,
  });

  SearchFilters copyWith({
    double? maxDistanceKm,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? availabilityFilter,
    String? modeFilter,
    String? categoryId,
  }) =>
      SearchFilters(
        maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
        minPrice: minPrice ?? this.minPrice,
        maxPrice: maxPrice ?? this.maxPrice,
        minRating: minRating ?? this.minRating,
        availabilityFilter: availabilityFilter ?? this.availabilityFilter,
        modeFilter: modeFilter ?? this.modeFilter,
        categoryId: categoryId ?? this.categoryId,
      );

  bool get hasActiveFilters =>
      maxDistanceKm != 5.0 ||
      minPrice != null ||
      maxPrice != null ||
      minRating != null ||
      availabilityFilter != null ||
      modeFilter != null ||
      categoryId != null;

  int get activeFilterCount {
    int count = 0;
    if (maxDistanceKm != 5.0) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (minRating != null) count++;
    if (availabilityFilter != null) count++;
    if (modeFilter != null) count++;
    if (categoryId != null) count++;
    return count;
  }

  @override
  List<Object?> get props => [
        maxDistanceKm, minPrice, maxPrice,
        minRating, availabilityFilter, modeFilter, categoryId,
      ];
}

abstract class SearchState extends Equatable {
  const SearchState();
  @override
  List<Object?> get props => [];
}

class SearchInitial extends SearchState {
  const SearchInitial();
}

class SearchLoading extends SearchState {
  const SearchLoading();
}

class SearchLoaded extends SearchState {
  final String query;
  final List<ProviderEntity> results;
  final List<CategoryEntity> categories;
  final SearchFilters filters;
  final bool isMapView;
  final bool isLoadingMore;

  const SearchLoaded({
    this.query = '',
    this.results = const [],
    this.categories = const [],
    this.filters = const SearchFilters(),
    this.isMapView = false,
    this.isLoadingMore = false,
  });

  SearchLoaded copyWith({
    String? query,
    List<ProviderEntity>? results,
    List<CategoryEntity>? categories,
    SearchFilters? filters,
    bool? isMapView,
    bool? isLoadingMore,
  }) =>
      SearchLoaded(
        query: query ?? this.query,
        results: results ?? this.results,
        categories: categories ?? this.categories,
        filters: filters ?? this.filters,
        isMapView: isMapView ?? this.isMapView,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );

  @override
  List<Object?> get props =>
      [query, results, categories, filters, isMapView, isLoadingMore];
}

class SearchError extends SearchState {
  final String message;
  const SearchError(this.message);
  @override
  List<Object?> get props => [message];
}
