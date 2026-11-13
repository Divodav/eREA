import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain.dart';

class SocialAuth {
  SocialAuth._();

  static const _googleOAuthEnabled = bool.fromEnvironment(
    'GOOGLE_OAUTH_ENABLED',
    defaultValue: false,
  );
  static const _appleOAuthEnabled = bool.fromEnvironment(
    'APPLE_OAUTH_ENABLED',
    defaultValue: false,
  );
  static const _appleOAuthOnAndroid = bool.fromEnvironment(
    'APPLE_OAUTH_ANDROID_ENABLED',
    defaultValue: false,
  );

  static bool get googleAvailable => _googleOAuthEnabled;

  static bool get appleAvailable =>
      _appleOAuthEnabled &&
      (Platform.isIOS || (Platform.isAndroid && _appleOAuthOnAndroid));

  static Future<void> signInWithGoogle(
    SupabaseClient supabase,
    Product product,
  ) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw const AuthException(
        'La connexion Google est disponible sur mobile.',
      );
    }

    final launched = await supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'erea-${product.name}://auth-callback',
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!launched) {
      throw const AuthException('Impossible d’ouvrir la connexion Google.');
    }
  }

  static Future<void> signInWithApple(
    SupabaseClient supabase,
    Product product,
  ) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw const AuthException(
        'La connexion Apple est disponible sur mobile.',
      );
    }
    final launched = await supabase.auth.signInWithOAuth(
      OAuthProvider.apple,
      redirectTo: 'erea-${product.name}://auth-callback',
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
    if (!launched) {
      throw const AuthException('Impossible d’ouvrir la connexion Apple.');
    }
  }
}
