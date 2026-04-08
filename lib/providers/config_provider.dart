import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ConfigProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic> _config = {};
  bool _isLoading = false;

  Map<String, dynamic> get config => _config;
  bool get isLoading => _isLoading;

  ConfigProvider() {
    _fetchConfig();
  }

  Future<void> _fetchConfig() async {
    _isLoading = true;
    notifyListeners();
    try {
      final doc = await _firestore.collection('settings').doc('business_info').get();
      if (doc.exists) {
        _config = doc.data() ?? {};
      } else {
        _config = {
          'businessName': 'Kimsa Pizza & Pasta',
          'address': 'Ciudad, País',
          'phone': '999 999 999',
          'currency': 'S/',
          'kitchenRules': [
            {'keyword': 'alita', 'station': '1'},
            {'keyword': 'pizza', 'station': '1'},
            {'keyword': 'hambu', 'station': '2'},
            {'keyword': 'papa', 'station': '2'},
            {'keyword': 'piqueo', 'station': '2'},
          ],
          'terminalPrinterMode': 'wifi', // wifi or bluetooth
          'terminalIp': '192.168.1.100',
          'terminalBluetoothId': 'CULQI_PRINTER',
          'enableInvoicing': false, // Toggle para SUNAT
          'invoicingApiUrl': '', 
          'invoicingToken': '', 
        };
      }
    } catch (e) {
      debugPrint('Error fetching config: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateConfig(Map<String, dynamic> newConfig) async {
    try {
      await _firestore.collection('settings').doc('business_info').set(newConfig, SetOptions(merge: true));
      _config = {..._config, ...newConfig};
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating config: $e');
      rethrow;
    }
  }
}
