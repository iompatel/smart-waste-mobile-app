import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  AppStorage._(this._prefs);

  static Future<AppStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppStorage._(prefs);
  }

  final SharedPreferences _prefs;

  static const sessionTokenKey = 'swms_token';
  static const sessionUserKey = 'swms_user';
  static const themeKey = 'swms_theme';
  static const notificationsEnabledKey = 'swms_notifications_enabled';

  String? getToken() => _prefs.getString(sessionTokenKey);
  Future<void> setToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _prefs.remove(sessionTokenKey);
      return;
    }
    await _prefs.setString(sessionTokenKey, token);
  }

  String? getUserJson() => _prefs.getString(sessionUserKey);
  Future<void> setUserJson(String? userJson) async {
    if (userJson == null || userJson.isEmpty) {
      await _prefs.remove(sessionUserKey);
      return;
    }
    await _prefs.setString(sessionUserKey, userJson);
  }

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

  Future<void> clearAll() async {
    await _prefs.remove(sessionTokenKey);
    await _prefs.remove(sessionUserKey);
    // Keep theme preference.
  }
}
