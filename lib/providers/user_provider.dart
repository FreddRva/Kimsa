import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/user_model.dart';

class UserProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<UserModel> _users = [];
  bool _isLoading = false;

  List<UserModel> get users => _users;
  bool get isLoading => _isLoading;

  UserProvider() {
    _listenToUsers();
  }

  void _listenToUsers() {
    _isLoading = true;
    notifyListeners();

    _firestore.collection('users').snapshots().listen((snapshot) {
      _users = snapshot.docs.map((doc) => UserModel.fromDocument(doc)).toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error listando usuarios: $error');
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> addUser(UserModel user) async {
    try {
      // Nota: En un sistema real, crear el usuario en Auth requiere Firebase Admin SDK o Cloud Functions.
      // Aquí estamos asumiendo que el usuario ya existe en Auth o que solo estamos registrando su data en Firestore.
      await _firestore.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      debugPrint('Error agregando usuario: $e');
      rethrow;
    }
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toMap());
    } catch (e) {
      debugPrint('Error actualizando usuario: $e');
      rethrow;
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).delete();
    } catch (e) {
      debugPrint('Error eliminando usuario: $e');
      rethrow;
    }
  }
}
