import 'package:flutter/material.dart';

import '../core/storage/app_storage.dart';

class ThemeController extends ChangeNotifier {
  ThemeController({required AppStorage storage}) : _storage = storage;

  final AppStorage _storage;

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<void> restore() async {
    _mode = _storage.getThemeMode() ?? ThemeMode.system;
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) {
      return;
    }
    _mode = mode;
    await _storage.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> toggle() async {
    await setMode(_mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}

