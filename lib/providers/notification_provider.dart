import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/tts_service.dart';
import '../services/audio_service.dart';

// Must be a top-level function (not inside a class)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Background message: ${message.messageId}");
}

/// GlobalKey para poder mostrar SnackBars desde cualquier parte, incluyendo providers
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class NotificationProvider extends ChangeNotifier {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _token;
  String? get token => _token;

  // ─── RESPALDO PARA WINDOWS / DESKTOP ───
  StreamSubscription<QuerySnapshot>? _ordersSubscription;
  final Set<String> _processedOrderIds = {}; // Para no repetir sonidos por la misma orden

  NotificationProvider() {
    debugPrint('FCM: 🔧 Construyendo NotificationProvider y solicitando FCM...');
    _init();
  }

  Future<void> _init() async {
    // Registrar handler de mensajes en background
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Pedir permisos al usuario
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      debugPrint('FCM: Permiso concedido');

      // Obtener token del dispositivo. En Android/iOS NO es obligatoria la VapidKey.
      try {
        if (kIsWeb) {
          _token = await _fcm.getToken(
            vapidKey: 'BHaX3oG1aEDvVulijOZyxYa1txgXhqanCg_CO4ze7zPC5Farv0h2zq1xTuVFM4G2y5OPgD9BdmURZ2kSUqiYDms',
          );
        } else {
          _token = await _fcm.getToken();
        }
        debugPrint('FCM Token obtenido: $_token');
      } catch (e) {
        debugPrint('FCM Error obteniendo token desde la instancia: $e');
      }

      // Guardar token directamente si ya hay sesión abierta
      await _saveTokenDirectly();

      // Notificar al ProxyProvider
      notifyListeners();

      // Escuchar cambios de token (renovación de Firebase)
      _fcm.onTokenRefresh.listen((newToken) async {
        _token = newToken;
        debugPrint('FCM Token renovado: $newToken');
        await _saveTokenDirectly();
        notifyListeners();
      });

      // ─── ESCUCHAR CAMBIOS DE SESIÓN PARA GUARDAR TOKEN AL LOGUEARSE ───
      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user != null) {
          debugPrint('FCM: Usuario Authenticated. Guardando token en BD...');
          await _saveTokenDirectly();
          
          // Refrescar suscripciones a los temas (topics) tras el login
          try {
             final doc = await _firestore.collection('users').doc(user.uid).get();
             if (doc.exists) {
               final role = doc.data()?['role'] as String? ?? 'unknown';
               await subscribeToRoleTopic(role);
             }
          } catch(e) {
             debugPrint('FCM Error suscribiendo a topics en authStateChanges: $e');
          }
        }
      });

      // ─── FOREGROUND: Mostrar banner cuando la app está abierta ───
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    } else {
      debugPrint('FCM: Permiso denegado');
    }
  }

  /// Muestra un SnackBar elegante cuando llega notificación con la app abierta
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FCM Foreground: ${message.notification?.title}');
    final notification = message.notification;
    if (notification == null) return;

    // Determinar color e ícono según el tipo de mensaje
    final String type = message.data['type'] ?? '';
    Color bgColor;
    IconData icon;

    switch (type) {
      case 'new_order':
        bgColor = const Color(0xFF2E7D32); // verde oscuro
        icon = Icons.restaurant_menu_rounded;
        // 🔊 Ding antes del TTS
        AudioService.newOrder();
        // 🗣️ Emitir sonido TTS de nuevo pedido
        if (notification.title != null) {
          Future.delayed(const Duration(milliseconds: 900), () {
            TtsService.speak(notification.title!);
          });
        }
        break;
      case 'order_cancelled':
        bgColor = const Color(0xFFB71C1C); // rojo oscuro
        icon = Icons.cancel_rounded;
        // 🔊 Sonido de cancelación
        AudioService.orderCancelled();
        break;
      case 'order_ready':
        bgColor = const Color(0xFF1565C0); // azul
        icon = Icons.check_circle_rounded;
        break;
      case 'order_paid':
        bgColor = const Color(0xFF6A1B9A); // violeta
        icon = Icons.payment_rounded;
        break;
      case 'request_account':
        bgColor = const Color(0xFFE65100); // naranja oscuro
        icon = Icons.monetization_on_rounded;
        // 🔔 Sonido "Manual" vía URL pública para evitar errores de archivos locales
        _playNotificationSound();
        break;
      default:
        bgColor = const Color(0xFF37474F);
        icon = Icons.notifications_rounded;
        break;
    }

    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: bgColor,
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (notification.body != null && notification.body!.isNotEmpty)
                    Text(
                      notification.body!,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ─── LISTENER DE FIRESTORE (RESPALDO PARA WINDOWS) ───
  /// Escucha cambios en las órdenes para disparar notificaciones manuales
  /// útil cuando FCM no llega o no es soportado (como en Windows).
  void _setupFirestoreBackupListener(String role) {
    if (_ordersSubscription != null) _ordersSubscription!.cancel();

    debugPrint('FCM: 🛡️ Activando respaldo Firestore para rol: $role');

    // Escuchamos las órdenes que nos interesan según el rol
    List<String> targetStatuses = [];
    if (role == 'cashier' || role == 'admin') targetStatuses.add('waiting_payment');
    if (role == 'admin') targetStatuses.add('ready');

    if (targetStatuses.isEmpty) return;

    _ordersSubscription = _firestore
        .collection('orders')
        .where('status', whereIn: targetStatuses)
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
          final data = change.doc.data() as Map<String, dynamic>?;
          if (data == null) continue;

          final orderId = change.doc.id;
          final status = data['status'] as String? ?? '';
          final tableNumber = data['tableNumber']?.toString() ?? '?';
          final waiterName = data['waiterName'] ?? 'Mozo';
          final total = (data['total'] as num?)?.toDouble() ?? 0.0;
          final isDelivery = data['isDelivery'] as bool? ?? false;
          final customerName = data['customerName'] as String?;

          // Clave única: orderId + status para no repetir la misma transición
          final eventKey = '${orderId}_$status';
          if (_processedOrderIds.contains(eventKey)) continue;

          // Si la orden es muy vieja (ej. creada hace más de 10 min), no notificar el "added" inicial
          final createdAt = data['createdAt'] as Timestamp?;
          if (createdAt != null) {
            final diff = DateTime.now().difference(createdAt.toDate());
            if (change.type == DocumentChangeType.added && diff.inMinutes > 10) {
              _processedOrderIds.add(eventKey);
              continue;
            }
          }

          _processedOrderIds.add(eventKey);

          // Crear un RemoteMessage artificial para reusar _handleForegroundMessage
          String title = '';
          String body = '';
          String type = '';

          if (status == 'waiting_payment' && (role == 'cashier' || role == 'admin')) {
             title = '💰 Mesa $tableNumber — Lista para Cobrar';
             body = 'Mozo $waiterName solicitó la cuenta. Total: S/ ${total.toStringAsFixed(2)}';
             type = 'request_account';
          } else if (status == 'ready' && (role == 'waiter' || role == 'admin')) {
             final displayName = isDelivery && customerName != null && customerName.isNotEmpty ? customerName : 'Mesa $tableNumber';
             title = '✅ Pedido Listo — $displayName';
             body = isDelivery ? 'El pedido está LISTO PARA LLEVAR 🛍️' : 'El pedido está listo para ser servido en mesa 🍽️';
             type = 'order_ready';
          }

          if (type.isNotEmpty) {
            debugPrint('FCM(Backup): 📢 Disparando notificación manual para $orderId');
            _handleForegroundMessage(RemoteMessage(
              notification: RemoteNotification(title: title, body: body),
              data: {'type': type, 'orderId': orderId},
            ));
          }
        }
      }
    });
  }

  /// Suscribir al topic según el rol del usuario (No soportado en Web)
  Future<void> subscribeToRoleTopic(String role) async {
    // 🛡️ Siempre activamos el respaldo de Firestore, especialmente en Windows/Web
    _setupFirestoreBackupListener(role);

    if (kIsWeb) return;
    
    // Primero desuscribirse de todos por si cambió de rol
    await _fcm.unsubscribeFromTopic('kitchen_orders');
    await _fcm.unsubscribeFromTopic('ready_orders');
    await _fcm.unsubscribeFromTopic('cashier_orders');

    switch (role) {
      case 'kitchen':
        // Ya no hay pantalla de cocina, redirigimos a caja o nada
        debugPrint('FCM: Rol cocina detectado, no se suscribe a topic de cocina (desactivado)');
        break;
      case 'waiter':
        // El usuario prefiere que el mozo no reciba alertas de 'ready' (solo en caja/admin)
        debugPrint('FCM: Mozo no se suscribe a ready_orders por política de privacidad/flujo');
        break;
      case 'cashier':
        await _fcm.subscribeToTopic('cashier_orders');
        await _fcm.subscribeToTopic('ready_orders');
        debugPrint('FCM: Suscrito a cashier_orders y ready_orders');
        break;
      case 'admin':
        await _fcm.subscribeToTopic('kitchen_orders');
        await _fcm.subscribeToTopic('ready_orders');
        await _fcm.subscribeToTopic('cashier_orders');
        debugPrint('FCM: Admin suscrito a todos los topics');
        break;
    }
  }

  Future<void> _saveTokenDirectly() async {
    if (_token == null) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('FCM: Usuario no autenticado, no se puede guardar token');
        return;
      }
      
      // Limpiar este token de otras cuentas para evitar fugas de roles en el mismo dispositivo
      final query = await _firestore.collection('users').where('fcmToken', isEqualTo: _token).get();
      for(var doc in query.docs) {
         if (doc.id != user.uid) {
            await doc.reference.update({'fcmToken': FieldValue.delete()});
            debugPrint('FCM: 🧹 Token huérfano borrado de la cuenta vieja ${doc.id}');
         }
      }

      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': _token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      }, SetOptions(merge: true));
      debugPrint('FCM: ✅ Token guardado directamente para ${user.uid}');
    } catch (e) {
      debugPrint('FCM: Error guardando token directamente: $e');
    }
  }

  /// Guardar el token FCM en el documento del usuario en Firestore
  Future<void> saveTokenForUser(String uid) async {
    if (_token == null) {
      debugPrint('FCM: El token está vacío (_token == null), intentando recuperarlo...');
      try {
         _token = kIsWeb ? await _fcm.getToken(vapidKey: 'BHaX3oG1aEDvVulijOZyxYa1txgXhqanCg_CO4ze7zPC5Farv0h2zq1xTuVFM4G2y5OPgD9BdmURZ2kSUqiYDms') : await _fcm.getToken();
      } catch (e) {
         debugPrint('FCM: Error obteniendo token de emergencia: $e');
      }
      if (_token == null) return;
    }
    
    try {
      // Limpiar este token de otras cuentas
      final query = await _firestore.collection('users').where('fcmToken', isEqualTo: _token).get();
      for(var doc in query.docs) {
         if (doc.id != uid) {
            await doc.reference.update({'fcmToken': FieldValue.delete()});
         }
      }

      await _firestore.collection('users').doc(uid).set({
        'fcmToken': _token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      }, SetOptions(merge: true));
      debugPrint('FCM: ✅ Todo correcto. Token guardado para usuario $uid');
    } catch (e) {
      debugPrint('FCM: Error guardando token al usuario: $e');
    }
  }

  /// 🔔 Reproduce el sonido local NotificacionCaja.mp3
  void _playNotificationSound() {
    try {
      final player = AudioPlayer();
      // Reproducir desde assets/sounds/NotificacionCaja.mp3
      player.play(AssetSource('sounds/NotificacionCaja.mp3')).catchError((e) {
        debugPrint('Audio: Error al reproducir asset: $e');
      });
    } catch (e) {
      debugPrint('Audio: Error catch: $e');
    }
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    super.dispose();
  }
}
