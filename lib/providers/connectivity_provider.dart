import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../services/audio_service.dart';

class ConnectivityProvider extends ChangeNotifier {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  
  bool _isOnline = true;
  bool get isOnline => _isOnline;
  
  bool _hasInitialCheck = false;
  bool get hasInitialCheck => _hasInitialCheck;

  ConnectivityProvider() {
    _init();
  }

  Future<void> _init() async {
    // Initial check
    final List<ConnectivityResult> result = await _connectivity.checkConnectivity();
    _updateStatus(result);
    _hasInitialCheck = true;
    notifyListeners();

    // Listen to changes
    _subscription = _connectivity.onConnectivityChanged.listen(_updateStatus);
  }

  void _updateStatus(List<ConnectivityResult> results) {
    // connectivity_plus 6.x returns a List. If it contains 'none', it's offline.
    // If it contains wifi, mobile, ethernet, etc., it's online.
    final bool newStatus = !results.contains(ConnectivityResult.none);
    
    if (_hasInitialCheck && _isOnline != newStatus) {
      if (newStatus) {
        AudioService.onlineAlert();
      } else {
        AudioService.offlineAlert();
      }
    }

    _isOnline = newStatus;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
