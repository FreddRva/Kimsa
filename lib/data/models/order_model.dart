import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double totalItemPrice;
  final String? notes;
  final String station; // Cocina de destino
  final String status;  // 'pending', 'ready'
  final List<Map<String, dynamic>> components; // Divisiones de impresión

  OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalItemPrice,
    this.notes,
    this.station = '1',
    this.status = 'pending',
    this.components = const [],
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productId: json['productId'] ?? '',
      productName: json['productName'] ?? '',
      quantity: json['quantity'] ?? 1,
      unitPrice: (json['unitPrice'] ?? 0).toDouble(),
      totalItemPrice: (json['totalItemPrice'] ?? 0).toDouble(),
      notes: json['notes'],
      station: json['station'] ?? '1',
      status: json['status'] ?? 'pending',
      components: (json['components'] as List? ?? [])
          .map((c) => {
                'name': c['name'] ?? '',
                'station': c['station']?.toString() ?? '1',
              })
          .toList(),
    );
  }

  OrderItem copyWith({
    String? productId,
    String? productName,
    int? quantity,
    double? unitPrice,
    double? totalItemPrice,
    String? notes,
    String? station,
    String? status,
    List<Map<String, dynamic>>? components,
  }) {
    return OrderItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      totalItemPrice: totalItemPrice ?? this.totalItemPrice,
      notes: notes ?? this.notes,
      station: station ?? this.station,
      status: status ?? this.status,
      components: components ?? this.components,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalItemPrice': totalItemPrice,
      'notes': notes,
      'station': station,
      'status': status,
      'components': components,
    };
  }
}

class OrderModel {
  final String id;
  final String tableId;
  final String tableNumber;
  final String waiterId;
  final String waiterName;
  final String status; // 'pending', 'preparing', 'ready', 'delivered', 'paid', 'cancelled'
  final DateTime? createdAt;
  final DateTime? completedAt;
  final DateTime? paidAt;
  final DateTime? cancelledAt;
  final String? cancelledFromStatus; // Estado en el que estaba cuando fue anulado
  final List<OrderItem> items;
  final double subtotal;
  final double total;
  final String? paymentMethod;
  final String? notes;
  final String? fcmToken;
  final bool isDelivery;        // true = Para llevar
  final String? customerName;   // Nombre del cliente (para llevar)
  final String? customerDocument; // DNI o RUC
  final String? documentType;     // 'Boleta' o 'Factura'
  final String? documentNumber;   // Serie-Correlativo (ej: B001-000001)
  final String? hash;             // Hash de la firma digital (simulado)
  final String? qrData;           // Datos para el QR de SUNAT (simulado)

  OrderModel({
    required this.id,
    required this.tableId,
    required this.tableNumber,
    required this.waiterId,
    required this.waiterName,
    this.status = 'pending',
    this.createdAt,
    this.completedAt,
    this.paidAt,
    this.cancelledAt,
    this.cancelledFromStatus,
    this.items = const [],
    required this.subtotal,
    required this.total,
    this.paymentMethod,
    this.notes,
    this.fcmToken,
    this.isDelivery = false,
    this.customerName,
    this.customerDocument,
    this.documentType,
    this.documentNumber,
    this.hash,
    this.qrData,
  });

  OrderModel copyWith({
    String? id,
    String? tableId,
    String? tableNumber,
    String? waiterId,
    String? waiterName,
    String? status,
    DateTime? createdAt,
    DateTime? completedAt,
    DateTime? paidAt,
    DateTime? cancelledAt,
    String? cancelledFromStatus,
    List<OrderItem>? items,
    double? subtotal,
    double? total,
    String? paymentMethod,
    String? notes,
    String? fcmToken,
    bool? isDelivery,
    String? customerName,
    String? customerDocument,
    String? documentType,
    String? documentNumber,
    String? hash,
    String? qrData,
  }) {
    return OrderModel(
      id: id ?? this.id,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      waiterId: waiterId ?? this.waiterId,
      waiterName: waiterName ?? this.waiterName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      paidAt: paidAt ?? this.paidAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelledFromStatus: cancelledFromStatus ?? this.cancelledFromStatus,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      fcmToken: fcmToken ?? this.fcmToken,
      isDelivery: isDelivery ?? this.isDelivery,
      customerName: customerName ?? this.customerName,
      customerDocument: customerDocument ?? this.customerDocument,
      documentType: documentType ?? this.documentType,
      documentNumber: documentNumber ?? this.documentNumber,
      hash: hash ?? this.hash,
      qrData: qrData ?? this.qrData,
    );
  }

  factory OrderModel.fromJson(Map<String, dynamic> json, String id) {
    return OrderModel(
      id: id,
      tableId: json['tableId'] ?? '',
      tableNumber: json['tableNumber']?.toString() ?? '',
      waiterId: json['waiterId'] ?? '',
      waiterName: json['waiterName'] ?? '',
      status: json['status'] ?? 'pending',
      createdAt: json['createdAt'] != null ? (json['createdAt'] as Timestamp).toDate() : null,
      completedAt: json['completedAt'] != null ? (json['completedAt'] as Timestamp).toDate() : null,
      paidAt: json['paidAt'] != null ? (json['paidAt'] as Timestamp).toDate() : null,
      cancelledAt: json['cancelledAt'] != null ? (json['cancelledAt'] as Timestamp).toDate() : null,
      cancelledFromStatus: json['cancelledFromStatus'],
      items: (json['items'] as List<dynamic>?)
              ?.map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      total: (json['total'] ?? 0).toDouble(),
      paymentMethod: json['paymentMethod'],
      notes: json['notes'],
      fcmToken: json['fcmToken'],
      isDelivery: json['isDelivery'] ?? false,
      customerName: json['customerName'],
      customerDocument: json['customerDocument'],
      documentType: json['documentType'],
      documentNumber: json['documentNumber'],
      hash: json['hash'],
      qrData: json['qrData'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tableId': tableId,
      'tableNumber': tableNumber,
      'waiterId': waiterId,
      'waiterName': waiterName,
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      if (cancelledAt != null) 'cancelledAt': Timestamp.fromDate(cancelledAt!),
      if (cancelledFromStatus != null) 'cancelledFromStatus': cancelledFromStatus,
      'items': items.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'total': total,
      'paymentMethod': paymentMethod,
      'notes': notes,
      if (fcmToken != null) 'fcmToken': fcmToken,
      'isDelivery': isDelivery,
      if (customerName != null) 'customerName': customerName,
      if (customerDocument != null) 'customerDocument': customerDocument,
      if (documentType != null) 'documentType': documentType,
      if (documentNumber != null) 'documentNumber': documentNumber,
      if (hash != null) 'hash': hash,
      if (qrData != null) 'qrData': qrData,
    };
  }

  // Helpers for multi-station support
  bool isStationReady(String station) {
    final stationItems = items.where((i) => i.station == station);
    if (stationItems.isEmpty) return true;
    return stationItems.every((i) => i.status == 'ready');
  }

  bool areAllItemsReady() {
    if (items.isEmpty) return false;
    return items.every((i) => i.status == 'ready');
  }
}
