import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => switch (defaultTargetPlatform) {
    TargetPlatform.android => android,
    TargetPlatform.iOS => ios,
    _ => throw UnsupportedError('Firebase est configuré pour Android et iOS.'),
  };

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyARLMNLMQ0DU4csZRJ1EZxv0QVyi71Zu-8",
    appId: "1:689569640318:android:8587a8c0f2e10e74d80d2f",
    messagingSenderId: "689569640318",
    projectId: "erea-production",
    storageBucket: "erea-production.firebasestorage.app",
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyATN_F4iZKNyFvGDQEwwNZ0gkm11JUmYHA",
    appId: "1:689569640318:ios:6bf003abd4af0a32d80d2f",
    messagingSenderId: "689569640318",
    projectId: "erea-production",
    storageBucket: "erea-production.firebasestorage.app",
    iosBundleId: "com.erea.pro",
  );
}
