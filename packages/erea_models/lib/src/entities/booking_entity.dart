class BookingEntity {
  final String id;
  final String clientId;
  final String providerId;
  final String serviceId;
  final String status;
  final DateTime scheduledAt;
  final String mode; // at_provider | at_home
  final String? clientAddress;
  final double servicePrice;
  final double travelFee;
  final double totalAmount;
  final String? notes;
  final DateTime createdAt;

  const BookingEntity({
    required this.id,
    required this.clientId,
    required this.providerId,
    required this.serviceId,
    required this.status,
    required this.scheduledAt,
    required this.mode,
    this.clientAddress,
    required this.servicePrice,
    this.travelFee = 0.0,
    required this.totalAmount,
    this.notes,
    required this.createdAt,
  });
}

class BookingStatus {
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String confirmed = 'confirmed';
  static const String inProgress = 'in_progress';
  static const String done = 'done';
  static const String refused = 'refused';
  static const String cancelledByClient = 'cancelled_by_client';
  static const String cancelledByProvider = 'cancelled_by_provider';
  static const String expired = 'expired';
  static const String disputed = 'disputed';
  static const String refunded = 'refunded';
}
