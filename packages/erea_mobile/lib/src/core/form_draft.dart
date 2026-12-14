import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Brouillon local d'un formulaire non enregistré (tarifs, salon…).
///
/// Si l'application est fermée pendant une saisie (appel entrant, batterie,
/// système qui libère la mémoire), les valeurs sont proposées à nouveau à la
/// prochaine ouverture. Le brouillon reste sur l'appareil : il ne contient
/// aucune donnée sensible et il est effacé à l'enregistrement ou à l'abandon.
class FormDraft {
  final String key;
  Timer? _debounce;

  FormDraft(String form, String? uid)
    : key = 'erea.draft.$form.${uid ?? 'anon'}';

  /// Enregistre l'instantané après un court délai (saisie au clavier).
  void schedule(Map<String, dynamic> Function() snapshot) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(key, jsonEncode(snapshot()));
      } catch (_) {
        // Un brouillon est un confort : son échec ne bloque jamais la saisie.
      }
    });
  }

  Future<Map<String, dynamic>?> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final value = jsonDecode(raw);
      return value is Map<String, dynamic> ? value : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    _debounce?.cancel();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {
      // Rien à faire : le brouillon sera écrasé à la prochaine saisie.
    }
  }

  void dispose() => _debounce?.cancel();
}
