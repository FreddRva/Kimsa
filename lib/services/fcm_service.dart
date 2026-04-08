import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart';

/// Servicio FCM V1 (RESTAURADO - Bypass Plan Blaze).
/// Este servicio envía notificaciones directamente a través de la API V1 de FCM
/// utilizando una cuenta de servicio para autenticación segura.
class FcmService {
  static const String _projectId = 'kimsa-1b7bc';
  static const List<String> _scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
  
  static AuthClient? _client;

  /// Obtiene un cliente autenticado usando el archivo de cuenta de servicio
  static Future<AuthClient> _getAuthClient() async {
    if (_client != null) return _client!;

    try {
      final String jsonString = await rootBundle.loadString('assets/service-account.json');
      final accountCredentials = ServiceAccountCredentials.fromJson(jsonString);
      
      _client = await clientViaServiceAccount(accountCredentials, _scopes);
      return _client!;
    } catch (e) {
      debugPrint('FCM V1: Error al obtener credenciales: $e');
      rethrow;
    }
  }

  /// Método núcleo para enviar notificaciones vía FCM V1
  static Future<void> _sendNotification({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final client = await _getAuthClient();
      final url = 'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';

      // Estructura de mensaje para API V1
      final payload = {
        'message': {
          'topic': topic,
          'notification': {
            'title': title,
            'body': body,
          },
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'status': 'done',
            ...?data,
          },
          'android': {
            'priority': 'high',
            'notification': {
              'sound': 'default',
            },
          },
          'apns': {
            'payload': {
              'aps': {
                'sound': 'default',
              },
            },
          },
        }
      };

      final response = await client.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        debugPrint('FCM V1: Notificación enviada con éxito a topic: $topic');
      } else {
        debugPrint('FCM V1: Error al enviar (${response.statusCode}): ${response.body}');
        if (response.statusCode == 401 || response.statusCode == 403) {
          _client = null; // Forzar re-autenticación en el próximo intento
        }
      }
    } catch (e) {
      debugPrint('FCM V1: Excepción al enviar notificación: $e');
    }
  }

  /// Notifica a TODO EL PERSONAL sobre un nuevo pedido
  static Future<void> notifyNewOrder({
    required String tableNumber,
    required String waiterName,
    required int itemCount,
    required String orderId,
    String? excludeToken,
  }) async {
    debugPrint('FCM V1: Enviando alerta de Nuevo Pedido...');
    await _sendNotification(
      topic: 'order_alerts',
      title: '🍽️ Nuevo Pedido — Mesa $tableNumber',
      body: '$itemCount items · Atendido por $waiterName',
      data: {
        'type': 'new_order',
        'orderId': orderId,
        'tableNumber': tableNumber,
      },
    );
  }

  /// Notifica sobre una anulación
  static Future<void> notifyOrderCancelled({
    required String tableNumber,
    required String orderId,
    String? excludeToken,
  }) async {
    debugPrint('FCM V1: Enviando alerta de Pedido Anulado...');
    await _sendNotification(
      topic: 'order_alerts',
      title: '❌ Pedido ANULADO — Mesa $tableNumber',
      body: 'Pedido #$orderId ha sido cancelado.',
      data: {
        'type': 'order_cancelled',
        'orderId': orderId,
      },
    );
  }
}
