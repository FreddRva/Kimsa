import 'package:cloud_firestore/cloud_firestore.dart';
import 'order_model.dart';

class ProductModel {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final double price; // Base price or default price
  final List<Map<String, dynamic>> variations; // e.g. [{'name': 'Mediana', 'price': 25.0}]
  final String imageUrl;
  final bool isAvailable;
  final int sortOrder; // Added for customized sorting
  final String station; // Cocina 1 o 2
  final List<Map<String, dynamic>> components; // [{'name': 'Alitas', 'station': '1'}]

  ProductModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.categoryId,
    required this.price,
    this.variations = const [],
    this.imageUrl = '',
    this.isAvailable = true,
    this.sortOrder = 0,
    this.station = '0', // '0' significa Heredar de Categoría
    this.components = const [],
  });

  factory ProductModel.fromJson(Map<String, dynamic> json, String id) {
    return ProductModel(
      id: id,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      categoryId: json['categoryId'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      variations: (json['variations'] as List? ?? [])
          .map((v) => {
                'name': v['name'] ?? '',
                'price': (v['price'] as num? ?? 0).toDouble(),
              })
          .toList(),
      imageUrl: json['imageUrl'] ?? '',
      isAvailable: json['isAvailable'] ?? true,
      sortOrder: json['sortOrder'] ?? 0,
      station: json['station']?.toString() ?? '0',
      components: (json['components'] as List? ?? [])
          .map((c) => {
                'name': c['name'] ?? '',
                'station': c['station']?.toString() ?? '1',
              })
          .toList(),
    );
  }

  factory ProductModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ProductModel.fromJson(data, doc.id);
  }

  Map<String, dynamic> toJson() {
    return toMap();
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'categoryId': categoryId,
      'price': price,
      'variations': variations,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
      'sortOrder': sortOrder,
      'station': station,
      'components': components,
    };
  }

  OrderItem toOrderItem(int quantity, {String? notes}) {
    return OrderItem(
      productId: id,
      productName: name,
      quantity: quantity,
      unitPrice: price,
      totalItemPrice: price * quantity,
      notes: notes,
      station: station,
      status: 'pending',
      components: components,
    );
  }
}
