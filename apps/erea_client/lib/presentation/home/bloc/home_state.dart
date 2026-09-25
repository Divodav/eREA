import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/provider_entity.dart';

abstract class HomeState extends Equatable {
  const HomeState();
  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final Position? userPosition;
  final List<CategoryEntity> categories;
  final List<ProviderEntity> nearbyProviders;
  final List<ProviderEntity> topRatedProviders;
  final CategoryEntity? selectedCategory;

  const HomeLoaded({
    this.userPosition,
    this.categories = const [],
    this.nearbyProviders = const [],
    this.topRatedProviders = const [],
    this.selectedCategory,
  });

  HomeLoaded copyWith({
    Position? userPosition,
    List<CategoryEntity>? categories,
    List<ProviderEntity>? nearbyProviders,
    List<ProviderEntity>? topRatedProviders,
    CategoryEntity? selectedCategory,
  }) =>
      HomeLoaded(
        userPosition: userPosition ?? this.userPosition,
        categories: categories ?? this.categories,
        nearbyProviders: nearbyProviders ?? this.nearbyProviders,
        topRatedProviders: topRatedProviders ?? this.topRatedProviders,
        selectedCategory: selectedCategory ?? this.selectedCategory,
      );

  @override
  List<Object?> get props => [
        userPosition,
        categories,
        nearbyProviders,
        topRatedProviders,
        selectedCategory,
      ];
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);
  @override
  List<Object?> get props => [message];
}
