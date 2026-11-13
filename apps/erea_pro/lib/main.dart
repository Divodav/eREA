import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:erea_mobile/erea_mobile.dart';

import 'firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() => startErea(
  Product.pro,
  firebaseOptions: DefaultFirebaseOptions.currentPlatform,
  backgroundMessageHandler: firebaseMessagingBackgroundHandler,
);
