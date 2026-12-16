import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../domain.dart';
import '../repository.dart';
import 'audio_service.dart';

typedef EreaExternalTarget = ({String type, String id});

/// Captures verified HTTPS links before the app's authenticated navigator exists.
class EreaDeepLinks {
  static const _hosts = {'erea-app.com'};
  static final AppLinks _appLinks = AppLinks();
  static final StreamController<Uri> _events = StreamController.broadcast();
  static final Queue<Uri> _pending = Queue<Uri>();
  static StreamSubscription<Uri>? _subscription;

  static Stream<Uri> get events => _events.stream;

  static Future<void> initialize() async {
    if (_subscription != null) return;
    _subscription = _appLinks.uriLinkStream.listen(_capture);
  }

  static Uri? takePending() => _pending.isEmpty ? null : _pending.removeFirst();

  static void _capture(Uri uri) {
    if (uri.scheme == 'erea-pro' && uri.host == 'wallet-return') {
      if (_events.hasListener) {
        _events.add(uri);
      } else {
        _pending.clear();
        _pending.addLast(uri);
      }
      return;
    }
    if (uri.scheme != 'https' || !_hosts.contains(uri.host.toLowerCase())) {
      return;
    }
    if (_events.hasListener) {
      _events.add(uri);
    } else {
      _pending.clear();
      _pending.addLast(uri);
    }
  }

  static EreaExternalTarget? targetFromUri(Uri uri) {
    if (uri.scheme == 'erea-pro' &&
        uri.host == 'wallet-return' &&
        uri.pathSegments.isEmpty &&
        uri.queryParameters.isEmpty) {
      return (type: 'wallet-return', id: '');
    }
    if (uri.scheme != 'https' || !_hosts.contains(uri.host.toLowerCase())) {
      return null;
    }
    final parts = uri.pathSegments;
    if (parts.isEmpty) return null;
    final type = switch (parts.first) {
      'orders' => 'order',
      'disputes' => 'dispute',
      'profile' => 'profile',
      'kyc' => 'kyc',
      'reviews' => 'reviews',
      _ => '',
    };
    if (type.isEmpty) return null;
    final requiresId = type == 'order' || type == 'dispute';
    final id = parts.length > 1 ? parts[1] : '';
    if (requiresId && !_isUuid(id)) return null;
    if (!requiresId && parts.length != 1) return null;
    return (type: type, id: id);
  }

  static EreaExternalTarget? _targetFromData(Map<String, dynamic> data) {
    final type = '${data['target'] ?? ''}';
    final id = '${data['target_id'] ?? ''}';
    const noIdTargets = {'profile', 'kyc', 'reviews'};
    if (noIdTargets.contains(type) && (id.isEmpty || id == 'null')) {
      return (type: type, id: '');
    }
    if ((type == 'order' || type == 'dispute') && _isUuid(id)) {
      return (type: type, id: id);
    }
    final link = Uri.tryParse('${data['deep_link_url'] ?? ''}');
    return link == null ? null : targetFromUri(link);
  }

  static EreaExternalTarget? targetFromMessage(RemoteMessage message) =>
      _targetFromData(message.data);

  static bool _isUuid(String value) => RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  ).hasMatch(value);
}

/// Canal de notification Android d'un type d'événement eREA.
///
/// Le son d'un canal est fixé à sa création : chaque événement important a
/// donc son canal, avec son propre son (fichiers `res/raw/erea_*.wav`
/// générés par `scripts/generate_sounds.py`). Les identifiants sont partagés
/// avec la fonction `send-push`.
class EreaNotificationChannel {
  final String id;
  final String name;
  final String description;
  final String rawSound;
  final Importance importance;

  const EreaNotificationChannel(
    this.id,
    this.name,
    this.description,
    this.rawSound, {
    this.importance = Importance.high,
  });

  static const requests = EreaNotificationChannel(
    'erea_requests_v2',
    'Nouvelles demandes',
    'Demandes de prestation à accepter rapidement',
    'erea_new_request',
    importance: Importance.max,
  );
  static const arrivals = EreaNotificationChannel(
    'erea_arrivals_v2',
    'Arrivée du professionnel',
    'Votre professionnel est arrivé',
    'erea_pro_arrived',
    importance: Importance.max,
  );
  static const orderUpdates = EreaNotificationChannel(
    'erea_order_updates_v2',
    'Suivi de commande',
    'Acceptation, fin ou annulation de vos commandes',
    'erea_order_update',
  );
  static const account = EreaNotificationChannel(
    'erea_account_v2',
    'Compte et paiements',
    'Avis et mises à jour de votre compte',
    'erea_notification',
    importance: Importance.defaultImportance,
  );

  /// Pro, app fermée : sonnerie longue d'environ 9 s (« appel entrant »).
  /// Le son brut n'existe que dans eREA Pro.
  static const incomingRequests = EreaNotificationChannel(
    'erea_incoming_requests_v2',
    'Sonnerie des nouvelles demandes',
    'Sonne quand une demande proche de vous attend votre réponse',
    'erea_new_request_ring',
    importance: Importance.max,
  );

  static const all = [requests, arrivals, orderUpdates, account];

  /// Canaux des premières versions, aux anciens sons, supprimés au démarrage.
  static const legacyIds = [
    'erea_requests',
    'erea_arrivals',
    'erea_order_updates',
    'erea_account',
    'erea_incoming_requests',
  ];

  static List<EreaNotificationChannel> forProduct(Product? product) => [
    ...all,
    if (product == Product.pro) incomingRequests,
  ];

  /// Canal d'un son eREA (même règle que `send-push`).
  static EreaNotificationChannel forSound(EreaSound sound) => switch (sound) {
    EreaSound.newOffer => requests,
    EreaSound.proArrived => arrivals,
    EreaSound.offerAccepted ||
    EreaSound.completed ||
    EreaSound.cancelled ||
    EreaSound.expired => orderUpdates,
    _ => account,
  };

  AndroidNotificationChannel get android => AndroidNotificationChannel(
    id,
    name,
    description: description,
    importance: importance,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(rawSound),
    enableVibration: true,
    // Visible et sonore aussi écran verrouillé.
    audioAttributesUsage: importance == Importance.max
        ? AudioAttributesUsage.notificationRingtone
        : AudioAttributesUsage.notification,
  );
}

/// FCM registration and notification-tap buffering for both eREA apps.
class EreaPushNotifications {
  static final StreamController<RemoteMessage> _opened =
      StreamController.broadcast();
  static final StreamController<RemoteMessage> _foreground =
      StreamController.broadcast();
  static final Queue<RemoteMessage> _pending = Queue<RemoteMessage>();
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _openedSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<String>? _registeredSubscription;
  static StreamSubscription<String>? _unregisteredSubscription;
  static EreaRepository? _repository;
  static String? _registrationId;
  static bool _initialized = false;
  static bool _localNotificationsInitialized = false;

  static Stream<RemoteMessage> get opened => _opened.stream;
  static Stream<RemoteMessage> get foreground => _foreground.stream;
  static bool get isInitialized => _initialized;

  static Future<bool> initialize({Product? product}) async {
    if (Firebase.apps.isEmpty) return false;
    try {
      final messaging = FirebaseMessaging.instance;
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _initializeAndroidNotifications(product);
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        unawaited(EreaIosNotificationSounds.install());
      }
      // App ouverte : la bannière s'affiche sans le son système, l'app joue
      // elle-même le son de l'événement (pas de double son).
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: false,
      );
      _openedSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
        _captureOpened,
      );
      _foregroundSubscription ??= FirebaseMessaging.onMessage.listen((message) {
        _foreground.add(message);
        unawaited(EreaAudioService.play(soundForMessage(message)));
        if (defaultTargetPlatform == TargetPlatform.android) {
          unawaited(_showAndroidNotification(message));
        }
      });
      final initial = await messaging.getInitialMessage();
      if (initial != null) _captureOpened(initial);
      if (defaultTargetPlatform == TargetPlatform.android) {
        final localLaunch = await _localNotifications
            .getNotificationAppLaunchDetails();
        if (localLaunch?.didNotificationLaunchApp ?? false) {
          final message = _messageFromLocalPayload(
            localLaunch?.notificationResponse?.payload,
          );
          if (message != null) _captureOpened(message);
        }
      }
      _registeredSubscription ??= messaging.onRegistered.listen((id) {
        if (id.isEmpty) return;
        _registrationId = id;
        final repository = _repository;
        if (repository != null) {
          unawaited(_saveRegistrationIfAllowed(repository, id));
        }
      });
      _unregisteredSubscription ??= messaging.onUnregistered.listen((id) {
        if (id == _registrationId) _registrationId = null;
        final repository = _repository;
        if (repository != null && id.isNotEmpty) {
          unawaited(_deleteRegistrationQuietly(repository, id));
        }
      });
      _initialized = true;
      return true;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }

  static RemoteMessage? takePending() =>
      _pending.isEmpty ? null : _pending.removeFirst();

  static void _captureOpened(RemoteMessage message) {
    if (_opened.hasListener) {
      _opened.add(message);
    } else {
      _pending.clear();
      _pending.addLast(message);
    }
  }

  static Future<void> _initializeAndroidNotifications(Product? product) async {
    if (_localNotificationsInitialized) return;
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final message = _messageFromLocalPayload(response.payload);
        if (message != null) _captureOpened(message);
      },
    );
    final android = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // Android fige le son d'un canal à sa création : les sons ayant changé,
    // les canaux sont recréés sous un nouvel identifiant (`_v2`) et les
    // anciens supprimés, sinon les téléphones garderaient les anciens sons.
    for (final legacy in EreaNotificationChannel.legacyIds) {
      try {
        await android?.deleteNotificationChannel(channelId: legacy);
      } catch (_) {}
    }
    for (final channel in EreaNotificationChannel.forProduct(product)) {
      try {
        await android?.createNotificationChannel(channel.android);
      } catch (_) {
        // Un canal refusé n'empêche pas les autres ni l'affichage.
      }
    }
    _localNotificationsInitialized = true;
  }

  static Future<void> _showAndroidNotification(RemoteMessage message) async {
    if (!_localNotificationsInitialized) return;
    final notification = message.notification;
    final title = notification?.title ?? '${message.data['title'] ?? ''}';
    final body = notification?.body ?? '${message.data['body'] ?? ''}';
    if (title.trim().isEmpty && body.trim().isEmpty) return;

    final rawId = message.messageId ?? jsonEncode(message.data);
    final id = rawId.hashCode & 0x7fffffff;
    final channel = EreaNotificationChannel.forSound(soundForMessage(message));
    try {
      await _localNotifications.show(
        id: id,
        title: title.trim().isEmpty ? 'eREA' : title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: Priority.high,
            // Le son est déjà joué par l'app (premier plan).
            silent: true,
          ),
        ),
        payload: jsonEncode(message.toMap()),
      );
    } catch (_) {
      // An OS-level denial must not interrupt in-app notification handling.
    }
  }

  /// Son d'un push : clé `data.sound` posée par `send-push`, sinon cible.
  static EreaSound soundForMessage(RemoteMessage message) =>
      EreaAudioService.soundFor(
        soundKey: message.data['sound']?.toString(),
        target: message.data['target']?.toString(),
      );

  static RemoteMessage? _messageFromLocalPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      return RemoteMessage.fromMap(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  /// Rattache le téléphone au compte connecté.
  ///
  /// Sans autorisation des notifications (Android 13+ et iOS), aucun jeton
  /// n'est enregistré : le serveur n'a alors aucun téléphone à prévenir et
  /// aucune alerte ni aucun son n'arrive app fermée. La demande système est
  /// posée par l'écran d'autorisations affiché après la connexion
  /// (`PermissionsGate`), puis par le bouton des Paramètres ou le passage en
  /// ligne d'un pro. Ici, on enregistre seulement le jeton si c'est déjà permis.
  static Future<void> bind(EreaRepository repository) async {
    _repository = repository;
    if (!_initialized) return;
    await registerIfAllowed(repository);
  }

  /// Vrai si le téléphone peut afficher les alertes eREA.
  static Future<bool> hasPermission() async {
    if (!_initialized) return false;
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      return _isAuthorized(settings.authorizationStatus);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermissionAndRegister(
    EreaRepository repository,
  ) async {
    if (!_initialized)
      throw StateError('Les notifications ne sont pas configurées.');
    _repository = repository;
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (!_isAuthorized(settings.authorizationStatus)) return false;
    return _registerAndSave(repository);
  }

  static Future<bool> registerIfAllowed(EreaRepository repository) async {
    if (!_initialized || repository.db.auth.currentUser == null) return false;
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (!_isAuthorized(settings.authorizationStatus)) return false;
      return await _registerAndSave(repository);
    } catch (_) {
      return false;
    }
  }

  static Future<void> unregister(EreaRepository repository) async {
    if (!_initialized) return;
    final user = repository.db.auth.currentUser;
    try {
      final id = _registrationId;
      if (user != null && id != null && id.isNotEmpty) {
        await repository.rpc('delete_device_token', {'p_token': id});
      }
    } catch (_) {
      // Sign-out must remain possible; the old FCM token is revoked below.
    } finally {
      try {
        await FirebaseMessaging.instance.unregister().timeout(
          const Duration(seconds: 5),
        );
      } catch (_) {
        // Firebase may be temporarily unavailable during sign-out.
      }
      _registrationId = null;
      _repository = null;
    }
  }

  static Future<bool> _registerAndSave(EreaRepository repository) async {
    final messaging = FirebaseMessaging.instance;
    final registration = messaging.onRegistered.first.timeout(
      const Duration(seconds: 12),
    );
    await messaging.register().timeout(const Duration(seconds: 12));
    final id = _registrationId ?? await registration;
    if (id.isEmpty) return false;
    _registrationId = id;
    await _saveToken(repository, id);
    return true;
  }

  static Future<void> _saveRegistrationIfAllowed(
    EreaRepository repository,
    String id,
  ) async {
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (_isAuthorized(settings.authorizationStatus)) {
        await _saveToken(repository, id);
      }
    } catch (_) {
      // The reconnect path retries registration without affecting app usage.
    }
  }

  static Future<void> _deleteRegistrationQuietly(
    EreaRepository repository,
    String id,
  ) async {
    try {
      await repository.rpc('delete_device_token', {'p_token': id});
    } catch (_) {
      // Local unregistration should never prevent app usage.
    }
  }

  static Future<void> _saveToken(EreaRepository repository, String id) async {
    if (repository.db.auth.currentUser == null || id.length < 20) return;
    await repository.rpc('save_device_token', {
      'p_token': id,
      'p_platform': switch (defaultTargetPlatform) {
        TargetPlatform.iOS => 'ios',
        TargetPlatform.android => 'android',
        _ => throw UnsupportedError(
          'eREA notifications require iOS or Android.',
        ),
      },
      // Un même compte peut avoir les deux apps : le serveur n'envoie à ce
      // téléphone que les alertes de cette application.
      if (repository.product != null) 'p_app': repository.product!.name,
    });
  }

  static bool _isAuthorized(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;
}

/// Sons eREA des push iPhone (app fermée).
///
/// iOS ne joue un son de notification personnalisé que s'il se trouve dans le
/// bundle de l'app ou dans `Library/Sounds`. Les sons eREA étant des assets
/// Flutter, l'app les copie au démarrage dans `Library/Sounds` sous le nom
/// `erea_<son>.wav` attendu par `send-push` (`aps.sound`).
class EreaIosNotificationSounds {
  EreaIosNotificationSounds._();

  static const files = [
    'new_request_ring',
    'new_request',
    'accepted',
    'pro_arrived',
    'completed',
    'cancelled',
    'expired',
    'payment',
    'review',
    'notification',
  ];

  static Future<void> install() async {
    try {
      final library = await getLibraryDirectory();
      final folder = Directory('${library.path}/Sounds');
      await folder.create(recursive: true);
      for (final name in files) {
        final target = File('${folder.path}/erea_$name.wav');
        final data = await rootBundle.load(
          'packages/erea_mobile/assets/sounds/$name.wav',
        );
        if (await target.exists() &&
            await target.length() == data.lengthInBytes) {
          continue;
        }
        await target.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
    } catch (_) {
      // Sans copie, iOS joue le son par défaut : la notification arrive quand même.
    }
  }
}
