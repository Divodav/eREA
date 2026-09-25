import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_models/erea_models.dart';
import 'provider_profile_state.dart';

class ProviderProfileCubit extends Cubit<ProviderProfileState> {
  ProviderProfileCubit() : super(const ProviderProfileInitial());

  Future<void> loadProvider(String providerId) async {
    emit(const ProviderProfileLoading());
    try {
      final results = await Future.wait([
        _fetchProvider(providerId),
        _fetchServices(providerId),
        _fetchReviews(providerId),
      ]);

      emit(ProviderProfileLoaded(
        provider: results[0] as ProviderEntity,
        services: results[1] as List<ServiceEntity>,
        reviews: results[2] as List<ReviewEntity>,
        portfolioImages: List.generate(
          4,
          (i) => 'https://picsum.photos/seed/$providerId$i/300/300',
        ),
        distanceKm: 1.2,
      ));
    } catch (e) {
      emit(ProviderProfileError(e.toString()));
    }
  }

  void toggleFavorite() {
    final current = state;
    if (current is ProviderProfileLoaded) {
      // TODO: sync Supabase favorites table
      emit(current.copyWith(isFavorite: !current.isFavorite));
    }
  }

  // --- Mock data (à remplacer par appels Supabase) ---

  Future<ProviderEntity> _fetchProvider(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return ProviderEntity(
      id: id,
      firstName: 'Kevin',
      lastName: 'Barber',
      rating: 4.8,
      reviewCount: 142,
      isVerified: true,
      offersHomeService: true,
      homeServiceRadius: 10.0,
      categoryIds: ['1'],
      latitude: 0.01,
      longitude: 0.01,
      address: '12 Rue de la Beauté, Kinshasa',
      bio:
          'Barbier professionnel depuis 10 ans. Spécialisé dans les coupes modernes et les dégradés. Certifié et passionné par mon métier.',
    );
  }

  Future<List<ServiceEntity>> _fetchServices(String providerId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return [
      ServiceEntity(
        id: 's1',
        providerId: providerId,
        categoryId: '1',
        name: 'Coupe homme',
        price: 10,
        durationMinutes: 30,
        description: 'Coupe classique ou moderne selon vos préférences.',
        availableAtHome: true,
      ),
      ServiceEntity(
        id: 's2',
        providerId: providerId,
        categoryId: '1',
        name: 'Dégradé',
        price: 12,
        durationMinutes: 30,
        description: 'Dégradé américain, bas ou haut selon votre style.',
        availableAtHome: true,
      ),
      ServiceEntity(
        id: 's3',
        providerId: providerId,
        categoryId: '1',
        name: 'Taille de barbe',
        price: 5,
        durationMinutes: 15,
        description: 'Taille et mise en forme de la barbe.',
        availableAtHome: false,
      ),
      ServiceEntity(
        id: 's4',
        providerId: providerId,
        categoryId: '1',
        name: 'Coupe + Barbe',
        price: 15,
        durationMinutes: 45,
        description: 'Coupe complète avec taille de barbe incluse.',
        availableAtHome: true,
      ),
    ];
  }

  Future<List<ReviewEntity>> _fetchReviews(String providerId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return [
      ReviewEntity(
        id: 'r1',
        clientId: 'c1',
        providerId: providerId,
        bookingId: 'b1',
        rating: 5.0,
        comment:
            'Excellent service ! Kevin est très professionnel et à l\'écoute.',
        clientName: 'Jean-Pierre M.',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      ReviewEntity(
        id: 'r2',
        clientId: 'c2',
        providerId: providerId,
        bookingId: 'b2',
        rating: 4.5,
        comment: 'Très bonne coupe, je recommande.',
        clientName: 'Marc D.',
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
      ReviewEntity(
        id: 'r3',
        clientId: 'c3',
        providerId: providerId,
        bookingId: 'b3',
        rating: 5.0,
        comment: 'Parfait ! Ponctuel et soigné.',
        clientName: 'Samuel K.',
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
      ),
    ];
  }
}
