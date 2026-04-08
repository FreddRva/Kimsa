import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../services/audio_service.dart';
import '../services/tts_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../data/models/notification_model.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try { await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform); } catch (e) {}
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  // Si el mensaje ya trae una notificación de sistema (FCM), Android la muestra sola.
  // Solo mostramos una notificación local si es un mensaje de SOLO DATOS.
  if (message.notification == null && message.data.isNotEmpty) {
    await _showLocalNotification(message);
  }
}

Future<void> _showLocalNotification(RemoteMessage message) async {
  final notification = message.notification;
  final data = message.data;
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'kimsa_orders', 'Pedidos Kimsa',
    channelDescription: 'Alertas',
    importance: Importance.max, priority: Priority.high, playSound: true, icon: '@mipmap/ic_launcher',
  );
  const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
  await flutterLocalNotificationsPlugin.show(
    message.hashCode, notification?.title ?? data['title'] ?? 'Kimsa', notification?.body ?? data['body'] ?? 'Nuevo Pedido', platformDetails, payload: data['type']
  );
}

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class NotificationProvider extends ChangeNotifier {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _token;
  String? get token => _token;

  StreamSubscription<QuerySnapshot>? _ordersSubscription;
  Timer? _pollingTimer; // 🕒 Timer para Windows (Polling)
  
  final Set<String> _processedOrderIds = {}; 
  Timestamp _lastPollTimestamp = Timestamp.now(); // 🕒 Marca de tiempo para Polling diferencial
  String _userRole = 'unknown';

  final List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isSeen).length;

  NotificationProvider() {
    _init();
  }

  Future<void> _init() async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.windows) {
      try {
        FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
        const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
        const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
        await flutterLocalNotificationsPlugin.initialize(initializationSettings);

        const AndroidNotificationChannel channel = AndroidNotificationChannel('kimsa_orders', 'Pedidos Kimsa', importance: Importance.max, playSound: true);
        await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(channel);
        await _fcm.requestPermission(alert: true, badge: true, sound: true);
        _token = await _fcm.getToken();
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      } catch (e) {}
    }

    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        await _saveTokenDirectly();
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          _userRole = doc.data()?['role'] as String? ?? 'waiter';
          await subscribeToRoleTopic(_userRole);
        }
      }
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    try {
      final String orderId = message.data['orderId'] ?? message.messageId ?? '';
      final String type = message.data['type'] ?? '';
      
      // 🛡️ Filtro Antieco: Si acabamos de procesar este ID por Firestore, ignoramos el FCM
      if (orderId.isNotEmpty && 
         (_processedOrderIds.contains('${orderId}_pending') || 
          _processedOrderIds.contains('${orderId}_ready'))) {
        // debugPrint('🚫 Ignorando notificación duplicada de FCM: $orderId');
        return;
      }
      
      final notification = message.notification;
      final String r = _userRole.toLowerCase();
      if ((r == 'waiter' || r == 'mozo') && type == 'new_order') return;

      Color bgColor;
      IconData icon;
      final dynamic rawTable = message.data['tableNumber'];
      String tableNum = (rawTable == null || rawTable.toString().isEmpty) ? '?' : rawTable.toString();
      
      // Limpiar tableNum para evitar decir "Mesa Mesa 1"
      tableNum = tableNum.toLowerCase().replaceAll('mesa', '').trim();

      switch (type) {
        case 'new_order':
          bgColor = const Color(0xFF2E7D32);
          icon = Icons.restaurant_menu_rounded;
          AudioService.newOrder();
          TtsService.speak('¡Nuevo pedido recibido! Mesa $tableNum.');
          break;
        case 'order_cancelled':
          bgColor = const Color(0xFFB71C1C);
          icon = Icons.cancel_rounded;
          AudioService.orderCancelled();
          TtsService.speak('Pedido de la mesa $tableNum cancelado.');
          break;
        default:
          bgColor = const Color(0xFF37474F);
          icon = Icons.notifications_rounded;
          break;
      }

      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: bgColor,
          content: Row(
            children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withAlpha(38), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: Colors.white, size: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notification?.title ?? 'Notificación', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    Text(notification?.body ?? 'Nuevo aviso de Kimsa', style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      // 📊 Guardar en el Historial (Centro de Notificaciones)
      _notifications.insert(0, NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: notification?.title ?? 'Notificación',
        body: notification?.body ?? 'Nuevo aviso',
        createdAt: DateTime.now(),
        type: type,
        isSeen: false,
      ));

      notifyListeners();
    } catch (e) {
      debugPrint('Error UI Notif: $e');
    }
  }

  void _setupFirestoreBackupListener(String role) {
    if (_ordersSubscription != null) _ordersSubscription!.cancel();
    if (_pollingTimer != null) _pollingTimer!.cancel();

    final String r = role.toLowerCase();
    final bool canListen = r.contains('admin') || r.contains('caja') || r.contains('cashier');
    if (!canListen) return;

    if (defaultTargetPlatform == TargetPlatform.windows) {
      debugPrint('🔔 WINDOWS: Activando MODO ESTABLE (Polling cada 5s)');
      _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        _pollOrders();
      });
      _pollOrders();
    } else {
      // ... (Android logic remains)
      debugPrint('🔔 ANDROID: Activando Tiempo Real');
      _ordersSubscription = _firestore.collection('orders')
          .where('status', isEqualTo: 'pending')
          .snapshots().listen((snapshot) {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
            _processOrderData(change.doc.id, change.doc.data() as Map<String, dynamic>, change.type);
          }
        }
      });
    }
  }

  Future<void> _pollOrders() async {
    try {
      // 🚀 DIFERENCIAL: Solo pedimos lo que entró después de la última consulta
      final snapshot = await _firestore.collection('orders')
          .where('createdAt', isGreaterThan: _lastPollTimestamp)
          .get();
      
      // Actualizamos la marca de tiempo para la siguiente vuelta
      _lastPollTimestamp = Timestamp.now();
      
      debugPrint('🔍 WINDOWS: Polling pulse... ${snapshot.docs.length} pedidos encontrados en DB.');
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        _processOrderData(doc.id, data, DocumentChangeType.added);
      }
    } catch (e) {
      debugPrint('Error Polling Windows: $e');
    }
  }

  void _processOrderData(String orderId, Map<String, dynamic> data, DocumentChangeType changeType) {
    try {
      final String status = (data['status'] as String? ?? '').toLowerCase();
      final String tableNum = data['tableNumber']?.toString() ?? '??';
      
      // Solo procesamos pending o ready
      if (status != 'pending' && status != 'ready') return;

      final String eventKey = '${orderId}_$status';
      
      // 🛡️ Si ya lo procesamos en esta sesión, fuera.
      if (_processedOrderIds.contains(eventKey)) return;

      // 🕒 Filtro de Tiempo: Solo pedidos de los últimos 10 segundos 
      // para evitar cantar el pasado al abrir la app.
      final Timestamp? createdAt = data['createdAt'] as Timestamp?;
      if (createdAt != null) {
        final DateTime orderTime = createdAt.toDate();
        final DateTime limitTime = DateTime.now().subtract(const Duration(seconds: 10));
        
        if (orderTime.isBefore(limitTime)) {
          // Pedido viejo, lo marcamos como procesado silenciosamente
          _processedOrderIds.add(eventKey);
          return;
        }
      }

      // ✅ ¡ES UN PEDIDO NUEVO!
      _processedOrderIds.add(eventKey);
      debugPrint('🔔 ¡NUEVO PEDIDO DETECTADO! Mesa $tableNum');
      
      AudioService.newOrder();
      TtsService.speak('Nuevo pedido mesa $tableNum');

      _handleForegroundMessage(RemoteMessage(
        notification: RemoteNotification(
          title: '🍽️ NUEVO PEDIDO — Mesa ${data['tableNumber']}',
          body: '${data['waiterName'] ?? 'Personal'} envió una comanda.'
        ),
        data: {
          'type': 'new_order',
          'tableNumber': data['tableNumber']?.toString() ?? '?',
          'waiterName': data['waiterName']?.toString() ?? '?'
        },
      ));
    } catch (e) {
      debugPrint('Error procesando pedido: $e');
    }
  }

  Future<void> subscribeToRoleTopic(String role) async {
    _setupFirestoreBackupListener(role);
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows) return;
    try {
      await _fcm.unsubscribeFromTopic('order_alerts');
      final String r = role.toLowerCase();
      if (r.contains('admin') || r.contains('caja') || r.contains('cashier')) {
        await _fcm.subscribeToTopic('order_alerts');
      }
    } catch (e) {}
  }

  Future<void> _saveTokenDirectly() async {
    if (_token == null) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': _token, 'lastTokenUpdate': FieldValue.serverTimestamp(), 'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      }, SetOptions(merge: true));
    } catch (e) {}
  }

  Future<void> saveTokenForUser(String uid) async {
    if (_token == null) {
      try { _token = await _fcm.getToken(); } catch (e) {}
    }
    if (_token == null) return;
    try {
      await _firestore.collection('users').doc(uid).set({
        'fcmToken': _token, 'lastTokenUpdate': FieldValue.serverTimestamp(), 'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      }, SetOptions(merge: true));
    } catch (e) {}
  }

  void markAllAsSeen() {
    for (var n in _notifications) {
      n.isSeen = true;
    }
    notifyListeners();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }
}
