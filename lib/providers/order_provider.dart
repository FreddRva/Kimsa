import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../data/models/order_model.dart';
import '../data/models/product_model.dart';
import '../services/fcm_service.dart';
import '../services/tts_service.dart';
import '../services/printing_service.dart';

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

  OrderProvider() {
    _initStreams();
  }

  void _initStreams() {
    // Escuchar órdenes activas ('pending', 'preparing', 'ready', 'delivered')
    _activeOrdersSub = _firestore
        .collection('orders')
        .where('status', whereIn: ['pending', 'preparing', 'ready', 'delivered', 'waiting_payment'])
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
      
      _currentItems[existingIndex] = OrderItem(
        productId: existingItem.productId,
        productName: existingItem.productName, // Ya está concatenado de antes
        quantity: newQuantity,
        unitPrice: existingItem.unitPrice,
        totalItemPrice: existingItem.unitPrice * newQuantity,
        notes: existingItem.notes,
        station: existingItem.station,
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
      _currentItems[index] = OrderItem(
        productId: item.productId,
        productName: item.productName,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        totalItemPrice: item.totalItemPrice,
        notes: newNotes,
      );
      notifyListeners();
    }
  }

  /// Remueve o disminuye la cantidad de un producto
  void removeItem(String productId, {String? notes}) {
    final existingIndex = _currentItems.indexWhere(
      (item) => item.productId == productId && item.notes == notes
    );

    if (existingIndex >= 0) {
      final existingItem = _currentItems[existingIndex];
      if (existingItem.quantity > 1) {
        final newQuantity = existingItem.quantity - 1;
        _currentItems[existingIndex] = OrderItem(
          productId: existingItem.productId,
          productName: existingItem.productName,
          quantity: newQuantity,
          unitPrice: existingItem.unitPrice,
          totalItemPrice: existingItem.unitPrice * newQuantity,
          notes: existingItem.notes,
        );
      } else {
        _currentItems.removeAt(existingIndex);
      }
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
      status: 'pending',
      items: List.from(_currentItems),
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
      
      // 🖨️ Imprimir comanda de cocina (agrupada por estación)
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
      debugPrint("Error enviando pedido: \$e");
      rethrow;
    }
  }

  /// Actualiza el estado de una orden en la cocina
  Future<void> advanceOrderStatus(String orderId) async {
    try {
        final doc = await _firestore.collection('orders').doc(orderId).get();
        if(!doc.exists) return;
        
        final currentStatus = doc.data()?['status'] as String? ?? 'pending';
        final isDelivery = doc.data()?['isDelivery'] as bool? ?? false;
        final customerName = doc.data()?['customerName'] as String?;
        final tableNumber = doc.data()?['tableNumber'] as String? ?? '?';
        final creatorToken = doc.data()?['fcmToken'] as String?;

        String nextStatus;
        if (currentStatus == 'pending') {
          nextStatus = 'preparing';
        } else if (currentStatus == 'preparing') {
          // Para llevar: saltar directo a waiting_payment (listo para cobrar)
          nextStatus = isDelivery ? 'waiting_payment' : 'ready';
        } else if (currentStatus == 'ready') {
          nextStatus = 'delivered';
        } else {
          // waiting_payment, delivered u otro estado final → no avanzar
          return;
        }

        await _firestore.collection('orders').doc(orderId).update({
            'status': nextStatus,
            if (nextStatus == 'delivered') 'completedAt': FieldValue.serverTimestamp(),
            if (nextStatus == 'waiting_payment') 'completedAt': FieldValue.serverTimestamp(),
        });

        // Nombre a mostrar: para llevar usa el nombre del cliente, si no la mesa
        final displayName = isDelivery && customerName != null && customerName.isNotEmpty
            ? customerName
            : 'mesa $tableNumber';

        String? localToken;
        try { localToken = await FirebaseMessaging.instance.getToken(); } catch(_) {}

        // 🔔 Notificar según el nuevo estado
        if (nextStatus == 'ready' || nextStatus == 'waiting_payment') {
          // 🗣️ La propia tablet de la cocina relata el pedido por voz
          TtsService.speak('Pedido listo, $displayName');
          
          await FcmService.notifyOrderReady(
            tableNumber: displayName,
            orderId: orderId,
            isDelivery: isDelivery,
            creatorToken: creatorToken,
            excludeToken: localToken,
          );
        }
    } catch(e) {
        debugPrint("Error actualizando estado de orden: \$e");
        rethrow;
    }
  }

  /// Confirma el pago de un pedido y lo mueve al historial
  Future<void> confirmPayment(String orderId, String paymentMethod) async {
    try {
        await _firestore.collection('orders').doc(orderId).update({
            'status': 'paid',
            'paymentMethod': paymentMethod,
            'paidAt': FieldValue.serverTimestamp()
        });
    } catch (e) {
        debugPrint("Error confirmando pago: \$e");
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

  /// El Mozo solicita la cuenta, cambiando el estado a 'waiting_payment'
  Future<void> requestAccount(String orderId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (!doc.exists) return;

      final tableNumber = doc.data()?['tableNumber'] as String? ?? '?';
      final waiterName = doc.data()?['waiterName'] as String? ?? 'Mozo';
      final total = (doc.data()?['total'] as num?)?.toDouble() ?? 0.0;

      await _firestore.collection('orders').doc(orderId).update({
        'status': 'waiting_payment',
        'requestedAccountAt': FieldValue.serverTimestamp(),
      });

      String? localToken;
      try { localToken = await FirebaseMessaging.instance.getToken(); } catch(_) {}

      await FcmService.notifyRequestAccount(
        tableNumber: tableNumber,
        waiterName: waiterName,
        total: total,
        excludeToken: localToken,
      );
    } catch (e) {
      debugPrint("Error solicitando cuenta: $e");
      rethrow;
    }
  }
}
