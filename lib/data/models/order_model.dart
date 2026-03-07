import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double totalItemPrice;
  final String? notes;
  final String station; // Cocina de destino

  OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalItemPrice,
    this.notes,
    this.station = '1',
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
    };
  }
}
