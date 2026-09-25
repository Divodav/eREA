class ReviewEntity {
  final String id;
  final String clientId;
  final String providerId;
  final String bookingId;
  final double rating;
  final String? comment;
  final String clientName;
  final String? clientPhotoUrl;
  final DateTime createdAt;

  const ReviewEntity({
    required this.id,
    required this.clientId,
    required this.providerId,
    required this.bookingId,
    required this.rating,
    this.comment,
    required this.clientName,
    this.clientPhotoUrl,
    required this.createdAt,
  });
}
