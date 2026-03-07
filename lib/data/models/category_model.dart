import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  final String id;
  final String name;
  final String iconName;
  final String? imageUrl;
  final bool isActive;
  final int sortOrder;
  final String station; // '1' para Cocina 1, '2' para Cocina 2, etc.

  CategoryModel({
    required this.id,
    required this.name,
    required this.iconName,
    this.imageUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.station = '1',
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json, String id) {
    return CategoryModel(
      id: id,
      name: json['name'] ?? '',
      iconName: json['iconName'] ?? 'local_pizza',
      imageUrl: json['imageUrl'],
      isActive: json['isActive'] ?? true,
      sortOrder: json['sortOrder'] ?? 0,
      station: json['station'] ?? '1',
    );
  }

  factory CategoryModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return CategoryModel.fromJson(data, doc.id);
  }

  Map<String, dynamic> toJson() {
    return toMap();
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'iconName': iconName,
      'imageUrl': imageUrl,
      'isActive': isActive,
      'sortOrder': sortOrder,
      'station': station,
    };
  }
}
