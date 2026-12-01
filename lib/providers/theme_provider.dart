import 'package:flutter/material.dart';
import 'package:dompetku/data/local/preferences_service.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider({PreferencesService? prefsService})
      : _prefsService = prefsService ?? PreferencesService();

  final PreferencesService _prefsService;
  String _themeModeKey = 'SYSTEM';

  String get themeModeKey => _themeModeKey;

  ThemeMode get themeMode {
    switch (_themeModeKey) {
      case 'LIGHT':
        return ThemeMode.light;
      case 'DARK':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> loadTheme() async {
    _themeModeKey = await _prefsService.getThemeMode();
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    _themeModeKey = mode;
    notifyListeners();
    await _prefsService.setThemeMode(mode);
  }
}
