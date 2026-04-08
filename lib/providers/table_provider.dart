import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/table_model.dart';

class TableProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<TableModel> _tables = [];
  bool _isLoading = false;

  List<TableModel> get tables => _tables;
  bool get isLoading => _isLoading;

  StreamSubscription<QuerySnapshot>? _tablesSub;
  Timer? _pollingTimer;

  TableProvider() {
    _initProvider();
  }

  void _initProvider() {
    _isLoading = true;
    notifyListeners();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      debugPrint('TableProvider: 🔄 Tiempo Real activo (Android/Web)');
      _tablesSub = _firestore.collection('tables').snapshots().listen((snapshot) {
        _updateTablesFromDocs(snapshot.docs);
      }, onError: (error) {
        debugPrint('Error al escuchar mesas: $error');
        _isLoading = false;
        notifyListeners();
      });
    } else {
      debugPrint('TableProvider: 🛡️ Modo ESTABLE (Polling 20s)');
      _pollingTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
        _pollTables();
      });
      _pollTables();
    }
  }

  Future<void> _pollTables() async {
    try {
      final snapshot = await _firestore.collection('tables').get();
      _updateTablesFromDocs(snapshot.docs);
    } catch (e) {
      debugPrint('Error Polling Mesas: $e');
    }
  }

  void _updateTablesFromDocs(List<QueryDocumentSnapshot> docs) {
    final list = docs.map((doc) => TableModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList();
    
    // Ordenar localmente por número
    list.sort((a, b) {
      final numA = int.tryParse(a.tableNumber) ?? 0;
      final numB = int.tryParse(b.tableNumber) ?? 0;
      return numA.compareTo(numB);
    });

    _tables = list;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _tablesSub?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  // Agregar mesa
  Future<void> addTable(TableModel table) async {
    try {
      await _firestore.collection('tables').add(table.toJson());
    } catch (e) {
      debugPrint('Error agregando mesa: $e');
      rethrow;
    }
  }

  // Actualizar mesa completa
  Future<void> updateTable(TableModel table) async {
    try {
      await _firestore.collection('tables').doc(table.id).update(table.toJson());
    } catch (e) {
      debugPrint('Error actualizando mesa: $e');
      rethrow;
    }
  }

  // Eliminar mesa
  Future<void> deleteTable(String id) async {
    try {
      await _firestore.collection('tables').doc(id).delete();
    } catch (e) {
      debugPrint('Error eliminando mesa: $e');
      rethrow;
    }
  }

  // Actualizar estado de una mesa
  Future<void> updateTableStatus(String tableId, String status, {String? orderId}) async {
    try {
      await _firestore.collection('tables').doc(tableId).update({
        'status': status,
        'currentOrderId': orderId,
      });
    } catch (e) {
      debugPrint('Error actualizando estado de mesa: $e');
      rethrow;
    }
  }
}
