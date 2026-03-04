import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/table_model.dart';

class TableProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<TableModel> _tables = [];
  bool _isLoading = false;

  List<TableModel> get tables => _tables;
  bool get isLoading => _isLoading;

  TableProvider() {
    _listenToTables();
  }

  // Listener en tiempo real desde Firestore
  void _listenToTables() {
    _isLoading = true;
    notifyListeners();

    _firestore.collection('tables').orderBy('tableNumber').snapshots().listen((snapshot) {
      _tables = snapshot.docs.map((doc) => TableModel.fromJson(doc.data(), doc.id)).toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error al escuchar mesas: $error');
      _isLoading = false;
      notifyListeners();
    });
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
