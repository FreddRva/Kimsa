import 'package:flutter/material.dart';

class UIProvider extends ChangeNotifier {
  String _currentScreen = 'login'; // 'login', 'waiter', 'cashier', 'kitchen', 'admin'

  String get currentScreen => _currentScreen;

  void setScreen(String screen) {
    if (_currentScreen != screen) {
      _currentScreen = screen;
      debugPrint('📱 Pantalla Activa: $screen');
      notifyListeners();
    }
  }
}
