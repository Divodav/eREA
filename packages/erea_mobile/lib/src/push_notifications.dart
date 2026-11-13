import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef PushOpenCallback = void Function(Map<String, Object?> data);

class EreaPushNotifications {
  EreaPushNotifications._();

  static final EreaPushNotifications instance = EreaPushNotifications._();

  static const _channelId = 'erea_orders';
  static const _channelName = 'Alertes de commande';
  static const _channelDescription =
      'Notifications importantes sur les commandes et les réservations.';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  PushOpenCallback? _onNotificationOpened;
  String? _registeredToken;
  bool _initialized = false;

  Future<Map<String, Object?>?> initialize({
    required PushOpenCallback onNotificationOpened,
  }) async {
    if (_initialized) return null;
    _initialized = true;
    _onNotificationOpened = onNotificationOpened;

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final data = _decodePayload(response.payload);
        if (data != null) _onNotificationOpened?.call(data);
      },
    );

    if (!kIsWeb && Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              _channelName,
              description: _channelDescription,
              importance: Importance.high,
            ),
          );
    }

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (!kIsWeb && Platform.isIOS) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);
    // Le backend cible encore les jetons FCM classiques. Migrer les deux
    // côtés ensemble avant de passer aux Firebase Installation IDs.
    // ignore: deprecated_member_use
    _messaging.onTokenRefresh.listen(_registerToken);
    Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn ||
          state.event == AuthChangeEvent.tokenRefreshed) {
        unawaited(_registerCurrentToken());
      }
    });

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _messaging.setAutoInitEnabled(true);
      await _registerCurrentToken();
    }

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) return _messageData(initialMessage);

    final localLaunch = await _localNotifications
        .getNotificationAppLaunchDetails();
    if (localLaunch?.didNotificationLaunchApp ?? false) {
      return _decodePayload(localLaunch?.notificationResponse?.payload);
    }
    return null;
  }

  Future<void> unregisterCurrentToken() async {
    if (!_initialized) return;
    final tokens = <String>{};
    if (_registeredToken != null) tokens.add(_registeredToken!);
    try {
      // ignore: deprecated_member_use
      final current = await _messaging.getToken();
      if (current != null) tokens.add(current);
    } catch (_) {
      // Le retrait du jeton mémorisé reste tenté même si FCM est momentanément
      // indisponible.
    }
    for (final token in tokens) {
      try {
        await Supabase.instance.client.rpc(
          'delete_device_token',
          params: {'p_token': token},
        );
      } catch (_) {
        // La déconnexion doit rester possible en cas de coupure réseau.
      }
    }
    _registeredToken = null;
  }

  Future<void> _registerCurrentToken() async {
    if (Supabase.instance.client.auth.currentUser == null) return;
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) await _registerToken(token);
    } catch (_) {
      // APNs peut ne pas avoir encore fourni son jeton sur iOS. Le flux
      // onTokenRefresh réessaiera dès que Firebase en aura un.
    }
  }

  Future<void> _registerToken(String token) async {
    if (Supabase.instance.client.auth.currentUser == null) return;
    if (_registeredToken != null && _registeredToken != token) {
      try {
        await Supabase.instance.client.rpc(
          'delete_device_token',
          params: {'p_token': _registeredToken},
        );
      } catch (_) {
        // Le nouvel enregistrement ci-dessous reste prioritaire.
      }
    }

    try {
      await Supabase.instance.client.rpc(
        'save_device_token',
        params: {
          'p_token': token,
          'p_platform': !kIsWeb && Platform.isIOS ? 'ios' : 'android',
        },
      );
      _registeredToken = token;
    } catch (_) {
      // Une prochaine connexion ou rotation du jeton relancera l'inscription.
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title == null || body == null) return;

    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(_messageData(message)),
    );
  }

  void _handleOpenedMessage(RemoteMessage message) {
    _onNotificationOpened?.call(_messageData(message));
  }

  Map<String, Object?> _messageData(RemoteMessage message) => {
    for (final entry in message.data.entries) entry.key: entry.value,
  };

  Map<String, Object?>? _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>)
        return Map<String, Object?>.from(decoded);
    } on FormatException {
      return null;
    }
    return null;
  }
}

Future<void> signOutErea() async {
  await EreaPushNotifications.instance.unregisterCurrentToken();
  await Supabase.instance.client.auth.signOut();
}
