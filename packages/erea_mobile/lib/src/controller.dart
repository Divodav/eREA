import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'domain.dart';
import 'repository.dart';
import 'core/audio_service.dart';
import 'core/external_navigation.dart';

class AppController extends Cubit<AppState> {
  final Product product;
  final EreaRepository repository;
  StreamSubscription<AuthState>? _auth;
  StreamSubscription<Position>? _location;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  RealtimeChannel? _channel;
  Timer? _poll;
  Timer? _reconnectDebounce;
  Timer? _heartbeat;
  Future<void>? _refreshFuture;
  bool _sendingPosition = false;
  Position? _pendingPosition;
  DateTime? _lastPositionSentAt;
  Timer? _positionFlush;
  bool _shareClient = false;
  bool _livePosition = false;

  /// Commande (au salon) pour laquelle le client partage sa position.
  String? _travelSharingOrder;

  /// Dernière position GPS de cet appareil (affichage instantané de « moi »
  /// sur les cartes de suivi, sans attendre l'aller-retour serveur).
  final ValueNotifier<Position?> ownPosition = ValueNotifier<Position?>(null);
  bool? _networkAvailable;
  final Set<String> _notificationLoads = {};
  int _retryAttempt = 0;
  String? _initializedUser, _alertedOffer;
  String? _cacheUserId;

  static const _readCacheStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static const _maxReadCacheBytes = 128 * 1024;

  AppController(this.product, this.repository) : super(const AppState());
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    emit(state.copy(onboardingSeen: prefs.getBool('onboarding_seen') ?? false));
    _cacheUserId = repository.db.auth.currentUser?.id;
    final cached = await _readCachedSnapshot(_cacheUserId, prefs);
    if (cached != null) {
      try {
        final saved = Json.from(jsonDecode(cached) as Map);
        if (DateTime.parse(saved['saved_at'])
            .isAfter(DateTime.now().subtract(const Duration(days: 1)))) {
          emit(
            state.copy(
              ready: true,
              offline: true,
              profile: Json.from(saved['profile']),
              profileLoaded: true,
              professional: saved['professional'] == null
                  ? null
                  : Json.from(saved['professional']),
              professionalLoaded: saved.containsKey('professional'),
              settings: Json.from(saved['settings']),
              settingsLoaded: saved.containsKey('settings'),
              orders: (saved['orders'] as List)
                  .map((v) => Json.from(v as Map))
                  .toList(),
              ordersLoaded: saved['orders'] is List,
              lastSyncedAt: DateTime.tryParse('${saved['saved_at']}'),
            ),
          );
        } else {
          await _removeReadCache(_cacheUserId, prefs);
        }
      } catch (_) {
        await _removeReadCache(_cacheUserId, prefs);
      }
    }
    _auth = repository.db.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.passwordRecovery)
        emit(state.copy(recovering: true));
      if (event.event == AuthChangeEvent.signedOut) {
        unawaited(_removeReadCache(_cacheUserId, prefs));
        _poll?.cancel();
        _poll = null;
        _reconnectDebounce?.cancel();
        _cacheUserId = null;
        _initializedUser = null;
        _stopWatch();
        emit(AppState(ready: true, onboardingSeen: state.onboardingSeen));
      } else {
        if (repository.db.auth.currentUser != null) {
          // Publish the authenticated session before loading the profile so
          // AppGate can leave AuthPage immediately, even on a slow connection.
          emit(state.copy(ready: true, error: null));
          unawaited(EreaPushNotifications.bind(repository));
        }
        unawaited(refresh());
      }
    });
    _startConnectivityMonitor();
    if (repository.db.auth.currentUser != null) {
      unawaited(EreaPushNotifications.bind(repository));
    }
    await refresh();
  }

  String _secureCacheKey(String userId) => 'erea-read-cache:$userId';

  Future<String?> _readCachedSnapshot(
    String? userId,
    SharedPreferences prefs,
  ) async {
    if (userId == null) return null;
    final legacyKey = 'erea_read_cache_$userId';
    try {
      final secureValue = await _readCacheStorage.read(
        key: _secureCacheKey(userId),
      );
      if (secureValue != null) {
        await prefs.remove(legacyKey);
        return secureValue;
      }
      final legacyValue = prefs.getString(legacyKey);
      if (legacyValue == null) return null;
      if (utf8.encode(legacyValue).length > _maxReadCacheBytes) {
        await prefs.remove(legacyKey);
        return null;
      }
      await _readCacheStorage.write(
        key: _secureCacheKey(userId),
        value: legacyValue,
      );
      await prefs.remove(legacyKey);
      return legacyValue;
    } catch (_) {
      // Never keep the previous plaintext snapshot if secure migration fails.
      await prefs.remove(legacyKey);
      return null;
    }
  }

  Future<void> _writeReadCache(
    String userId,
    SharedPreferences prefs,
    String value,
  ) async {
    final legacyKey = 'erea_read_cache_$userId';
    if (utf8.encode(value).length > _maxReadCacheBytes) {
      await _removeReadCache(userId, prefs);
      return;
    }
    try {
      await _readCacheStorage.write(key: _secureCacheKey(userId), value: value);
      await prefs.remove(legacyKey);
    } catch (_) {
      // The online app remains usable; do not fall back to plaintext storage.
      await prefs.remove(legacyKey);
    }
  }

  Future<void> _removeReadCache(String? userId, SharedPreferences prefs) async {
    if (userId == null) return;
    try {
      await _readCacheStorage.delete(key: _secureCacheKey(userId));
    } catch (_) {
      // Clearing the legacy copy is still required if the secure store fails.
    } finally {
      await prefs.remove('erea_read_cache_$userId');
    }
  }

  void _startConnectivityMonitor() {
    final connectivity = Connectivity();
    _connectivity = connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
      onError: (_) {},
    );
    unawaited(
      connectivity
          .checkConnectivity()
          .then(_onConnectivityChanged)
          .catchError((_) {}),
    );
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final available = results.any(
      (result) => result != ConnectivityResult.none,
    );
    final previous = _networkAvailable;
    _networkAvailable = available;
    if (!available) {
      _poll?.cancel();
      _poll = null;
      _reconnectDebounce?.cancel();
      if (!isClosed && repository.db.auth.currentUser != null) {
        emit(state.copy(offline: true));
      }
      return;
    }
    if (previous == false) _scheduleReconnectRefresh();
  }

  void _scheduleReconnectRefresh() {
    _poll?.cancel();
    _poll = null;
    _reconnectDebounce?.cancel();
    _reconnectDebounce = Timer(const Duration(milliseconds: 1200), () async {
      if (isClosed || repository.db.auth.currentUser == null) return;
      try {
        final current = await Connectivity().checkConnectivity();
        if (current.any((result) => result != ConnectivityResult.none)) {
          _retryAttempt = 0;
          unawaited(EreaPushNotifications.bind(repository));
          await refresh();
        }
      } catch (_) {
        // The actual request remains the source of truth for reachability.
      }
    });
  }

  void _scheduleNextRefresh({Object? error}) {
    _poll?.cancel();
    if (isClosed ||
        repository.db.auth.currentUser == null ||
        _networkAvailable == false) {
      _poll = null;
      return;
    }
    Duration delay;
    if (error != null && isConnectivityError(error)) {
      _retryAttempt = math.min(_retryAttempt + 1, 6).toInt();
      final seconds = math.min(1 << (_retryAttempt - 1), 30).toInt();
      final jitterMs = math.Random().nextInt(1001);
      delay = Duration(seconds: seconds, milliseconds: jitterMs);
    } else {
      _retryAttempt = 0;
      delay = const Duration(seconds: 30);
    }
    _poll = Timer(delay, () => unawaited(refresh()));
  }

  Future<void> seenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    emit(state.copy(onboardingSeen: true));
  }

  Future<bool> enablePushNotifications() =>
      EreaPushNotifications.requestPermissionAndRegister(repository);

  Future<void> signOut() async {
    await EreaPushNotifications.unregister(repository);
    await repository.db.auth.signOut();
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
    _poll?.cancel();
    _poll = null;
    if (_refreshFuture != null) {
      if (forceWait) {
        await _refreshFuture;
        _poll?.cancel();
        _poll = null;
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
      final identity = await Future.wait<dynamic>([
        repository.own('profiles'),
        if (product == Product.pro)
          repository.own('pro_profiles')
        else
          Future<Json?>.value(null),
      ]);
      Json? profile = identity[0] as Json?;
      Json? professional = product == Product.pro ? identity[1] as Json? : null;
      final resumeProPresence =
          product == Product.pro &&
          professional != null &&
          _initializedUser != repository.uid &&
          (professional['is_live'] == true ||
              professional['is_in_service'] == true);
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
      final hideWalletFeatures =
          defaultTargetPlatform == TargetPlatform.android;
      if (product == Product.pro && !hideWalletFeatures) {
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
        final professionalRow = professional;
        if (professionalRow != null) {
          try {
            final eligibility =
                await repository.rpc('pro_order_eligibility') as Map;
            professional = {
              ...professionalRow,
              'wallet_eligible': eligibility['eligible'] == true,
              'wallet_minimum_cdf': eligibility['minimum_cdf'],
              'wallet_eligibility_known': true,
            };
          } catch (_) {
            // En cas d'indisponibilité, l'interface reste prudente ; le serveur
            // reste l'autorité finale pour autoriser toute nouvelle commande.
            professional = {
              ...professionalRow,
              'wallet_eligible': false,
              'wallet_eligibility_known': false,
            };
          }
        }
      }
      if (profile['is_suspended'] == true || profile['deleted_at'] != null) {
        await stopPosition();
        if (!isClosed && repository.db.auth.currentUser?.id == userId) {
          emit(
            state.copy(
              ready: true,
              profile: profile,
              profileLoaded: true,
              professional: professional,
              professionalLoaded: true,
              offers: const [],
            ),
          );
        }
        _scheduleNextRefresh();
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
            profileLoaded: true,
            professional: professional,
            professionalLoaded: true,
            error: null,
          ),
        );
      }

      if (_initializedUser != repository.uid) {
        _initializedUser = repository.uid;
        final uid = repository.uid;
        final channel = repository.db.channel('erea:$uid');
        void listenToOwnRows(
          String table,
          String column, {
          void Function(PostgresChangePayload payload)? onChange,
          bool Function(PostgresChangePayload payload)? shouldRefresh,
        }) {
          channel.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: column,
              value: uid,
            ),
            callback: (payload) {
              onChange?.call(payload);
              if (shouldRefresh?.call(payload) ?? true) unawaited(refresh());
            },
          );
        }

        listenToOwnRows(
          'orders',
          product == Product.pro ? 'pro_id' : 'client_id',
        );
        // Chaque notification qui arrive joue le son de son événement.
        listenToOwnRows(
          'notifications',
          'user_id',
          onChange: (payload) {
            if (payload.eventType == PostgresChangeEvent.insert) {
              playNotificationSound(payload.newRecord);
            }
          },
        );
        if (product == Product.pro) {
          // `heartbeat` réécrit cette ligne à chaque position envoyée : seul un
          // changement de statut justifie un rafraîchissement complet.
          listenToOwnRows(
            'pro_profiles',
            'id',
            shouldRefresh: (payload) => proProfileStatusChanged(
              state.professional,
              payload.newRecord,
            ),
          );
          listenToOwnRows('wallet_accounts', 'pro_id');
          listenToOwnRows('dispatch_offers', 'pro_id');
        }
        _channel = channel.subscribe();
      }
      final initialData = await Future.wait<dynamic>([
        repository.rows('app_settings', limit: 1),
        repository.history(),
      ]);
      final settingsList = List<Json>.from(initialData[0] as List);
      final settings = settingsList.isNotEmpty
          ? settingsList.first
          : <String, dynamic>{};
      final orders = List<Json>.from(initialData[1] as List);
      final current = orders.where(activeOrder).firstOrNull;
      if (current?['status'] == 'pending') {
        final fresh = await repository.rpc('refresh_order', {
          'p_order': current!['id'],
        });
        orders[orders.indexOf(current)] = Json.from(fresh as Map);
      }
      if (!isClosed && repository.db.auth.currentUser?.id == userId) {
        emit(
          state.copy(
            settings: settings,
            settingsLoaded: true,
            orders: orders,
            ordersLoaded: true,
          ),
        );
      }

      if (userId != null) unawaited(_refreshNotifications(userId));
      final secondaryData = await Future.wait<dynamic>([
        if (product == Product.pro)
          repository.rows(
            'dispatch_offers',
            field: 'pro_id',
            value: repository.uid,
          )
        else
          Future.value(<Json>[]),
      ]);
      final offers = List<Json>.from(secondaryData[0] as List)
          .where(
            (x) =>
                x['status'] == 'offered' &&
                (DateTime.tryParse('${x['expires_at']}')
                        ?.isAfter(DateTime.now()) ??
                    false),
          )
          .toList();
      if (userId == null ||
          isClosed ||
          repository.db.auth.currentUser?.id != userId) {
        return;
      }
      _cacheUserId = userId;
      final prefs = await SharedPreferences.getInstance();
      await _writeReadCache(
        userId,
        prefs,
        jsonEncode({
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'profile': profile,
          'professional': professional,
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
          profileLoaded: true,
          professional: professional,
          professionalLoaded: true,
          settings: settings,
          settingsLoaded: true,
          orders: orders,
          ordersLoaded: true,
          offers: offers,
          offersLoaded: true,
          error: null,
        ),
      );
      if (resumeProPresence) {
        unawaited(
          watchPosition(live: professional?['is_in_service'] == true)
              .catchError((Object error) {
                if (!isClosed) emit(state.copy(error: friendlyError(error)));
              }),
        );
      }
      _retryAttempt = 0;
      _scheduleNextRefresh();
      if (offers.isNotEmpty && _alertedOffer != offers.first['id']) {
        _alertedOffer = offers.first['id'];
        unawaited(HapticFeedback.heavyImpact());
        unawaited(EreaAudioService.play(EreaSound.newOffer));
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
      _scheduleNextRefresh(error: e);
    }
  }

  /// Un même compte peut être client et pro : chaque app n'affiche que les
  /// notifications qui la concernent (`audience` nulle = les deux).
  bool notificationForThisApp(Map<String, dynamic> row) {
    final audience = row['audience'];
    return audience == null || audience == product.name;
  }

  /// Son d'une notification reçue pendant que l'app est ouverte.
  void playNotificationSound(Map<String, dynamic> row) {
    if (isClosed || row.isEmpty || row['read_at'] != null) return;
    // Mêmes règles que la liste : la version Pro n'expose pas les recharges.
    if (product == Product.pro && row['target'] == 'recharge') return;
    if (!notificationForThisApp(row)) return;
    unawaited(
      EreaAudioService.play(
        EreaAudioService.soundFor(
          title: row['title']?.toString(),
          target: row['target']?.toString(),
        ),
      ),
    );
  }

  Future<void> _refreshNotifications(String userId) async {
    if (!_notificationLoads.add(userId)) return;
    try {
      final rows = await repository.db
          .from('notifications')
          .select('id,title,body,target,target_id,audience,read_at,created_at')
          .order('created_at', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 15));
      if (isClosed || repository.db.auth.currentUser?.id != userId) return;
      final notifications = rows
          .map((row) => Json.from(row as Map))
          .where((row) => product != Product.pro || row['target'] != 'recharge')
          .where(notificationForThisApp)
          .toList();
      emit(state.copy(notifications: notifications, notificationsLoaded: true));
    } catch (_) {
      // Notifications are secondary; the dashboard stays usable and the next refresh retries.
    } finally {
      _notificationLoads.remove(userId);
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
        'Autorisez la localisation dans les réglages, puis réessayez.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    ).timeout(const Duration(seconds: 15));
  }

  /// Publie la position de l'appareil via `heartbeat`.
  ///
  /// [live] : prestation en cours (pro en route, client qui se rend au
  /// salon) — relevés fins et fréquents pour un suivi fluide sur la carte de
  /// l'autre partie. Sinon, présence du pro : relevés espacés.
  Future<void> watchPosition({
    bool shareClient = false,
    bool live = false,
  }) async {
    final initial = await position();
    await stopPosition();
    _shareClient = shareClient;
    _livePosition = live || shareClient;
    void send(Position p) {
      if (isClosed) return;
      ownPosition.value = p;
      _pendingPosition = p;
      _schedulePositionFlush();
    }

    send(initial);
    // Relevé frais même à l'arrêt : la présence et la fraîcheur restent vraies.
    _heartbeat = Timer.periodic(Duration(seconds: _livePosition ? 15 : 30), (
      _,
    ) async {
      try {
        send(await position());
      } catch (e) {
        // Pas de relevé GPS (intérieur, GPS lent) : le téléphone est pourtant
        // allumé. On renvoie la dernière position connue pour que le pro
        // reste en ligne ; seul un téléphone éteint ou sans réseau cesse de
        // donner signe de vie.
        final last = ownPosition.value;
        if (last != null) send(last);
        if (!isClosed) {
          emit(
            state.copy(offline: isConnectivityError(e) ? true : state.offline),
          );
        }
      }
    });
    final accuracy = _livePosition
        ? LocationAccuracy.bestForNavigation
        : LocationAccuracy.high;
    final distanceFilter = _livePosition ? 5 : 20;
    // Pro en ligne : l'app continue de donner signe de vie hors de l'écran.
    // Android : service au premier plan (notification permanente) avec
    // verrou de veille. iPhone : mode « localisation en arrière-plan »
    // (UIBackgroundModes dans eREA Pro uniquement).
    final pro = product == Product.pro;
    final LocationSettings settings =
        defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: accuracy,
            distanceFilter: distanceFilter,
            activityType: ActivityType.otherNavigation,
            pauseLocationUpdatesAutomatically: false,
            allowBackgroundLocationUpdates: pro,
            showBackgroundLocationIndicator: pro,
          )
        : AndroidSettings(
            accuracy: accuracy,
            distanceFilter: distanceFilter,
            intervalDuration: Duration(seconds: _livePosition ? 3 : 20),
            foregroundNotificationConfig: pro
                ? const ForegroundNotificationConfig(
                    notificationTitle: 'eREA Pro · En ligne',
                    notificationText: 'Vous restez visible pour les demandes proches, même hors de l’application.',
                    enableWakeLock: true,
                    setOngoing: true,
                  )
                : null,
          );
    _location = Geolocator.getPositionStream(locationSettings: settings).listen(
      send,
      onError: (Object e) {
        if (!isClosed) {
          emit(
            state.copy(offline: isConnectivityError(e) ? true : state.offline),
          );
        }
      },
    );
  }

  /// Envoie le dernier relevé en respectant un écart minimal entre deux
  /// appels (2 s en prestation, 5 s en présence).
  void _schedulePositionFlush() {
    if (_positionFlush?.isActive ?? false) return;
    final minGap = _livePosition
        ? const Duration(seconds: 2)
        : const Duration(seconds: 5);
    final last = _lastPositionSentAt;
    final wait = last == null
        ? Duration.zero
        : minGap - DateTime.now().difference(last);
    _positionFlush = Timer(
      wait.isNegative ? Duration.zero : wait,
      () => unawaited(_flushPosition()),
    );
  }

  Future<void> _flushPosition() async {
    final p = _pendingPosition;
    if (p == null ||
        _sendingPosition ||
        isClosed ||
        repository.db.auth.currentUser == null) {
      return;
    }
    _pendingPosition = null;
    _sendingPosition = true;
    _lastPositionSentAt = DateTime.now();
    try {
      await repository.rpc('heartbeat', {
        'p_lat': p.latitude,
        'p_lng': p.longitude,
        'p_share_client': _shareClient,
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
    // Un relevé arrivé pendant l'envoi part juste après : jamais perdu.
    if (_pendingPosition != null) _schedulePositionFlush();
  }

  Future<void> stopPosition() async {
    _heartbeat?.cancel();
    _heartbeat = null;
    _positionFlush?.cancel();
    _positionFlush = null;
    _pendingPosition = null;
    await _location?.cancel();
    _location = null;
  }

  /// Le pro termine sa prestation : retour au rythme de présence.
  Future<void> relaxPosition() async {
    if (product != Product.pro || !_livePosition) return;
    if (state.professional?['is_live'] == true) {
      await watchPosition();
    } else {
      await stopPosition();
      _livePosition = false;
    }
  }

  /// Client qui se rend au salon : sa position est partagée avec le pro
  /// tant que la commande est acceptée, puis le partage s'arrête.
  void syncClientTravel(Json? order) {
    if (product != Product.client || isClosed) return;
    final id = order?['id']?.toString();
    final travels =
        order?['travel_option'] == 'client_moves' &&
        order?['status'] == 'accepted';
    if (travels && id != null) {
      if (_travelSharingOrder == id) return;
      _travelSharingOrder = id;
      unawaited(
        watchPosition(shareClient: true, live: true).catchError((Object e) {
          // Sans permission de localisation, le suivi continue côté pro
          // (simple absence du repère client) : aucune erreur bloquante.
          debugPrint('[Travel] Client position unavailable: ${e.runtimeType}');
        }),
      );
      return;
    }
    final sharing = _travelSharingOrder;
    if (sharing == null) return;
    // Une vue en retard (commande encore « pending ») n'arrête rien.
    if (order != null && id == sharing && order['status'] == 'pending') return;
    if (order != null && id != sharing) return;
    _travelSharingOrder = null;
    _shareClient = false;
    _livePosition = false;
    unawaited(stopPosition());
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
    _reconnectDebounce?.cancel();
    await _auth?.cancel();
    await _connectivity?.cancel();
    _stopWatch();
    ownPosition.dispose();
    return super.close();
  }

  @override
  void emit(AppState state) {
    if (isClosed) return;
    super.emit(state);
    // Client au salon : le partage suit la commande, quel que soit l'écran.
    if (product == Product.client) syncClientTravel(state.currentOrder);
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
    return 'Impossible de finaliser l’authentification. Vérifiez vos informations et réessayez.';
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

/// Vrai si la ligne `pro_profiles` reçue change un statut affiché par l'app
/// Pro. Les seuls battements de présence (`heartbeat_at`, position,
/// `updated_at`) ne déclenchent pas de rafraîchissement complet.
@visibleForTesting
bool proProfileStatusChanged(
  Map<String, dynamic>? known,
  Map<String, dynamic> incoming,
) {
  if (known == null || incoming.isEmpty) return true;
  const statusColumns = [
    'is_live',
    'is_in_service',
    'verification_status',
    'verification_reason',
    'document_type',
    'active_currency',
  ];
  return statusColumns.any(
    (column) => incoming.containsKey(column) && incoming[column] != known[column],
  );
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
