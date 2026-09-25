import 'package:equatable/equatable.dart';
import '../../../domain/entities/provider_entity.dart';
import '../../../domain/entities/service_entity.dart';
import '../../../domain/entities/review_entity.dart';

abstract class ProviderProfileState extends Equatable {
  const ProviderProfileState();
  @override
  List<Object?> get props => [];
}

class ProviderProfileInitial extends ProviderProfileState {
  const ProviderProfileInitial();
}

class ProviderProfileLoading extends ProviderProfileState {
  const ProviderProfileLoading();
}

class ProviderProfileLoaded extends ProviderProfileState {
  final ProviderEntity provider;
  final List<ServiceEntity> services;
  final List<ReviewEntity> reviews;
  final List<String> portfolioImages;
  final bool isFavorite;
  final double? distanceKm;

  const ProviderProfileLoaded({
    required this.provider,
    this.services = const [],
    this.reviews = const [],
    this.portfolioImages = const [],
    this.isFavorite = false,
    this.distanceKm,
  });

  ProviderProfileLoaded copyWith({
    ProviderEntity? provider,
    List<ServiceEntity>? services,
    List<ReviewEntity>? reviews,
    List<String>? portfolioImages,
    bool? isFavorite,
    double? distanceKm,
  }) =>
      ProviderProfileLoaded(
        provider: provider ?? this.provider,
        services: services ?? this.services,
        reviews: reviews ?? this.reviews,
        portfolioImages: portfolioImages ?? this.portfolioImages,
        isFavorite: isFavorite ?? this.isFavorite,
        distanceKm: distanceKm ?? this.distanceKm,
      );

  @override
  List<Object?> get props =>
      [provider, services, reviews, portfolioImages, isFavorite, distanceKm];
}

class ProviderProfileError extends ProviderProfileState {
  final String message;
  const ProviderProfileError(this.message);
  @override
  List<Object?> get props => [message];
}
