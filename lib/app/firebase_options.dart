import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Shared Firebase options matching SmartWasteWebPortal & `google-services.json` (`smartwaste-98f9a`).
/// Using explicit options ensures Citizen, Worker, and Admin Android flavors all bind to the same Firebase project.
class SmartWasteFirebaseOptions {
  const SmartWasteFirebaseOptions._();

  static const String projectId = 'smartwaste-98f9a';
  static const String messagingSenderId = '658050994712';
  static const String storageBucket = 'smartwaste-98f9a.firebasestorage.app';

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: String.fromEnvironment(
      'FIREBASE_ANDROID_API_KEY',
      defaultValue: 'AIzaSyA9m_2Zb4Q0rz6BwxJHhI6QFxuo6Pgmw8s',
    ),
    appId: String.fromEnvironment(
      'FIREBASE_ANDROID_APP_ID',
      defaultValue: '1:658050994712:android:e5ac73e17d7fefb980a96d',
    ),
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: String.fromEnvironment(
      'FIREBASE_WEB_API_KEY',
      defaultValue: 'AIzaSyDKncPrxH2IEI1Vvthk2JtO50EWKIUzTQs',
    ),
    appId: String.fromEnvironment(
      'FIREBASE_WEB_APP_ID',
      defaultValue: '1:658050994712:web:622f26927457f8eb80a96d',
    ),
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    authDomain: 'smartwaste-98f9a.firebaseapp.com',
    storageBucket: storageBucket,
  );

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return android;
  }
}
