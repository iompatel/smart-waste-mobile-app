import 'package:flutter/foundation.dart';

/// Environment and backend endpoint configuration matching SmartWasteWebPortal.
class AppConfig {
  static const String defaultProductionApiUrl = 'https://smartwaste-backend-5zei.onrender.com/api';
  static const String defaultAdminApiUrl = 'https://admin.smartwaste.dpdns.org/api';
  static const String defaultAdminWakeUrl = 'https://smartwaste-admin-backend.onrender.com/api/ready';

  static String? _runtimeApiOverride;
  static String? _runtimeAdminApiOverride;

  /// Optional runtime overrides set in Settings for staging/local servers.
  static void setRuntimeOverrides({String? apiBaseUrl, String? adminApiBaseUrl}) {
    _runtimeApiOverride = _normalizeUrl(apiBaseUrl);
    _runtimeAdminApiOverride = _normalizeUrl(adminApiBaseUrl);
  }

  static String? _normalizeUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final clean = trimmed.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(clean);
    if (uri == null || uri.host.isEmpty) return null;
    // Release builds only talk HTTPS so tokens cannot be sent over plain http.
    if (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http')) return null;
    if (clean.endsWith('/api')) return clean;
    return '$clean/api';
  }

  static bool get useLocalBackend {
    if (kIsWeb || kReleaseMode) {
      return false;
    }

    const defined = bool.fromEnvironment('USE_LOCAL_BACKEND', defaultValue: false);
    return defined;
  }

  /// Public and Worker API base URL.
  static String get apiBaseUrl {
    final override = _runtimeApiOverride;
    if (override != null && override.isNotEmpty) {
      return override;
    }

    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined.replaceAll(RegExp(r'/+$'), '');
    }

    if (useLocalBackend) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return 'http://10.0.2.2:4000/api';
      }
      return 'http://localhost:4000/api';
    }

    return defaultProductionApiUrl;
  }

  /// Private Admin API base URL (supports Cloudflare edge gate or combined local backend).
  static String get adminApiBaseUrl {
    final override = _runtimeAdminApiOverride;
    if (override != null && override.isNotEmpty) {
      return override;
    }

    const defined = String.fromEnvironment('ADMIN_API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined.replaceAll(RegExp(r'/+$'), '');
    }

    // If citizen/worker URL points to a custom/local combined server, default admin there too.
    final customPublic = _runtimeApiOverride ?? const String.fromEnvironment('API_BASE_URL');
    if (customPublic.isNotEmpty && !customPublic.contains('smartwaste-backend-5zei.onrender.com')) {
      return customPublic.replaceAll(RegExp(r'/+$'), '');
    }

    if (useLocalBackend) {
      return apiBaseUrl;
    }

    return defaultAdminApiUrl;
  }

  static String wakeUrlFor(String baseUrl) {
    final clean = baseUrl.replaceAll(RegExp(r'/+$'), '');
    if (clean.contains('admin.smartwaste.dpdns.org')) {
      return defaultAdminWakeUrl;
    }
    return '$clean/ready';
  }
}
