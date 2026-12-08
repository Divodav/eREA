import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain.dart';

class SocialAuth {
  SocialAuth._();

  static const _appleOAuthOnAndroid = bool.fromEnvironment(
    'APPLE_OAUTH_ANDROID_ENABLED',
    defaultValue: true,
  );

  static const _googleWebClientId =
      '502233065175-vbhknk7lrih4t5dpe3ef750gog7nv898.apps.googleusercontent.com';
  static const Map<Product, String> _googleIosClientIds = {
    Product.client: '502233065175-k6e02nq350j4rnrg144r8qr3il2q7p3o.apps.googleusercontent.com',
    Product.pro: '502233065175-s4qd8c4rs54gkvejo9fkgijg9m6gule9.apps.googleusercontent.com',
  };

  static Future<void>? _googleSignInInitialization;

  static bool get appleAvailable =>
      Platform.isIOS || (Platform.isAndroid && _appleOAuthOnAndroid);

  static Future<void> signInWithGoogle(
    SupabaseClient supabase,
    Product product,
  ) async {
    final googleSignIn = GoogleSignIn.instance;
    _googleSignInInitialization ??= googleSignIn.initialize(
      clientId: Platform.isIOS ? _googleIosClientIds[product] : null,
      serverClientId: _googleWebClientId,
    );
    try {
      await _googleSignInInitialization;
    } catch (_) {
      _googleSignInInitialization = null;
      rethrow;
    }

    if (!googleSignIn.supportsAuthenticate()) {
      throw const AuthException(
        'La connexion Google native n’est pas disponible sur cet appareil.',
      );
    }

    final GoogleSignInAccount googleUser;
    try {
      googleUser = await googleSignIn.authenticate(
        scopeHint: const ['email', 'profile'],
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException('Connexion Google annulée.');
      }
      rethrow;
    }

    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw const AuthException('Google n’a pas renvoyé de jeton ID.');
    }

    const scopes = ['email', 'profile'];
    final authorization =
        await googleUser.authorizationClient.authorizationForScopes(scopes) ??
        await googleUser.authorizationClient.authorizeScopes(scopes);

    await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: authorization.accessToken,
    );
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
        authScreenLaunchMode: LaunchMode.externalApplication,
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
