import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  // Mapa para guardar el modo de cada rol: 'admin', 'waiter', 'kitchen', 'cashier'
  final Map<String, ThemeMode> _roleThemes = {
    'admin': ThemeMode.light,
    'waiter': ThemeMode.dark,
    'kitchen': ThemeMode.dark,
    'cashier': ThemeMode.dark,
  };

  ThemeMode getThemeMode(String role) {
    if (role == 'waiter' || role == 'cashier' || role == 'kitchen') return ThemeMode.dark;
    return _roleThemes[role] ?? ThemeMode.light;
  }

  bool isDarkMode(String role) => getThemeMode(role) == ThemeMode.dark;

  ThemeProvider() {
    _loadThemes();
  }

  void toggleTheme(String role, bool isOn) {
    if (role == 'waiter' || role == 'cashier' || role == 'kitchen') return;
    _roleThemes[role] = isOn ? ThemeMode.dark : ThemeMode.light;
    _saveTheme(role, isOn);
    notifyListeners();
  }

  Future<void> _loadThemes() async {
    final prefs = await SharedPreferences.getInstance();
    for (String role in _roleThemes.keys) {
      final isDark = prefs.getBool('isDarkMode_$role') ?? false;
      _roleThemes[role] = isDark ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> _saveTheme(String role, bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode_$role', isDark);
  }
}
