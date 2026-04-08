import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/user_model.dart';
import '../firebase_options.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _currentUserData;
  User? get firebaseUser => _auth.currentUser;
  UserModel? get currentUserData => _currentUserData;
  bool get isAuthenticated => _auth.currentUser != null;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String get currentRole => _currentUserData?.role ?? 'unknown';

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) async {
      if (user != null) {
        await _fetchUserData(user.uid);
      } else {
        _currentUserData = null;
      }
      notifyListeners();
    });
  }

  Future<void> _fetchUserData(String uid, {String? emailLogin}) async {
    _isLoading = true;
    notifyListeners();
    try {
      // Intentamos obtener del cache si estamos offline, Firestore lo hace auto si persiste habilitada
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUserData = UserModel.fromDocument(doc);
        
        if (!_currentUserData!.isActive) {
          debugPrint('Acceso denegado: Usuario desactivado/eliminado ($uid)');
          _currentUserData = null;
          await _auth.signOut();
          throw FirebaseAuthException(code: 'user-disabled', message: 'Tu cuenta ha sido desactivada.');
        }
        debugPrint('Usuario cargado de Firestore/Cache. Rol: ${_currentUserData!.role}');
      } else {
        // ... (resto de la lógica de creación automática)
        final email = emailLogin ?? firebaseUser?.email ?? '';
        String role = 'waiter';
        String name = 'Mozo';

        if (email.contains('admin')) { role = 'admin'; name = 'Administrador'; }
        else if (email.contains('caja')) { role = 'cashier'; name = 'Cajero'; }
        else if (email.contains('cocina')) { role = 'kitchen'; name = 'Cocina'; }

        _currentUserData = UserModel(uid: uid, email: email, role: role, name: name, isActive: true);
        
        await _firestore.collection('users').doc(uid).set({
          'email': email,
          'name': name,
          'role': role,
          'uid': uid,
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Error fetching user data: $e');
      // Si falla por internet, intentamos un modelo básico si ya tenemos el email
      if (_currentUserData == null && firebaseUser != null) {
         _currentUserData = UserModel(
           uid: uid, 
           email: firebaseUser?.email ?? '', 
           role: 'waiter', // Fallback seguro
           name: 'Usuario Offline'
         );
      }
      if (e is FirebaseAuthException) rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email, 
        password: password
      );
      
      if (credential.user != null) {
        await _fetchUserData(credential.user!.uid, emailLogin: email);
        return null; // Null means success
      }
      return 'Error desconocido al iniciar sesión';
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return 'No existe una cuenta con ese correo. Verifica el correo ingresado.';
      } else if (e.code == 'wrong-password') {
        return 'La contraseña es incorrecta. Inténtalo de nuevo.';
      } else if (e.code == 'invalid-email') {
        return 'El formato del correo no es válido.';
      } else if (e.code == 'invalid-credential' || e.code == 'INVALID_LOGIN_CREDENTIALS') {
        return 'Correo o contraseña incorrectos. Verifica tus datos.';
      } else if (e.code == 'too-many-requests') {
        return 'Demasiados intentos fallidos. Espera un momento antes de reintentar.';
      } else if (e.code == 'user-disabled') {
        return 'Esta cuenta ha sido desactivada. Contacta al administrador.';
      }
      return 'Error al iniciar sesión. Verifica tus credenciales.';
    } catch (e) {
      return 'Ocurrió un error inesperado. Inténtalo de nuevo.';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un nuevo usuario en Firebase Auth sin cerrar la sesión del Administrador actual.
  /// Esto se logra inicializando una instancia secundaria de Firebase temporalmente.
  Future<UserCredential> createSecondaryUser(String email, String password) async {
    FirebaseApp? secondaryApp;
    try {
      // 1. Inicializar app secundaria temporal con nombre único
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryAccountCreator',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Obtener instancia de Auth para esa app específica
      final authSecondary = FirebaseAuth.instanceFor(app: secondaryApp);

      // 3. Crear el usuario (esto NO afecta al FirebaseAuth.instance principal)
      final credential = await authSecondary.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      return credential;
    } catch (e) {
      debugPrint('Error creando usuario secundario: $e');
      rethrow;
    } finally {
      // 4. Limpiar: Eliminar la app secundaria para liberar recursos
      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
    }
  }

  Future<void> logout() async {
    // 🔥 Borramos el FCM Token de la BD antes de salir para no recibir notificaciones offline
    final user = _auth.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('users').doc(user.uid).update({
          'fcmToken': FieldValue.delete(),
        });
        debugPrint('FCM: 🧹 Token borrado de la base de datos al cerrar sesión');
      } catch (e) {
        debugPrint('FCM: Error borrando token al salir: $e');
      }
    }

    await _auth.signOut();
    _currentUserData = null;
    notifyListeners();
  }
}
