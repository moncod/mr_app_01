import 'package:flutter/material.dart';
import '../services/hive_service.dart';

/// Manages the app's theme (light/dark) with Hive persistence.
class ThemeController extends ChangeNotifier {
  static const String _isDarkModeKey = 'is_dark_mode';

  bool _isDarkMode = false;

  bool get isDarkMode => _isDarkMode;

  ThemeController() {
    _isDarkMode = HiveService.settingsBox.get(
      _isDarkModeKey,
      defaultValue: false,
    ) as bool;
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await HiveService.settingsBox.put(_isDarkModeKey, _isDarkMode);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    await HiveService.settingsBox.put(_isDarkModeKey, _isDarkMode);
    notifyListeners();
  }
}
