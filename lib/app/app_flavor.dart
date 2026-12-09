/// Separates the 3 dedicated Android apps while sharing the exact same WebPortal, MongoDB, and Firebase backend.
enum AppFlavor {
  citizen,
  worker,
  admin,
}

class AppFlavorConfig {
  const AppFlavorConfig._();

  static AppFlavor _current = AppFlavor.citizen;

  static AppFlavor get current => _current;

  static void setCurrent(AppFlavor flavor) {
    _current = flavor;
  }

  static bool get isCitizen => _current == AppFlavor.citizen;
  static bool get isWorker => _current == AppFlavor.worker;
  static bool get isAdmin => _current == AppFlavor.admin;

  static String get appTitle => switch (_current) {
        AppFlavor.citizen => 'SmartWaste Citizen',
        AppFlavor.worker => 'SmartWaste Worker',
        AppFlavor.admin => 'SmartWaste Admin',
      };

  static String get shortBrandTitle => switch (_current) {
        AppFlavor.citizen => 'SmartWaste',
        AppFlavor.worker => 'SmartWaste Worker',
        AppFlavor.admin => 'SmartWaste Admin',
      };

  static String get portalBadge => switch (_current) {
        AppFlavor.citizen => 'CITIZEN PORTAL',
        AppFlavor.worker => 'FIELD OPERATIONS',
        AppFlavor.admin => 'CITY COMMAND',
      };

  static String get splashTagline => switch (_current) {
        AppFlavor.citizen => 'Cleaner neighborhoods · Verified pickups',
        AppFlavor.worker => 'Live dispatch · Route navigation · OTP handover',
        AppFlavor.admin => 'Live fleet radar · SLA oversight · Municipal control',
      };

  static String get splashStatusMessage => switch (_current) {
        AppFlavor.citizen => 'Syncing your Citizen portal, Firebase & dispatch...',
        AppFlavor.worker => 'Connecting Field Cockpit, GPS telemetry & queue...',
        AppFlavor.admin => 'Synchronizing City Command, fleet map & registers...',
      };

  static String get logoAssetPath => switch (_current) {
        AppFlavor.citizen => 'assets/logos/citizen_logo.png',
        AppFlavor.worker => 'assets/logos/worker_logo.png',
        AppFlavor.admin => 'assets/logos/admin_logo.png',
      };

  static String get packageId => switch (_current) {
        AppFlavor.citizen => 'com.example.smart_waste_mobile',
        AppFlavor.worker => 'com.example.smart_waste_worker',
        AppFlavor.admin => 'com.example.smart_waste_admin',
      };

  static String get expectedRole => switch (_current) {
        AppFlavor.citizen => 'user',
        AppFlavor.worker => 'worker',
        AppFlavor.admin => 'admin',
      };

  static String get defaultHomeRoute =>
      _current == AppFlavor.admin ? '/admin-panel' : '/dashboard';
}
