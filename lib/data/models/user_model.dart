import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String role; // 'admin', 'waiter', 'kitchen', 'cashier'
  final String name;
  final bool isActive;

  UserModel({
    required this.uid,
    required this.email,
    required this.role,
    required this.name,
    this.isActive = true,
  });

  factory UserModel.fromDocument(DocumentSnapshot doc) {
    if (!doc.exists || doc.data() == null) {
      return UserModel(uid: doc.id, email: '', role: 'unknown', name: 'Unknown', isActive: false);
    }
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      role: data['role'] ?? 'waiter',
      name: data['name'] ?? 'Usuario Kimsa',
      isActive: data['isActive'] ?? true, // Por defecto true para no romper usuarios antiguos
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'role': role,
      'name': name,
      'isActive': isActive,
    };
  }
}
