class ProviderEntity {
  final String id;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final double? latitude;
  final double? longitude;
  final String? address;
  final double rating;
  final int reviewCount;
  final bool isVerified;
  final List<String> categoryIds;
  final bool offersHomeService;
  final double? homeServiceRadius; // km
  final String? bio;
  final String verificationStatus; // pending | verified | suspended | disabled

  const ProviderEntity({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.latitude,
    this.longitude,
    this.address,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isVerified = false,
    this.categoryIds = const [],
    this.offersHomeService = false,
    this.homeServiceRadius,
    this.bio,
    this.verificationStatus = 'pending',
  });

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName[0]}${lastName[0]}'.toUpperCase();
  bool get isActive => verificationStatus == 'verified';
}
