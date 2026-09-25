import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:erea_models/erea_models.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final _client = Supabase.instance.client;

  AuthCubit() : super(const AuthInitial());

  // ── Vérification session au démarrage ──────────────────────────────────────

  Future<void> checkSession() async {
    emit(const AuthLoading());
    try {
      final session = _client.auth.currentSession;
      if (session != null) {
        final user = await _fetchProfile(session.user.id);
        emit(AuthAuthenticated(user));
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (_) {
      emit(const AuthUnauthenticated());
    }
  }

  // ── Connexion ──────────────────────────────────────────────────────────────

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.user == null) {
        emit(const AuthError('Email ou mot de passe incorrect.'));
        return;
      }
      final user = await _fetchProfile(response.user!.id);
      emit(AuthAuthenticated(user));
    } on AuthException catch (e) {
      emit(AuthError(_mapAuthError(e.message)));
    } catch (e) {
      emit(const AuthError('Erreur inattendue. Réessayez.'));
    }
  }

  // ── Inscription ────────────────────────────────────────────────────────────

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    emit(const AuthLoading());
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'phone': phone.trim(),
        },
      );

      if (response.user == null) {
        emit(const AuthError('Inscription échouée. Réessayez.'));
        return;
      }

      // Créer le profil dans la table profiles
      await _client.from('profiles').upsert({
        'id': response.user!.id,
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'phone': phone.trim(),
      });

      // Supabase envoie un OTP par email pour confirmation
      emit(AuthOtpSent(email.trim()));
    } on AuthException catch (e) {
      emit(AuthError(_mapAuthError(e.message)));
    } catch (e) {
      emit(const AuthError('Erreur inattendue. Réessayez.'));
    }
  }

  // ── Vérification OTP ───────────────────────────────────────────────────────

  Future<void> verifyOtp({
    required String email,
    required String token,
  }) async {
    emit(const AuthLoading());
    try {
      final response = await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.email,
      );

      if (response.user == null) {
        emit(const AuthError('Code invalide ou expiré.'));
        return;
      }

      final user = await _fetchProfile(response.user!.id);
      emit(AuthAuthenticated(user));
    } on AuthException catch (e) {
      emit(AuthError(_mapAuthError(e.message)));
    } catch (e) {
      emit(const AuthError('Code invalide. Réessayez.'));
    }
  }

  // ── Mot de passe oublié ────────────────────────────────────────────────────

  Future<void> resetPassword(String email) async {
    emit(const AuthLoading());
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: 'rea://reset-password',
      );
      // On retourne à l'état non authentifié avec message implicite de succès
      emit(const AuthUnauthenticated());
    } on AuthException catch (e) {
      emit(AuthError(_mapAuthError(e.message)));
    }
  }

  // ── Déconnexion ────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {}
    emit(const AuthUnauthenticated());
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<UserEntity> _fetchProfile(String userId) async {
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data != null) {
        return UserEntity(
          id: userId,
          firstName: data['first_name'] as String? ?? '',
          lastName: data['last_name'] as String? ?? '',
          email: _client.auth.currentUser?.email ?? '',
          phone: data['phone'] as String? ?? '',
          photoUrl: data['photo_url'] as String?,
          createdAt: data['created_at'] != null
              ? DateTime.parse(data['created_at'] as String)
              : DateTime.now(),
        );
      }
    } catch (_) {}

    // Fallback depuis les metadata auth
    final authUser = _client.auth.currentUser;
    return UserEntity(
      id: userId,
      firstName: authUser?.userMetadata?['first_name'] as String? ?? '',
      lastName: authUser?.userMetadata?['last_name'] as String? ?? '',
      email: authUser?.email ?? '',
      phone: authUser?.userMetadata?['phone'] as String? ?? '',
      createdAt: DateTime.now(),
    );
  }

  String _mapAuthError(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login')) return 'Email ou mot de passe incorrect.';
    if (m.contains('email not confirmed')) {
      return 'Confirmez votre email d\'abord.';
    }
    if (m.contains('user already registered')) return 'Ce compte existe déjà.';
    if (m.contains('password should be at least')) {
      return 'Le mot de passe doit faire au moins 6 caractères.';
    }
    if (m.contains('rate limit')) {
      return 'Trop de tentatives. Attendez quelques minutes.';
    }
    if (m.contains('token has expired') || m.contains('otp')) {
      return 'Code invalide ou expiré.';
    }
    return message;
  }
}
