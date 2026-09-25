import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/services/location_service.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/provider_entity.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final LocationService _locationService;

  HomeCubit(this._locationService) : super(const HomeInitial());

  Future<void> initialize() async {
    emit(const HomeLoading());
    try {
      // Charger catégories + position + prestataires en parallèle
      final position = await _locationService.getCurrentPosition();
      final categories = await _loadCategories();
      final nearbyProviders = await _loadNearbyProviders(
        lat: position?.latitude,
        lng: position?.longitude,
      );
      final topRatedProviders = await _loadTopRatedProviders();

      emit(HomeLoaded(
        userPosition: position,
        categories: categories,
        nearbyProviders: nearbyProviders,
        topRatedProviders: topRatedProviders,
      ));
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  void selectCategory(CategoryEntity? category) {
    final current = state;
    if (current is HomeLoaded) {
      emit(current.copyWith(selectedCategory: category));
    }
  }

  // --- Mock data (à remplacer par des appels Supabase) ---

  Future<List<CategoryEntity>> _loadCategories() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return const [
      CategoryEntity(
        id: '1', name: 'Coiffure homme', iconEmoji: '👨', sortOrder: 1),
      CategoryEntity(
        id: '2', name: 'Coiffure femme', iconEmoji: '👩', sortOrder: 2),
      CategoryEntity(
        id: '3', name: 'Onglerie', iconEmoji: '💅', sortOrder: 3),
    ];
  }

  Future<List<ProviderEntity>> _loadNearbyProviders({
    double? lat, double? lng,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      ProviderEntity(
        id: '1',
        firstName: 'Kevin',
        lastName: 'Barber',
        rating: 4.8,
        reviewCount: 142,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['1'],
        latitude: (lat ?? 0) + 0.01,
        longitude: (lng ?? 0) + 0.01,
      ),
      ProviderEntity(
        id: '2',
        firstName: 'Marie',
        lastName: 'Style',
        rating: 4.6,
        reviewCount: 89,
        isVerified: true,
        offersHomeService: false,
        categoryIds: ['2'],
        latitude: (lat ?? 0) + 0.02,
        longitude: (lng ?? 0) + 0.02,
      ),
      ProviderEntity(
        id: '3',
        firstName: 'Naomi',
        lastName: 'Nails',
        rating: 4.9,
        reviewCount: 203,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['3'],
        latitude: (lat ?? 0) + 0.015,
        longitude: (lng ?? 0) + 0.005,
      ),
    ];
  }

  Future<List<ProviderEntity>> _loadTopRatedProviders() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return [
      ProviderEntity(
        id: '4',
        firstName: 'Sandra',
        lastName: 'Beauty',
        rating: 5.0,
        reviewCount: 314,
        isVerified: true,
        offersHomeService: true,
        categoryIds: ['2'],
      ),
      ProviderEntity(
        id: '5',
        firstName: 'Marco',
        lastName: 'Coiff',
        rating: 4.9,
        reviewCount: 167,
        isVerified: true,
        offersHomeService: false,
        categoryIds: ['1'],
      ),
    ];
  }
}
