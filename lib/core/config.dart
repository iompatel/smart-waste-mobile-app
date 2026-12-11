import 'package:flutter/foundation.dart';

/// Environment and backend endpoint configuration matching SmartWasteWebPortal.
///
/// Endpoints are fixed at build time; there is no runtime override or offline backend.
class AppConfig {
  static const String defaultProductionApiUrl = 'https://smartwaste-backend-5zei.onrender.com/api';
  static const String defaultAdminApiUrl = 'https://admin.smartwaste.dpdns.org/api';
  static const String defaultAdminWakeUrl = 'https://smartwaste-admin-backend.onrender.com/api/ready';

  /// Public and Worker API base URL.
  static String get apiBaseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isEmpty) return defaultProductionApiUrl;
    return resolveHttpsUrl(defined, defaultProductionApiUrl);
  }

  /// Private Admin API base URL.
  static String get adminApiBaseUrl {
    const defined = String.fromEnvironment('ADMIN_API_BASE_URL');
    if (defined.isNotEmpty) {
      return resolveHttpsUrl(defined, defaultAdminApiUrl);
    }

    // A custom combined backend also serves the admin routes.
    const publicBase = String.fromEnvironment('API_BASE_URL');
    if (publicBase.isNotEmpty &&
        !publicBase.contains('smartwaste-backend-5zei.onrender.com')) {
      return resolveHttpsUrl(publicBase, defaultAdminApiUrl);
    }

    return defaultAdminApiUrl;
  }

  /// Trims trailing slashes and rejects non-HTTPS endpoints outside debug builds.
  static String resolveHttpsUrl(String raw, String fallback) {
    final clean = raw.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(clean);
    if (uri == null || uri.host.isEmpty) return fallback;
    if (uri.scheme == 'https' || (kDebugMode && uri.scheme == 'http')) return clean;
    return fallback;
  }

  static String wakeUrlFor(String baseUrl) {
    final clean = baseUrl.replaceAll(RegExp(r'/+$'), '');
    if (clean.contains('admin.smartwaste.dpdns.org')) {
      return defaultAdminWakeUrl;
    }
    return '$clean/ready';
  }
}
