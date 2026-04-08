import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../data/models/order_model.dart';
import '../data/models/product_model.dart';
import '../services/fcm_service.dart';
import '../services/printing_service.dart';

class OrderProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<OrderItem> _currentItems = [];
  List<OrderModel> _activeOrders = [];
  List<OrderModel> _paidOrders = [];
  List<OrderModel> _cancelledOrders = [];

  StreamSubscription<QuerySnapshot>? _activeOrdersSub;
  StreamSubscription<QuerySnapshot>? _paidOrdersSub;
  StreamSubscription<QuerySnapshot>? _cancelledOrdersSub;
  Timer? _pollingTimer; // 🕒 Timer para Windows

  final Set<String> _processedKitchenIds = {};
  bool _kitchenPrintingEnabled = false;

  void setKitchenPrintingEnabled(bool enabled) {
    _kitchenPrintingEnabled = enabled;
    debugPrint('🖨️ Impresión de Cocina: ${enabled ? 'HABILITADA' : 'DESHABILITADA'}');
  }

  OrderProvider() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        debugPrint('OrderProvider: 🔑 Usuario detectado, iniciando streams/polling.');
        _initStreams();
      } else {
        debugPrint('OrderProvider: 🚪 Sesión cerrada, cancelando conexiones.');
        _disposeStreams();
      }
    });
  }

  void _disposeStreams() {
    _activeOrdersSub?.cancel();
    _paidOrdersSub?.cancel();
    _cancelledOrdersSub?.cancel();
    _pollingTimer?.cancel();
    _activeOrdersSub = null;
    _paidOrdersSub = null;
    _cancelledOrdersSub = null;
    _pollingTimer = null;
  }

  void _initStreams() {
    _disposeStreams();

    if (defaultTargetPlatform == TargetPlatform.windows) {
      debugPrint('OrderProvider: 🛡️ MODO ESTABLE WINDOWS (Polling activo cada 6s)');
      _pollingTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
        _pollAllOrders();
      });
      _pollAllOrders(); // Ejecución inmediata
    } else {
      debugPrint('OrderProvider: 🔄 Conectando listeners de Firestore (Tiempo Real)');
      _activeOrdersSub = _firestore.collection('orders')
          .where('status', whereIn: ['pending', 'ready', 'delivered'])
          .snapshots().listen((snap) => _updateActiveOrders(snap.docs));

      _paidOrdersSub = _firestore.collection('orders')
          .where('status', isEqualTo: 'paid')
          .snapshots().listen((snap) => _updatePaidOrders(snap.docs));

      _cancelledOrdersSub = _firestore.collection('orders')
          .where('status', isEqualTo: 'cancelled')
          .snapshots().listen((snap) => _updateCancelledOrders(snap.docs));
    }
  }

  /// 🕒 POLLEO PARA WINDOWS: Evita los crasheos de hilos nativos
  Future<void> _pollAllOrders() async {
    try {
      // 🛡️ Restauramos a consulta simple para asegurar que se vean los pedidos hoy
      // (Para usar filtros de tiempo se requiere crear índices compuestos en Firebase)
      final active = await _firestore.collection('orders')
          .where('status', whereIn: ['pending', 'ready', 'delivered']).get();
      _updateActiveOrders(active.docs);
      
      final paid = await _firestore.collection('orders')
          .where('status', isEqualTo: 'paid').get();
      _updatePaidOrders(paid.docs);
      
      final cancelled = await _firestore.collection('orders')
          .where('status', isEqualTo: 'cancelled').get();
      _updateCancelledOrders(cancelled.docs);
    } catch (e) {
      debugPrint('Error en Polling OrderProvider: $e');
    }
  }

  void _updateActiveOrders(List<QueryDocumentSnapshot> docs) {
    final list = docs.map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList();
    list.sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
    _activeOrders = list;
    notifyListeners();
  }

  void _updatePaidOrders(List<QueryDocumentSnapshot> docs) {
    final list = docs.map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList();
    list.sort((a, b) => (b.paidAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.paidAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
    _paidOrders = list;
    notifyListeners();
  }

  void _updateCancelledOrders(List<QueryDocumentSnapshot> docs) {
    final list = docs.map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList();
    list.sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
    _cancelledOrders = list;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposeStreams();
    super.dispose();
  }

  // Getters
  List<OrderItem> get currentItems => _currentItems;
  List<OrderModel> get activeOrders => _activeOrders;
  List<OrderModel> get paidOrders => _paidOrders;
  List<OrderModel> get cancelledOrders => _cancelledOrders;

  // Calculos de KPI (Mantener igual)
  double get todayRevenue {
    final now = DateTime.now();
    return _paidOrders.where((order) {
      if (order.paidAt == null) return false;
      return order.paidAt!.year == now.year && order.paidAt!.month == now.month && order.paidAt!.day == now.day;
    }).fold(0.0, (sum, order) => sum + order.total);
  }

  int get todayTicketsCount {
    final now = DateTime.now();
    return _paidOrders.where((order) {
      if (order.paidAt == null) return false;
      return order.paidAt!.year == now.year && order.paidAt!.month == now.month && order.paidAt!.day == now.day;
    }).length;
  }

  double get todayAverageTicket => todayTicketsCount == 0 ? 0.0 : todayRevenue / todayTicketsCount;

  double get todayLostRevenue {
    final now = DateTime.now();
    return _cancelledOrders.where((order) {
      final date = order.cancelledAt ?? order.createdAt;
      if (date == null) return false;
      return date.year == now.year && date.month == now.month && date.day == now.day;
    }).fold(0.0, (sum, order) => sum + order.total);
  }

  int get todayCancelledCount {
    final now = DateTime.now();
    return _cancelledOrders.where((order) {
      final date = order.cancelledAt ?? order.createdAt;
      if (date == null) return false;
      return date.year == now.year && date.month == now.month && date.day == now.day;
    }).length;
  }

  double get subtotal => _currentItems.fold(0.0, (sum, item) => sum + item.totalItemPrice);
  double get total => subtotal;

  // Gestión de Carrito (Mantener igual)
  void addItem(ProductModel product, int quantity, {String? notes, String? variationName, double? variationPrice, String station = '1'}) {
    final String finalName = variationName != null ? '${product.name} ($variationName)' : product.name;
    final double finalPrice = variationPrice ?? product.price;

    final existingIndex = _currentItems.indexWhere((item) => item.productId == product.id && item.notes == notes && item.productName == finalName);

    if (existingIndex >= 0) {
      final existingItem = _currentItems[existingIndex];
      final newQuantity = existingItem.quantity + quantity;
      _currentItems[existingIndex] = existingItem.copyWith(quantity: newQuantity, totalItemPrice: existingItem.unitPrice * newQuantity);
    } else {
      _currentItems.add(OrderItem(
        productId: product.id, productName: finalName, quantity: quantity, unitPrice: finalPrice,
        totalItemPrice: finalPrice * quantity, notes: notes, station: station, status: 'pending', components: product.components,
      ));
    }
    notifyListeners();
  }

  void updateItemNotes(String productId, String newNotes, {String? oldNotes}) {
    final index = _currentItems.indexWhere((item) => item.productId == productId && item.notes == oldNotes);
    if (index >= 0) {
      _currentItems[index] = _currentItems[index].copyWith(notes: newNotes);
      notifyListeners();
    }
  }

  void removeItem(String productId, {String? notes, String? productName}) {
    final existingIndex = _currentItems.indexWhere((item) => item.productId == productId && item.notes == notes && (productName == null || item.productName == productName));
    if (existingIndex >= 0) {
      if (_currentItems[existingIndex].quantity > 1) {
        final newQty = _currentItems[existingIndex].quantity - 1;
        _currentItems[existingIndex] = _currentItems[existingIndex].copyWith(quantity: newQty, totalItemPrice: _currentItems[existingIndex].unitPrice * newQty);
      } else {
        _currentItems.removeAt(existingIndex);
      }
      notifyListeners();
    }
  }

  void incrementItem(String productId, {String? notes, String? productName}) {
    final idx = _currentItems.indexWhere((item) => item.productId == productId && item.notes == notes && (productName == null || item.productName == productName));
    if (idx >= 0) {
      final newQty = _currentItems[idx].quantity + 1;
      _currentItems[idx] = _currentItems[idx].copyWith(quantity: newQty, totalItemPrice: _currentItems[idx].unitPrice * newQty);
      notifyListeners();
    }
  }

  void clearCart() { _currentItems.clear(); notifyListeners(); }

  Future<void> sendOrderToKitchen({
    required String tableId, required String tableNumber, required String waiterId, required String waiterName, 
    String? notes, bool isDelivery = false, String? customerName,
  }) async {
    if (_currentItems.isEmpty) return;
    String? localToken;
    try { localToken = await FirebaseMessaging.instance.getToken(); } catch(_) {}

    final displayName = isDelivery && customerName != null && customerName.isNotEmpty ? customerName : 'Mesa $tableNumber';

    final newOrder = OrderModel(
      id: '', tableId: tableId, tableNumber: tableNumber, waiterId: waiterId, waiterName: waiterName, status: 'pending',
      items: _currentItems.map((item) => item.copyWith(status: 'pending')).toList(),
      subtotal: subtotal, total: total, createdAt: null, notes: notes, fcmToken: localToken, isDelivery: isDelivery, customerName: isDelivery ? customerName : null,
    );

    try {
      final docRef = await _firestore.collection('orders').add(newOrder.toJson());
      clearCart();
      await PrintingService.printKitchenTicket(newOrder);
      await FcmService.notifyNewOrder(tableNumber: displayName, waiterName: waiterName, itemCount: newOrder.items.length, orderId: docRef.id, excludeToken: localToken);
    } catch (e) { rethrow; }
  }

  Future<void> confirmPayment(String orderId, String paymentMethod, {String? customerDocument, String? documentType, String? documentNumber, String? hash, String? qrData}) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'paid', 'paymentMethod': paymentMethod, 'paidAt': FieldValue.serverTimestamp(),
        if (customerDocument != null) 'customerDocument': customerDocument,
        if (documentType != null) 'documentType': documentType,
        if (documentNumber != null) 'documentNumber': documentNumber,
        if (hash != null) 'hash': hash,
        if (qrData != null) 'qrData': qrData,
      });
    } catch (e) { rethrow; }
  }

  Future<void> cancelOrder(String orderId, String reason) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (!doc.exists) return;
      final order = OrderModel.fromJson(doc.data()!, doc.id);
      await PrintingService.printCancellationTicket(order);
      await FcmService.notifyOrderCancelled(tableNumber: order.tableNumber, orderId: orderId);
      await _firestore.collection('orders').doc(orderId).update({'status': 'cancelled', 'cancelledAt': FieldValue.serverTimestamp(), 'cancelledFromStatus': order.status, 'cancelReason': reason});
    } catch(e) { rethrow; }
  }
}
