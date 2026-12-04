import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain.dart';

class SocialAuth {
  SocialAuth._();

  static const _appleOAuthOnAndroid = bool.fromEnvironment(
    'APPLE_OAUTH_ANDROID_ENABLED',
    defaultValue: true,
  );

  static bool get appleAvailable =>
      Platform.isIOS || (Platform.isAndroid && _appleOAuthOnAndroid);

  static Future<void> signInWithGoogle(
    SupabaseClient supabase,
    Product product,
  ) async {
    // Keep Google nonce validation enabled in Supabase by using its OAuth/PKCE
    // flow on iOS as well as Android instead of exchanging a native ID token.
    final launched = await supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'erea-${product.name}://auth-callback',
    );
    if (!launched) {
      throw const AuthException('Impossible d’ouvrir la connexion Google.');
    }
  }

  static Future<void> signInWithApple(
    SupabaseClient supabase,
    Product product,
  ) async {
    if (Platform.isAndroid) {
      if (!_appleOAuthOnAndroid) {
        throw const AuthException(
          'La connexion Apple sur Android sera activée après configuration de la clé Apple côté serveur.',
        );
      }
      final launched = await supabase.auth.signInWithOAuth(
        OAuthProvider.apple,
        redirectTo: 'erea-${product.name}://auth-callback',
      );
      if (!launched) {
        throw const AuthException('Impossible d’ouvrir la connexion Apple.');
      }
      return;
    }

    if (!Platform.isIOS) {
      throw const AuthException(
        'La connexion Apple est disponible sur iPhone et iPad.',
      );
    }
    if (!await SignInWithApple.isAvailable()) {
      throw const AuthException(
        'Sign in with Apple n’est pas disponible sur cet appareil.',
      );
    }

    final rawNonce = supabase.auth.generateRawNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw StateError(
          'Apple a interrompu la connexion. Si vous venez de choisir un compte, vérifiez la configuration Sign in with Apple de cette application.',
        );
      }
      rethrow;
    }
    final idToken = credential.identityToken;
    if (idToken == null) {
      throw const AuthException('Apple n’a pas renvoyé de jeton ID.');
    }

    await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );

    final fullName = [credential.givenName, credential.familyName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (fullName.isNotEmpty) {
      await supabase.auth.updateUser(
        UserAttributes(data: {'full_name': fullName}),
      );
    }
  }
}
