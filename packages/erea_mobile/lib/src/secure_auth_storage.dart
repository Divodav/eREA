import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists Supabase sessions and PKCE verifiers in Keychain / Android Keystore.
/// Existing SharedPreferences entries are migrated once, then removed.
class SecureSupabaseAuthStorage extends LocalStorage
    implements GotrueAsyncStorage {
  SecureSupabaseAuthStorage({required this.persistSessionKey});

  final String persistSessionKey;

  static const FlutterSecureStorage _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  String get _secureSessionKey => 'erea-secure-session:$persistSessionKey';
  String _securePkceKey(String key) => 'erea-secure-pkce:$key';

  Future<String?> _readOrMigrate(String secureKey, String legacyKey) async {
    final stored = await _secure.read(key: secureKey);
    final preferences = await SharedPreferences.getInstance();
    if (stored != null) {
      await preferences.remove(legacyKey);
      return stored;
    }
    final legacy = preferences.getString(legacyKey);
    if (legacy == null) return null;
    await _secure.write(key: secureKey, value: legacy);
    await preferences.remove(legacyKey);
    return legacy;
  }

  @override
  Future<void> initialize() async {
    await _readOrMigrate(_secureSessionKey, persistSessionKey);
  }

  @override
  Future<bool> hasAccessToken() async =>
      await _secure.read(key: _secureSessionKey) != null;

  @override
  Future<String?> accessToken() => _secure.read(key: _secureSessionKey);

  @override
  Future<void> removePersistedSession() async {
    await _secure.delete(key: _secureSessionKey);
    await (await SharedPreferences.getInstance()).remove(persistSessionKey);
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _secure.write(key: _secureSessionKey, value: persistSessionString);
    await (await SharedPreferences.getInstance()).remove(persistSessionKey);
  }

  @override
  Future<String?> getItem({required String key}) =>
      _readOrMigrate(_securePkceKey(key), key);

  @override
  Future<void> setItem({required String key, required String value}) async {
    await _secure.write(key: _securePkceKey(key), value: value);
    await (await SharedPreferences.getInstance()).remove(key);
  }

  @override
  Future<void> removeItem({required String key}) async {
    await _secure.delete(key: _securePkceKey(key));
    await (await SharedPreferences.getInstance()).remove(key);
  }
}
