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
    return defined.replaceAll(RegExp(r'/+$'), '');
  }

  /// Private Admin API base URL.
  static String get adminApiBaseUrl {
    const defined = String.fromEnvironment('ADMIN_API_BASE_URL');
    if (defined.isNotEmpty) {
      return defined.replaceAll(RegExp(r'/+$'), '');
    }

    // A custom combined backend also serves the admin routes.
    const publicBase = String.fromEnvironment('API_BASE_URL');
    if (publicBase.isNotEmpty &&
        !publicBase.contains('smartwaste-backend-5zei.onrender.com')) {
      return publicBase.replaceAll(RegExp(r'/+$'), '');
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
