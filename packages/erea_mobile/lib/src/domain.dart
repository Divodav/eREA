import 'package:equatable/equatable.dart';

typedef Json = Map<String, dynamic>;

enum Product { client, pro }

String money(dynamic amount, [String currency = 'CDF']) {
  if (currency != 'CDF') return 'À rapprocher';
  final value = amount is num
      ? amount.toDouble()
      : double.tryParse('$amount') ?? 0;
  final grouped = value
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
  return '$grouped CDF';
}

String safeCurrencyMessage(dynamic value) {
  final message = '$value'.trim();
  final codePatterns = [
    RegExp(r'\b([A-Z]{3})\b\s*[-+]?\d'),
    RegExp(r'\d[\d\s.,]*\s*\b([A-Z]{3})\b'),
  ];
  final hasForeignCurrency = codePatterns.any(
    (pattern) =>
        pattern.allMatches(message).any((match) => match.group(1) != 'CDF'),
  );
  final hasForeignSymbol = RegExp(r'(?:[$€£]|\b[A-Z]{2}\$)\s*\d')
      .hasMatch(message);
  if (hasForeignCurrency || hasForeignSymbol) {
    return 'Une opération antérieure est à rapprocher. Contactez le support.';
  }
  return message;
}

String phone(String input) {
  var value = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (value.startsWith('00243')) value = value.substring(2);
  if (value.startsWith('0')) value = value.substring(1);
  if (value.length == 9) value = '243$value';
  if (!RegExp(r'^243[0-9]{9}$').hasMatch(value)) {
    throw const FormatException(
      'Numéro invalide. Saisissez 9 chiffres après +243, par exemple 0812345678 ou +243 812 345 678.',
    );
  }
  return '+$value';
}

bool activeOrder(Json order) =>
    ['pending', 'accepted', 'in_progress'].contains(order['status']);
String serviceName(String? service) => switch (service) {
  'coiffure_homme' => 'Coiffure homme',
  'nails' => 'Manucure',
  'makeup' => 'Maquillage',
  _ => 'Service',
};
String statusName(String? status) => switch (status) {
  'pending' => 'Recherche en cours',
  'accepted' => 'Prestataire trouvé',
  'in_progress' => 'En prestation',
  'completed' => 'Terminée',
  'cancelled' => 'Annulée',
  'approved' => 'Validé',
  'rejected' => 'À corriger',
  'draft' => 'Dossier à compléter',
  'success' => 'Réussie',
  'failed' => 'Échouée',
  'unknown' => 'Vérification en cours',
  _ => status ?? '',
};
bool notificationUnread(Json notification) => notification['read_at'] == null;
String operatorName(String? operator) => switch (operator) {
  'mpesa' => 'M-Pesa',
  'orange' => 'Orange Money',
  'airtel' => 'Airtel Money',
  'afrimoney' => 'Afrimoney',
  _ => operator ?? '',
};
String displayPhone(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return '—';
  if (value.startsWith('+')) return value;
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('243') && digits.length == 12) return '+$digits';
  return value;
}

String displayDate(dynamic input) {
  final d = DateTime.tryParse('$input')?.toUtc().add(const Duration(hours: 1));
  if (d == null) return '';
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class AppState extends Equatable {
  final bool ready, busy, onboardingSeen, recovering, offline;
  final bool profileLoaded,
      professionalLoaded,
      settingsLoaded,
      ordersLoaded,
      offersLoaded,
      notificationsLoaded;
  final Json? profile, professional, settings;
  final List<Json> orders, offers, notifications;
  final String? error;
  final DateTime? lastSyncedAt;
  const AppState({
    this.ready = false,
    this.busy = false,
    this.onboardingSeen = false,
    this.recovering = false,
    this.offline = false,
    this.profileLoaded = false,
    this.professionalLoaded = false,
    this.settingsLoaded = false,
    this.ordersLoaded = false,
    this.offersLoaded = false,
    this.notificationsLoaded = false,
    this.profile,
    this.professional,
    this.settings,
    this.orders = const [],
    this.offers = const [],
    this.notifications = const [],
    this.error,
    this.lastSyncedAt,
  });
  Json? get currentOrder => orders.where(activeOrder).firstOrNull;
  bool get clientHomeLoaded => profileLoaded && ordersLoaded;
  bool get proHomeLoaded =>
      profileLoaded && professionalLoaded && settingsLoaded && ordersLoaded;

  AppState copy({
    bool? ready,
    bool? busy,
    bool? onboardingSeen,
    bool? recovering,
    bool? offline,
    bool? profileLoaded,
    bool? professionalLoaded,
    bool? settingsLoaded,
    bool? ordersLoaded,
    bool? offersLoaded,
    bool? notificationsLoaded,
    Json? profile,
    Json? professional,
    Json? settings,
    List<Json>? orders,
    List<Json>? offers,
    List<Json>? notifications,
    String? error,
    DateTime? lastSyncedAt,
  }) => AppState(
    ready: ready ?? this.ready,
    busy: busy ?? this.busy,
    onboardingSeen: onboardingSeen ?? this.onboardingSeen,
    recovering: recovering ?? this.recovering,
    offline: offline ?? this.offline,
    profileLoaded: profileLoaded ?? this.profileLoaded,
    professionalLoaded: professionalLoaded ?? this.professionalLoaded,
    settingsLoaded: settingsLoaded ?? this.settingsLoaded,
    ordersLoaded: ordersLoaded ?? this.ordersLoaded,
    offersLoaded: offersLoaded ?? this.offersLoaded,
    notificationsLoaded: notificationsLoaded ?? this.notificationsLoaded,
    profile: profile ?? this.profile,
    professional: professional ?? this.professional,
    settings: settings ?? this.settings,
    orders: orders ?? this.orders,
    offers: offers ?? this.offers,
    notifications: notifications ?? this.notifications,
    error: error,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
  );
  @override
  List<Object?> get props => [
    ready,
    busy,
    onboardingSeen,
    recovering,
    offline,
    profileLoaded,
    professionalLoaded,
    settingsLoaded,
    ordersLoaded,
    offersLoaded,
    notificationsLoaded,
    profile,
    professional,
    settings,
    orders,
    offers,
    notifications,
    error,
    lastSyncedAt,
  ];
}

/// Gains nets (prix estimé moins commission) des prestations terminées par le
/// prestataire, aujourd'hui et sur les 7 derniers jours, en heure de Kinshasa.
({double today, double week, int todayCount, int weekCount}) proEarnings(
  List<Json> orders,
  String? proId,
  DateTime now,
) {
  final kin = now.toUtc().add(const Duration(hours: 1));
  final today = DateTime.utc(kin.year, kin.month, kin.day);
  final weekStart = today.subtract(const Duration(days: 6));
  var dayTotal = 0.0, weekTotal = 0.0;
  var dayCount = 0, weekCount = 0;
  for (final order in orders) {
    if (order['status'] != 'completed' || order['currency'] != 'CDF') continue;
    if (proId != null && order['pro_id'] != proId) continue;
    final done = DateTime.tryParse('${order['completed_at'] ?? ''}')
        ?.toUtc()
        .add(const Duration(hours: 1));
    if (done == null) continue;
    final day = DateTime.utc(done.year, done.month, done.day);
    if (day.isBefore(weekStart) || day.isAfter(today)) continue;
    double number(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    final net =
        number(order['estimated_price']) - number(order['commission_amount']);
    weekTotal += net;
    weekCount++;
    if (day == today) {
      dayTotal += net;
      dayCount++;
    }
  }
  return (
    today: dayTotal,
    week: weekTotal,
    todayCount: dayCount,
    weekCount: weekCount,
  );
}
