import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../data/models/order_model.dart';
import '../data/models/product_model.dart';
import '../services/fcm_service.dart';
import '../services/tts_service.dart';
import 'config_provider.dart';
import 'ui_provider.dart';
import '../services/printing_service.dart';
import '../services/audio_service.dart';
import '../services/tts_service.dart';

class OrderProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Lista de items actuales en el carrito del mozo (Memoria local)
  final List<OrderItem> _currentItems = [];
  
  // Listas globales alimentadas por Firestore
  List<OrderModel> _activeOrders = [];
  List<OrderModel> _paidOrders = [];
  List<OrderModel> _cancelledOrders = [];

  StreamSubscription<QuerySnapshot>? _activeOrdersSub;
  StreamSubscription<QuerySnapshot>? _paidOrdersSub;
  StreamSubscription<QuerySnapshot>? _cancelledOrdersSub;

  // Seguimiento de comandas impresas para evitar duplicados en este dispositivo
  final Set<String> _processedKitchenIds = {};

  // Context no disponible aquí. Usaremos un flag simple habilitable desde las pantallas.
  bool _kitchenPrintingEnabled = false;

  void setKitchenPrintingEnabled(bool enabled) {
    _kitchenPrintingEnabled = enabled;
    debugPrint('🖨️ Impresión de Cocina: ${enabled ? 'HABILITADA' : 'DESHABILITADA'}');
  }

  OrderProvider() {
    _initStreams();
  }

  void _initStreams() {
    // Escuchar órdenes activas ('pending', 'preparing', 'ready', 'delivered')
    _activeOrdersSub = _firestore
        .collection('orders')
        .where('status', whereIn: ['pending', 'preparing', 'ready', 'delivered'])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _activeOrders = snapshot.docs
          .map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();


      notifyListeners();
    });

    // Escuchar órdenes pagadas ('paid')
    _paidOrdersSub = _firestore
        .collection('orders')
        .where('status', isEqualTo: 'paid')
        .orderBy('paidAt', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      _paidOrders = snapshot.docs
          .map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      notifyListeners();
    });

    // Escuchar órdenes canceladas ('cancelled')
    _cancelledOrdersSub = _firestore
        .collection('orders')
        .where('status', isEqualTo: 'cancelled')
        .orderBy('createdAt', descending: true) // Ordenamos por createdAt para evitar índice compuesto
        .limit(100)
        .snapshots()
        .listen((snapshot) {
      _cancelledOrders = snapshot.docs
          .map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _activeOrdersSub?.cancel();
    _paidOrdersSub?.cancel();
    _cancelledOrdersSub?.cancel();
    super.dispose();
  }

  List<OrderItem> get currentItems => _currentItems;
  List<OrderModel> get activeOrders => _activeOrders;
  List<OrderModel> get paidOrders => _paidOrders;
  List<OrderModel> get cancelledOrders => _cancelledOrders;

  // --- KPIs METRICS ---
  
  /// Total Revenue for today
  double get todayRevenue {
    final now = DateTime.now();
    return _paidOrders.where((order) {
      if (order.paidAt == null) return false;
      return order.paidAt!.year == now.year &&
             order.paidAt!.month == now.month &&
             order.paidAt!.day == now.day;
    }).fold(0.0, (sum, order) => sum + order.total);
  }

  /// Number of paid tickets today
  int get todayTicketsCount {
    final now = DateTime.now();
    return _paidOrders.where((order) {
      if (order.paidAt == null) return false;
      return order.paidAt!.year == now.year &&
             order.paidAt!.month == now.month &&
             order.paidAt!.day == now.day;
    }).length;
  }

  /// Average ticket value today
  double get todayAverageTicket {
    final count = todayTicketsCount;
    if (count == 0) return 0.0;
    return todayRevenue / count;
  }

  /// Total lost revenue (cancelled orders) today
  double get todayLostRevenue {
    final now = DateTime.now();
    return _cancelledOrders.where((order) {
      final date = order.cancelledAt ?? order.createdAt;
      if (date == null) return false;
      return date.year == now.year && date.month == now.month && date.day == now.day;
    }).fold(0.0, (sum, order) => sum + order.total);
  }

  /// Count of cancelled orders today
  int get todayCancelledCount {
    final now = DateTime.now();
    return _cancelledOrders.where((order) {
      final date = order.cancelledAt ?? order.createdAt;
      if (date == null) return false;
      return date.year == now.year && date.month == now.month && date.day == now.day;
    }).length;
  }

  /// Cancelled orders that were READY or PREPARING (costly cancellations)
  List<OrderModel> get todayCostlyCancellations {
    final now = DateTime.now();
    return _cancelledOrders.where((order) {
      final date = order.cancelledAt ?? order.createdAt;
      if (date == null) return false;
      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
      final wasAlreadyPrepared = order.cancelledFromStatus == 'ready' || order.cancelledFromStatus == 'preparing';
      return isToday && wasAlreadyPrepared;
    }).toList();
  }

  // --------------------

  double get subtotal {
    return _currentItems.fold(0.0, (sum, item) => sum + item.totalItemPrice);
  }

  double get total => subtotal;

  /// Añade un producto al carrito temporal del Mozo
  void addItem(ProductModel product, int quantity, {String? notes, String? variationName, double? variationPrice, String station = '1'}) {
    final String finalName = variationName != null ? '${product.name} ($variationName)' : product.name;
    final double finalPrice = variationPrice ?? product.price;

    final existingIndex = _currentItems.indexWhere(
      (item) => item.productId == product.id && item.notes == notes && item.productName == finalName
    );

    if (existingIndex >= 0) {
      final existingItem = _currentItems[existingIndex];
      final newQuantity = existingItem.quantity + quantity;
      
      _currentItems[existingIndex] = existingItem.copyWith(
        quantity: newQuantity,
        totalItemPrice: existingItem.unitPrice * newQuantity,
      );
    } else {
      _currentItems.add(
        OrderItem(
          productId: product.id,
          productName: finalName,
          quantity: quantity,
          unitPrice: finalPrice,
          totalItemPrice: finalPrice * quantity,
          notes: notes,
          station: station,
          status: 'pending',
          components: product.components,
        ),
      );
    }
    notifyListeners();
  }

  /// Actualiza las notas de un item en el carrito
  void updateItemNotes(String productId, String newNotes, {String? oldNotes}) {
    final index = _currentItems.indexWhere(
      (item) => item.productId == productId && item.notes == oldNotes
    );

    if (index >= 0) {
      final item = _currentItems[index];
      _currentItems[index] = item.copyWith(
        notes: newNotes,
      );
      notifyListeners();
    }
  }

  /// Remueve o disminuye la cantidad de un producto
  void removeItem(String productId, {String? notes, String? productName}) {
    final existingIndex = _currentItems.indexWhere(
      (item) => item.productId == productId && 
                item.notes == notes && 
                (productName == null || item.productName == productName)
    );

    if (existingIndex >= 0) {
      final existingItem = _currentItems[existingIndex];
      if (existingItem.quantity > 1) {
        final newQuantity = existingItem.quantity - 1;
        _currentItems[existingIndex] = existingItem.copyWith(
          quantity: newQuantity,
          totalItemPrice: existingItem.unitPrice * newQuantity,
        );
      } else {
        _currentItems.removeAt(existingIndex);
      }
      notifyListeners();
    }
  }

  /// Incrementa la cantidad de un producto ya existente en el carrito
  void incrementItem(String productId, {String? notes, String? productName}) {
    final existingIndex = _currentItems.indexWhere(
      (item) => item.productId == productId && 
                item.notes == notes && 
                (productName == null || item.productName == productName)
    );

    if (existingIndex >= 0) {
      final existingItem = _currentItems[existingIndex];
      final newQuantity = existingItem.quantity + 1;
      _currentItems[existingIndex] = existingItem.copyWith(
        quantity: newQuantity,
        totalItemPrice: existingItem.unitPrice * newQuantity,
      );
      notifyListeners();
    }
  }

  /// Limpia el carrito entero
  void clearCart() {
    _currentItems.clear();
    notifyListeners();
  }

  /// Envía el pedido actual a la cola de la cocina a través de Firestore
  Future<void> sendOrderToKitchen({
    required String tableId, 
    required String tableNumber, 
    required String waiterId, 
    required String waiterName, 
    String? notes,
    bool isDelivery = false,
    String? customerName,
  }) async {
    if (_currentItems.isEmpty) return;

    // Obtenemos el token de este dispositivo antes de crear la orden
    String? localToken;
    try { localToken = await FirebaseMessaging.instance.getToken(); } catch(_) {}

    // Para llevar: usamos el nombre del cliente como identificador
    final displayName = isDelivery && customerName != null && customerName.isNotEmpty
        ? customerName
        : 'Mesa $tableNumber';

    final newOrder = OrderModel(
      id: '', // Se generará por Firestore
      tableId: tableId,
      tableNumber: tableNumber,
      waiterId: waiterId, 
      waiterName: waiterName,
      status: 'ready',
      items: _currentItems.map((item) => item.copyWith(status: 'ready')).toList(),
      subtotal: subtotal,
      total: total,
      createdAt: null, // Se usará FieldValue.serverTimestamp() en toJson()
      notes: notes,
      fcmToken: localToken,
      isDelivery: isDelivery,
      customerName: isDelivery ? customerName : null,
    );

    try {
      final docRef = await _firestore.collection('orders').add(newOrder.toJson());
      clearCart();
      
      // 🖨️ Impresión de comanda (desde el Mozo)
      await PrintingService.printKitchenTicket(newOrder);

      // 🔔 Notificar a Cocina que hay un nuevo pedido
      await FcmService.notifyNewOrder(
        tableNumber: displayName, // Usa nombre o "Mesa X"
        waiterName: waiterName,
        itemCount: newOrder.items.length,
        orderId: docRef.id,
        excludeToken: localToken,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Avanza el estado de items específicos de una estación
  Future<void> advanceStationStatus(String orderId, String station) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (!doc.exists) return;

      final order = OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      final isDelivery = order.isDelivery;
      
      // Actualizar solo los items de la estación actual
      final updatedItems = order.items.map((item) {
        if (item.station == station) {
          return item.copyWith(status: 'ready');
        }
        return item;
      }).toList();

      final allReady = updatedItems.every((i) => i.status == 'ready');
      String nextStatus = order.status;

      // Si todo está listo, avanzamos el estado global
      if (allReady) {
        if (order.status == 'pending' || order.status == 'preparing') {
          nextStatus = 'ready';
        }
      } else {
        // Si no todo está listo pero una estación terminó, nos aseguramos que esté en 'preparing'
        if (order.status == 'pending') {
          nextStatus = 'preparing';
        }
      }

      await _firestore.collection('orders').doc(orderId).update({
        'items': updatedItems.map((e) => e.toJson()).toList(),
        'status': nextStatus,
        if (allReady && nextStatus == 'ready')
          'completedAt': FieldValue.serverTimestamp(),
      });

      // 🔔 Notificar si el pedido completo cambió a READY
      if (allReady && nextStatus == 'ready') {
        final displayName = isDelivery && order.customerName != null && order.customerName!.isNotEmpty
            ? order.customerName!
            : 'mesa ${order.tableNumber}';

        String? localToken;
        try { localToken = await FirebaseMessaging.instance.getToken(); } catch(_) {}

        TtsService.speak('Pedido listo para $displayName');
        
        await FcmService.notifyOrderReady(
          tableNumber: displayName,
          orderId: orderId,
          isDelivery: isDelivery,
          creatorToken: order.fcmToken,
          excludeToken: localToken,
        );
      } else {
        // Voz local para confirmar avance de estación
        TtsService.speak('Items de estación $station listos');
      }

    } catch (e) {
      debugPrint("Error avanzando estación: $e");
      rethrow;
    }
  }

  /// Actualiza el estado de una orden en la cocina (Legacy/Global)
  Future<void> advanceOrderStatus(String orderId) async {
    // Redirigir a marcar todas las estaciones como listas si se llama globalmente
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (!doc.exists) return;
      final order = OrderModel.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      
      // Marcar TODOS los items como listos
      final updatedItems = order.items.map((item) => item.copyWith(status: 'ready')).toList();
      
      final nextStatus = order.isDelivery ? 'waiting_payment' : 'ready';

      await _firestore.collection('orders').doc(orderId).update({
        'items': updatedItems.map((e) => e.toJson()).toList(),
        'status': nextStatus,
        'completedAt': FieldValue.serverTimestamp(),
      });
      
      // Notificar... (mismo bloque que FcmService.notifyOrderReady)
        } catch(e) { /*...*/ }
  }

  /// Confirma el pago de un pedido y lo mueve al historial
  Future<void> confirmPayment(
    String orderId, 
    String paymentMethod, {
    String? customerDocument,
    String? documentType,
    String? documentNumber,
    String? hash,
    String? qrData,
  }) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'paid',
        'paymentMethod': paymentMethod,
        'paidAt': FieldValue.serverTimestamp(),
        if (customerDocument != null) 'customerDocument': customerDocument,
        if (documentType != null) 'documentType': documentType,
        if (documentNumber != null) 'documentNumber': documentNumber,
        if (hash != null) 'hash': hash,
        if (qrData != null) 'qrData': qrData,
      });
    } catch (e) {
      debugPrint("Error confirmando pago: $e");
      rethrow;
    }
  }

  /// Anula un pedido activo bajo autorización (Supervisor)
  ///
  /// - Si estaba PENDIENTE → se notifica a Cocina y se elimina de Firestore (sin reporte)
  /// - Si estaba EN PREPARACIÓN o LISTO → se notifica y se marca como 'cancelled' (aparece en reportes)
  Future<void> cancelOrder(String orderId) async {
     try {
         final doc = await _firestore.collection('orders').doc(orderId).get();
         if (!doc.exists) return;
         final tableNumber = doc.data()?['tableNumber'] as String? ?? '?';
         final previousStatus = doc.data()?['status'] as String? ?? 'pending';

         // 🔔 Siempre notificamos a Cocina, independientemente del estado
         await FcmService.notifyOrderCancelled(
           tableNumber: tableNumber,
           orderId: orderId,
         );

         if (previousStatus == 'pending') {
           // ── Pendiente: eliminar directamente, no registrar en reportes ──
           await _firestore.collection('orders').doc(orderId).delete();
           debugPrint('📋 Pedido $orderId eliminado (era pendiente, sin reporte).');
         } else {
           // ── Preparando / Listo: marcar como cancelado para reportes ──
           await _firestore.collection('orders').doc(orderId).update({
               'status': 'cancelled',
               'cancelledAt': FieldValue.serverTimestamp(),
               'cancelledFromStatus': previousStatus,
           });
           debugPrint('❌ Pedido $orderId cancelado (era $previousStatus, guardado en reportes).');
         }
    } catch(e) {
         debugPrint("Error anulando orden: $e");
         rethrow;
     }
  }

  /// Devuelve la lista plana de items preparados HOY en la estación indicada.
  /// Ideal para el Historial de la Cocina.
  List<OrderItem> getTodayReadyItemsForStation(String station) {
    final now = DateTime.now();
    final List<OrderItem> readyItems = [];

    // Buscamos en las órdenes activas, pagadas y canceladas
    final allOrders = [..._activeOrders, ..._paidOrders, ..._cancelledOrders];

    for (var order in allOrders) {
      // Necesitamos una fecha basándonos en completedAt, paidAt, o createdAt para aproximar si es de hoy
      // La mejor métrica para el cocinero es 'completedAt', pero en su defecto usamos createdAt
      final date = order.completedAt ?? order.paidAt ?? order.createdAt;
      
      if (date != null && 
          date.year == now.year && 
          date.month == now.month && 
          date.day == now.day) {
        
        for (var item in order.items) {
          if (item.station == station && item.status == 'ready') {
            readyItems.add(item);
          }
        }
      }
    }

    return readyItems;
  }
}

