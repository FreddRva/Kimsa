import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../data/models/user_model.dart';

class UserProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  List<UserModel> _users = [];
  bool _isLoading = false;

  StreamSubscription<QuerySnapshot>? _usersSub;
  Timer? _pollingTimer;

  List<UserModel> get users => _users;
  bool get isLoading => _isLoading;

  UserProvider() {
    _initProvider();
  }

  void _initProvider() {
    _isLoading = true;
    notifyListeners();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) {
      debugPrint('UserProvider: 🔄 Tiempo Real activo (Android/Web)');
      _usersSub = _firestore.collection('users').snapshots().listen((snapshot) {
        _updateUsersFromDocs(snapshot.docs);
      }, onError: (error) {
        debugPrint('Error listando usuarios: $error');
        _isLoading = false;
        notifyListeners();
      });
    } else {
      debugPrint('UserProvider: 🛡️ Modo ESTABLE (Polling 30s)');
      _pollingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
        _pollUsers();
      });
      _pollUsers();
    }
  }

  Future<void> _pollUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      _updateUsersFromDocs(snapshot.docs);
    } catch (e) {
      debugPrint('Error Polling Usuarios: $e');
    }
  }

  void _updateUsersFromDocs(List<QueryDocumentSnapshot> docs) {
    _users = docs
        .map((doc) => UserModel.fromDocument(doc))
        .where((user) => user.isActive)
        .toList();
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> addUser(UserModel user) async {
    try {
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
      // Soft-delete gratuito apagando el switch de acceso
      await _firestore.collection('users').doc(uid).update({'isActive': false});
      debugPrint('FCM: Usuario $uid fue desactivado correctamente (Soft-delete)');
    } catch (e) {
      debugPrint('Error desactivando usuario: $e');
      throw Exception('Oops! Ocurrió un error al intentar eliminar el acceso.');
    }
  }

  Future<bool> reactivateUserByEmail(String email, String newName, String newRole) async {
    try {
      final query = await _firestore.collection('users').where('email', isEqualTo: email).limit(1).get();
      if (query.docs.isNotEmpty) {
        final docId = query.docs.first.id;
        await _firestore.collection('users').doc(docId).update({
          'isActive': true,
          'name': newName,
          'role': newRole,
        });
        debugPrint('Usuario $email reactivado con éxito.');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error reactivando usuario: $e');
      return false;
    }
  }
}
