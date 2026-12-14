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
String rechargeStatusName(String? status) => switch (status) {
  'pending' => 'En attente',
  'success' => 'Recharge réussie',
  'failed' => 'Recharge échouée',
  'unknown' => 'À vérifier',
  _ => status ?? '',
};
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
      walletsLoaded,
      offersLoaded,
      notificationsLoaded;
  final Json? profile, professional, settings;
  final List<Json> orders, wallets, offers, notifications;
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
    this.walletsLoaded = false,
    this.offersLoaded = false,
    this.notificationsLoaded = false,
    this.profile,
    this.professional,
    this.settings,
    this.orders = const [],
    this.wallets = const [],
    this.offers = const [],
    this.notifications = const [],
    this.error,
    this.lastSyncedAt,
  });
  Json? get currentOrder => orders.where(activeOrder).firstOrNull;
  bool get clientHomeLoaded => profileLoaded && ordersLoaded;
  bool get proHomeLoaded =>
      profileLoaded &&
      professionalLoaded &&
      settingsLoaded &&
      ordersLoaded &&
      walletsLoaded;
  bool get walletDataLoaded =>
      professionalLoaded && settingsLoaded && walletsLoaded;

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
    bool? walletsLoaded,
    bool? offersLoaded,
    bool? notificationsLoaded,
    Json? profile,
    Json? professional,
    Json? settings,
    List<Json>? orders,
    List<Json>? wallets,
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
    walletsLoaded: walletsLoaded ?? this.walletsLoaded,
    offersLoaded: offersLoaded ?? this.offersLoaded,
    notificationsLoaded: notificationsLoaded ?? this.notificationsLoaded,
    profile: profile ?? this.profile,
    professional: professional ?? this.professional,
    settings: settings ?? this.settings,
    orders: orders ?? this.orders,
    wallets: wallets ?? this.wallets,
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
    walletsLoaded,
    offersLoaded,
    notificationsLoaded,
    profile,
    professional,
    settings,
    orders,
    wallets,
    offers,
    notifications,
    error,
    lastSyncedAt,
  ];
}
