class AppConstants {
  AppConstants._();

  // ── Supabase ───────────────────────────────────────────────────────────────
  static const String supabaseUrl =
      'https://utwfnobtrmwrdhfglpis.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InV0d2Zub2J0cm13cmRoZmdscGlzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTAyMjkyODAsImV4cCI6MjEwNTgwNTI4MH0.qNocx7B2YgsdS23lt4PjfSS78UpG2BTyBHkgiSPoHrw';

  // ── Google Maps ────────────────────────────────────────────────────────────
  static const String googleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  // ── Flexpaie ───────────────────────────────────────────────────────────────
  static const String flexpaieBaseUrl = 'https://api.flexpaie.com';
  static const String flexpaieMerchantCode = 'YOUR_MERCHANT_CODE';

  // ── App ────────────────────────────────────────────────────────────────────
  static const String appName = 'REA';
  static const String appVersion = '1.0.0';

  // ── Géolocalisation ────────────────────────────────────────────────────────
  static const double defaultSearchRadius = 5.0; // km
  static const double maxSearchRadius = 50.0; // km

  // ── Pagination ─────────────────────────────────────────────────────────────
  static const int pageSize = 20;
}
