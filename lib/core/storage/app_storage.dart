import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent local preferences, tokens, and session state wrapper.
class AppStorage {
  AppStorage._(this._prefs);

  static Future<AppStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppStorage._(prefs);
  }

  final SharedPreferences _prefs;

  static const sessionTokenKey = 'swms_token';
  static const adminCsrfKey = 'swms_admin_csrf';
  static const adminCookieKey = 'swms_admin_cookie';
  static const adminGateAuthKey = 'swms_admin_gate_basic';
  static const sessionUserKey = 'swms_user';
  static const themeKey = 'swms_theme';
  static const notificationsEnabledKey = 'swms_notifications_enabled';
  static const apiBaseOverrideKey = 'swms_api_base_override';
  static const adminApiBaseOverrideKey = 'swms_admin_api_base_override';
  static const workerDutyKey = 'swms_worker_duty_online';

  String? getToken() => _prefs.getString(sessionTokenKey);
  Future<void> setToken(String? token) => _setStringOrRemove(sessionTokenKey, token);

  String? getAdminCsrf() => _prefs.getString(adminCsrfKey);
  Future<void> setAdminCsrf(String? csrf) => _setStringOrRemove(adminCsrfKey, csrf);

  String? getAdminCookie() => _prefs.getString(adminCookieKey);
  Future<void> setAdminCookie(String? cookie) => _setStringOrRemove(adminCookieKey, cookie);

  String? getAdminGatewayAuth() => _prefs.getString(adminGateAuthKey);
  Future<void> setAdminGatewayAuth(String? basicHeader) =>
      _setStringOrRemove(adminGateAuthKey, basicHeader);

  String? getUserJson() => _prefs.getString(sessionUserKey);
  Future<void> setUserJson(String? userJson) => _setStringOrRemove(sessionUserKey, userJson);

  String? getApiBaseOverride() => _prefs.getString(apiBaseOverrideKey);
  Future<void> setApiBaseOverride(String? url) => _setStringOrRemove(apiBaseOverrideKey, url);

  String? getAdminApiBaseOverride() => _prefs.getString(adminApiBaseOverrideKey);
  Future<void> setAdminApiBaseOverride(String? url) =>
      _setStringOrRemove(adminApiBaseOverrideKey, url);

  bool getWorkerDutyOnline() => _prefs.getBool(workerDutyKey) ?? false;
  Future<void> setWorkerDutyOnline(bool online) => _prefs.setBool(workerDutyKey, online);

  ThemeMode? getThemeMode() {
    final raw = _prefs.getString(themeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(themeKey, raw);
  }

  bool getNotificationsEnabled() {
    return _prefs.getBool(notificationsEnabledKey) ?? true;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs.setBool(notificationsEnabledKey, enabled);
  }

  Future<void> clearAuthOnly() async {
    await _prefs.remove(sessionTokenKey);
    await _prefs.remove(adminCsrfKey);
    await _prefs.remove(adminCookieKey);
    await _prefs.remove(adminGateAuthKey);
    await _prefs.remove(sessionUserKey);
    await _prefs.remove(workerDutyKey);
  }

  Future<void> clearAll() => clearAuthOnly();

  Future<void> _setStringOrRemove(String key, String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs.remove(key);
      return;
    }
    await _prefs.setString(key, value);
  }
}
