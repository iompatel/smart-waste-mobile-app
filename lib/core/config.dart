import 'package:flutter/foundation.dart';

class AppConfig {
  static bool get useLocalBackend {
    if (kIsWeb) {
      return false;
    }

    const defined = bool.fromEnvironment('USE_LOCAL_BACKEND', defaultValue: false);
    return defined;
  }

  static String get apiBaseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000/api';
    }

    return 'http://localhost:4000/api';
  }
}
