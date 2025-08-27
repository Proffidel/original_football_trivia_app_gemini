// lib/providers/theme_provider.dart
import 'package:flutter/material.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system; // Default to system theme
  FlexScheme _selectedFlexScheme = FlexScheme.material; // Default color scheme
  final SharedPreferences _prefs;

  ThemeProvider(this._prefs);

  ThemeMode get themeMode => _themeMode;
  FlexScheme get selectedFlexScheme => _selectedFlexScheme;

  // Load theme settings from SharedPreferences
  void loadThemeSettings() {
    final String? themeModeString = _prefs.getString('themeMode');
    if (themeModeString != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (e) => e.toString() == 'ThemeMode.$themeModeString',
        orElse: () => ThemeMode.system,
      );
    }

    final String? flexSchemeString = _prefs.getString('flexScheme');
    if (flexSchemeString != null) {
      _selectedFlexScheme = FlexScheme.values.firstWhere(
        (e) => e.toString() == 'FlexScheme.$flexSchemeString',
        orElse: () => FlexScheme.material,
      );
    }
    notifyListeners();
  }

  // Toggle dark mode (overrides system default if enabled)
  Future<void> toggleTheme(bool isDarkMode) async {
    _themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;
    await _prefs.setString('themeMode', _themeMode.name);
    notifyListeners();
  }

  // Set theme mode (system, light, dark)
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setString('themeMode', _themeMode.name);
    notifyListeners();
  }

  // Set the selected FlexColorScheme
  Future<void> setSelectedFlexScheme(FlexScheme scheme) async {
    _selectedFlexScheme = scheme;
    await _prefs.setString('flexScheme', _selectedFlexScheme.name);
    notifyListeners();
  }
}
