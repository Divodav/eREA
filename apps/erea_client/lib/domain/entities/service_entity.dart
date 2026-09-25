class ServiceEntity {
  final String id;
  final String providerId;
  final String categoryId;
  final String name;
  final String? description;
  final double price;
  final int durationMinutes;
  final bool isActive;
  final bool availableAtHome;

  const ServiceEntity({
    required this.id,
    required this.providerId,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    required this.durationMinutes,
    this.isActive = true,
    this.availableAtHome = false,
  });

  String get formattedDuration {
    if (durationMinutes < 60) return '${durationMinutes} min';
    final h = durationMinutes ~/ 60;
    final m = durationMinutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}min';
  }
}
