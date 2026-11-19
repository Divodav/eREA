import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'domain.dart';
import 'repository.dart';

class AppController extends Cubit<AppState> {
  final Product product;
  final EreaRepository repository;
  StreamSubscription<AuthState>? _auth;
  StreamSubscription<Position>? _location;
  RealtimeChannel? _channel;
  Timer? _poll;
  Timer? _heartbeat;
  Future<void>? _refreshFuture;
  bool _sendingPosition = false;
  String? _initializedUser, _alertedOffer;
  String? _cacheUserId;
  AppController(this.product, this.repository) : super(const AppState());
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    emit(state.copy(onboardingSeen: prefs.getBool('onboarding_seen') ?? false));
    _cacheUserId = repository.db.auth.currentUser?.id;
    final cached = prefs.getString('erea_read_cache_$_cacheUserId');
    if (cached != null) {
      try {
        final saved = Json.from(jsonDecode(cached) as Map);
        if (DateTime.parse(saved['saved_at'])
            .isAfter(DateTime.now().subtract(const Duration(days: 1)))) {
          emit(
            state.copy(
              ready: true,
              profile: Json.from(saved['profile']),
              professional: saved['professional'] == null
                  ? null
                  : Json.from(saved['professional']),
              settings: Json.from(saved['settings']),
              orders: (saved['orders'] as List)
                  .map((v) => Json.from(v as Map))
                  .toList(),
              lastSyncedAt: DateTime.tryParse('${saved['saved_at']}'),
            ),
          );
        }
      } catch (_) {
        await prefs.remove('erea_read_cache_$_cacheUserId');
      }
    }
    _auth = repository.db.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.passwordRecovery)
        emit(state.copy(recovering: true));
      if (event.event == AuthChangeEvent.signedOut) {
        unawaited(prefs.remove('erea_read_cache_$_cacheUserId'));
        _cacheUserId = null;
        _initializedUser = null;
        _stopWatch();
        emit(AppState(ready: true, onboardingSeen: state.onboardingSeen));
      } else {
        if (repository.db.auth.currentUser != null) {
          // Publish the authenticated session before loading the profile so
          // AppGate can leave AuthPage immediately, even on a slow connection.
          emit(state.copy(ready: true, error: null));
        }
        unawaited(refresh());
      }
    });
    _poll = Timer.periodic(
      const Duration(seconds: 8),
      (_) => unawaited(refresh()),
    );
    await refresh();
  }

  Future<void> seenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    emit(state.copy(onboardingSeen: true));
  }

  Future<T?> perform<T>(Future<T> Function() work) async {
    if (state.busy) return null;
    emit(state.copy(busy: true, error: null));
    try {
      final result = await work();
      await refresh(forceWait: true);
      // `refresh` already clears the error on success and records it on
      // failure. Keep that result visible instead of hiding a failed account
      // load behind a successful credential exchange.
      emit(state.copy(busy: false, error: state.error));
      return result;
    } catch (e) {
      emit(
        state.copy(
          busy: false,
          error: friendlyError(e),
          offline: isConnectivityError(e) ? true : state.offline,
        ),
      );
      return null;
    }
  }

  Future<void> refresh({bool forceWait = false}) async {
    if (isClosed) return;
    if (_refreshFuture != null) {
      if (forceWait) {
        await _refreshFuture;
        return _runRefresh();
      }
      return _refreshFuture;
    }
    _refreshFuture = _runRefresh();
    try {
      await _refreshFuture;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<void> _runRefresh() async {
    if (isClosed) return;
    final userId = repository.db.auth.currentUser?.id;
    try {
      if (repository.db.auth.currentUser == null) {
        emit(AppState(ready: true, onboardingSeen: state.onboardingSeen));
        return;
      }
      Json? profile = await repository.own('profiles');
      for (var attempt = 0; profile == null && attempt < 3; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        profile = await repository.own('profiles');
      }
      if (profile == null) {
        throw StateError('Votre profil est en cours de création. Réessayez.');
      }
      if (!state.onboardingSeen) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('onboarding_seen', true);
      }
      Json? professional;
      if (product == Product.pro) {
        professional = await repository.own('pro_profiles');
        // Si la row pro_profiles n'existe pas encore (utilisateurs créés avant
        // la migration du trigger), on la crée automatiquement.
        if (professional == null && profile['role'] == 'pro') {
          try {
            await repository.rpc('save_profile', {
              'p_name': profile['full_name'] ?? 'Utilisateur eREA',
              'p_phone': profile['phone_number'] ?? '',
              'p_role': 'pro',
            });
          } catch (_) {
            // Ignore : la row sera créée via save_profile dans EditProfilePage
          }
          professional = await repository.own('pro_profiles');
        }
      }
      if (profile['is_suspended'] == true || profile['deleted_at'] != null) {
        await stopPosition();
        if (!isClosed && repository.db.auth.currentUser?.id == userId) {
          emit(
            state.copy(
              ready: true,
              profile: profile,
              professional: professional,
              offers: const [],
            ),
          );
        }
        return;
      }

      // Le compte est disponible : l'application peut quitter l'écran
      // d'authentification sans attendre les données secondaires.
      if (!isClosed && repository.db.auth.currentUser?.id == userId) {
        emit(
          state.copy(
            ready: true,
            onboardingSeen: true,
            profile: profile,
            professional: professional,
            error: null,
          ),
        );
      }

      // A new application session starts offline, preserving an accepted prestation.
      if (product == Product.pro &&
          professional != null &&
          _initializedUser != repository.uid) {
        await repository.rpc('set_live', {
          'p_live': false,
          'p_currency': 'CDF',
        });
        professional['is_live'] = false;
        professional['active_currency'] = 'CDF';
      }
      if (_initializedUser != repository.uid) {
        _initializedUser = repository.uid;
        _channel = repository.db
            .channel('erea:${repository.uid}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              callback: (_) => unawaited(refresh()),
            )
            .subscribe();
      }
      final _settingsList = await repository.rows('app_settings', limit: 1);
      final settings = _settingsList.isNotEmpty
          ? _settingsList.first
          : <String, dynamic>{};
      final orders = await repository.history();
      final current = orders.where(activeOrder).firstOrNull;
      if (current?['status'] == 'pending') {
        final fresh = await repository.rpc('refresh_order', {
          'p_order': current!['id'],
        });
        orders[orders.indexOf(current)] = Json.from(fresh as Map);
      }
      final wallets = product == Product.pro
          ? await repository.rows(
              'wallet_accounts',
              field: 'pro_id',
              value: repository.uid,
            )
          : <Json>[];
      final offers = product == Product.pro
          ? (await repository.rows(
                  'dispatch_offers',
                  field: 'pro_id',
                  value: repository.uid,
                ))
                .where(
                  (x) =>
                      x['status'] == 'offered' &&
                      (DateTime.tryParse('${x['expires_at']}')
                              ?.isAfter(DateTime.now()) ??
                          false),
                )
                .toList()
          : <Json>[];
      final notifications = await repository.db
          .from('notifications')
          .select()
          .order('created_at', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 15));
      if (isClosed || repository.db.auth.currentUser?.id != userId) return;
      _cacheUserId = userId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'erea_read_cache_$userId',
        jsonEncode({
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'profile': profile,
          'professional': professional == null
              ? null
              : {...professional, 'is_live': false},
          'settings': settings,
          'orders': orders,
        }),
      );
      if (isClosed || repository.db.auth.currentUser?.id != userId) return;
      if (product == Product.pro &&
          professional?['is_live'] != true &&
          professional?['is_in_service'] != true) {
        await stopPosition();
      }
      emit(
        state.copy(
          ready: true,
          onboardingSeen: true,
          offline: false,
          lastSyncedAt: DateTime.now().toUtc(),
          profile: profile,
          professional: professional,
          settings: settings,
          orders: orders,
          wallets: wallets,
          offers: offers,
          notifications: notifications.map(Json.from).toList(),
          error: null,
        ),
      );
      if (offers.isNotEmpty && _alertedOffer != offers.first['id']) {
        _alertedOffer = offers.first['id'];
        unawaited(HapticFeedback.heavyImpact());
        unawaited(SystemSound.play(SystemSoundType.alert));
      }
    } catch (e) {
      final hadProfile = state.profile != null;
      emit(
        state.copy(
          ready: true,
          offline: isConnectivityError(e) || state.offline,
          error: hadProfile ? null : friendlyError(e),
        ),
      );
    }
  }

  Future<Position> position() async {
    if (!await Geolocator.isLocationServiceEnabled())
      throw StateError('Activez la localisation de votre téléphone.');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if ([
      LocationPermission.denied,
      LocationPermission.deniedForever,
    ].contains(permission)) {
      throw StateError(
        'Autorisez la localisation dans les réglages. Vous pouvez aussi indiquer votre position manuellement.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    ).timeout(const Duration(seconds: 15));
  }

  Future<void> watchPosition({bool shareClient = false}) async {
    final initial = await position();
    await stopPosition();
    Future<void> send(Position p) async {
      if (_sendingPosition ||
          isClosed ||
          repository.db.auth.currentUser == null)
        return;
      _sendingPosition = true;
      try {
        await repository.rpc('heartbeat', {
          'p_lat': p.latitude,
          'p_lng': p.longitude,
          'p_share_client': shareClient,
        });
      } catch (e) {
        if (!isClosed) {
          emit(
            state.copy(offline: isConnectivityError(e) ? true : state.offline),
          );
        }
      } finally {
        _sendingPosition = false;
      }
    }

    await send(initial);
    // Request a fresh fix even when the professional remains stationary.
    _heartbeat = Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        await send(await position());
      } catch (e) {
        if (!isClosed) {
          emit(
            state.copy(offline: isConnectivityError(e) ? true : state.offline),
          );
        }
        if (product == Product.pro) {
          await repository
              .rpc('set_live', {'p_live': false})
              .catchError((_) => null);
        }
        await stopPosition();
      }
    });
    _location =
        Geolocator.getPositionStream(
          locationSettings: AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 20,
            intervalDuration: const Duration(seconds: 20),
            foregroundNotificationConfig: product == Product.pro
                ? const ForegroundNotificationConfig(
                    notificationTitle: 'eREA Pro · Localisation active',
                    notificationText: 'Votre position est partagée pendant votre disponibilité.',
                    enableWakeLock: true,
                  )
                : null,
          ),
        ).listen(
          send,
          onError: (Object e) {
            if (!isClosed) {
              emit(
                state.copy(
                  offline: isConnectivityError(e) ? true : state.offline,
                ),
              );
            }
            if (product == Product.pro)
              unawaited(
                repository
                    .rpc('set_live', {'p_live': false})
                    .catchError((_) => null),
              );
          },
        );
  }

  Future<void> stopPosition() async {
    _heartbeat?.cancel();
    _heartbeat = null;
    await _location?.cancel();
    _location = null;
  }

  void recovered() => emit(state.copy(recovering: false));
  void dismissError() => emit(state.copy());
  void _stopWatch() {
    unawaited(stopPosition());
    if (_channel != null) unawaited(repository.db.removeChannel(_channel!));
    _channel = null;
  }

  @override
  Future<void> close() async {
    _poll?.cancel();
    await _auth?.cancel();
    _stopWatch();
    return super.close();
  }

  @override
  void emit(AppState state) {
    if (!isClosed) super.emit(state);
  }
}

String friendlyError(Object error) {
  if (error is PostgrestException) {
    final msg = error.message.toLowerCase();
    if (error.code == '23505') {
      if (msg.contains('phone') || msg.contains('téléphone')) {
        return 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA. Connectez-vous ou utilisez un autre numéro.';
      }
      return 'Cette information existe déjà ou une demande est déjà en cours.';
    }
    if (_technicalMessage(error.message)) {
      return 'Cette action n’a pas pu être effectuée. Réessayez.';
    }
    return error.message;
  }
  if (error is AuthException) {
    final code = (error.code ?? '').toLowerCase();
    final msg = error.message.toLowerCase();
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        msg.contains('already registered') ||
        msg.contains('already been registered') ||
        msg.contains('user already exists')) {
      return 'Un compte existe déjà avec cette adresse email. Connectez-vous ou utilisez « Mot de passe oublié ? ».';
    }
    if (code == 'phone_exists' ||
        msg.contains('database error saving new user') ||
        msg.contains('phone_number') ||
        msg.contains('numéro de téléphone')) {
      return 'Ce numéro de téléphone (+243) est déjà associé à un autre compte eREA. Connectez-vous ou utilisez un autre numéro.';
    }
    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials') ||
        msg.contains('invalid email or password')) {
      return 'Adresse email ou mot de passe incorrect. Vérifiez vos identifiants ou cliquez sur « Mot de passe oublié ? ».';
    }
    if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
      return 'Votre adresse email n’est pas encore confirmée. Vérifiez votre boîte mail (et vos courriers indésirables).';
    }
    if (code == 'weak_password' || msg.contains('password should be')) {
      return 'Votre mot de passe est trop court ou trop simple (8 caractères minimum requis).';
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        msg.contains('rate limit') ||
        msg.contains('only request this after')) {
      return 'Trop de tentatives rapprochées. Veuillez patienter une minute avant de réessayer.';
    }
    if (code == 'email_address_invalid' ||
        code == 'validation_failed' ||
        msg.contains('unable to validate email') ||
        msg.contains('invalid email')) {
      return 'L’adresse email saisie n’est pas valide. Vérifiez son orthographe (ex. nom@domaine.com).';
    }
    if (code == 'same_password' ||
        msg.contains('different from the old password')) {
      return 'Le nouveau mot de passe doit être différent de votre ancien mot de passe.';
    }
    if (code == 'otp_expired' || msg.contains('expired')) {
      return 'Ce lien ou code de sécurité a expiré. Veuillez demander un nouveau lien.';
    }
    if (code == 'user_banned' || msg.contains('banned')) {
      return 'Ce compte est suspendu. Contactez le support eREA.';
    }
    return 'La connexion a échoué. Vérifiez vos informations et réessayez.';
  }
  if (error is FunctionException) {
    return error.details is Map
        ? '${error.details['error'] ?? 'Le service est momentanément indisponible.'}'
        : 'Le service est momentanément indisponible.';
  }
  if (error is TimeoutException) {
    return 'Le service met trop de temps à répondre. Réessayez.';
  }
  final value = '$error';
  if (isConnectivityError(error)) {
    return 'Pas de connexion. Vérifiez votre réseau.';
  }
  final cleaned = value.replaceFirst(
    RegExp(r'^(Bad state|FormatException|Exception): '),
    '',
  );
  if (_technicalMessage(cleaned)) {
    return 'Une erreur est survenue. Réessayez.';
  }
  return cleaned;
}

bool isConnectivityError(Object error) {
  if (error is TimeoutException) return true;
  final value = '$error'.toLowerCase();
  return value.contains('socketexception') ||
      value.contains('clientexception') ||
      value.contains('failed host lookup') ||
      value.contains('network is unreachable') ||
      value.contains('connection refused') ||
      value.contains('connexion internet') ||
      value.contains('connexion perdue');
}

bool _technicalMessage(String value) {
  final lower = value.toLowerCase();
  return RegExp(
    r'duplicate key|row-level security|permission denied|violates|null value|syntax error|jwt|pgrst|relation .* does not exist|column .* does not exist',
    caseSensitive: false,
  ).hasMatch(lower);
}
