import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain.dart';

class SocialAuth {
  SocialAuth._();

  static const _googleScopes = ['email', 'profile'];

  static Future<void>? _googleInitialization;
  static String? _googleConfiguration;

  static const _googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '502233065175-vbhknk7lrih4t5dpe3ef750gog7nv898.apps.googleusercontent.com',
  );
  static const _googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '502233065175-k6e02nq350j4rnrg144r8qr3il2q7p3o.apps.googleusercontent.com',
  );
  static const _googleIosProClientId = String.fromEnvironment(
    'GOOGLE_IOS_PRO_CLIENT_ID',
    defaultValue: '502233065175-s4qd8c4rs54gkvejo9fkgijg9m6gule9.apps.googleusercontent.com',
  );
  static final _googleClientIdPattern = RegExp(
    r'^[0-9]+-[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$',
  );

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
    if (Platform.isAndroid) {
      final launched = await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'erea-${product.name}://auth-callback',
      );
      if (!launched) {
        throw const AuthException('Impossible d’ouvrir la connexion Google.');
      }
      return;
    }

    final iosClientId = product == Product.pro
        ? _googleIosProClientId
        : _googleIosClientId;
    if (!_googleClientIdPattern.hasMatch(_googleWebClientId) ||
        (Platform.isIOS && !_googleClientIdPattern.hasMatch(iosClientId))) {
      throw const AuthException(
        'La configuration Google de cette application est invalide. Réinstallez une version configurée par eREA.',
      );
    }

    final nativeClientId = Platform.isIOS ? iosClientId : null;
    final configuration = '${nativeClientId ?? ''}|$_googleWebClientId';
    if (_googleConfiguration != null && _googleConfiguration != configuration) {
      throw StateError(
        'Google Sign-In a déjà été initialisé avec une autre application.',
      );
    }
    _googleConfiguration = configuration;
    final initialization = _googleInitialization ??= GoogleSignIn.instance
        .initialize(
          clientId: nativeClientId,
          serverClientId: _googleWebClientId,
        );
    try {
      await initialization;
    } catch (_) {
      if (identical(_googleInitialization, initialization)) {
        _googleInitialization = null;
        _googleConfiguration = null;
      }
      rethrow;
    }

    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: _googleScopes,
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException('Google n’a pas renvoyé de jeton ID.');
      }

      // google_sign_in 7 separates authentication (ID token) from
      // authorization (access token). Supabase requires both for Google.
      final authorization =
          await account.authorizationClient.authorizationForScopes(
            _googleScopes,
          ) ??
          await account.authorizationClient.authorizeScopes(_googleScopes);

      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: authorization.accessToken,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException(
          'La connexion Google a été annulée. Sélectionnez un compte et réessayez.',
        );
      }
      rethrow;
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
