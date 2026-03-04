import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

/// Servicio FCM usando la API v1 de Firebase Cloud Messaging.
/// Envía notificaciones DIRECTAMENTE al token del dispositivo (más confiable que topics).
class FcmService {
  static const String _projectId = 'kisma-7abcf';
  static const String _fcmUrl =
      'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';
  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/firebase.messaging',
  ];

  static const Map<String, dynamic> _serviceAccount = {
    "type": "service_account",
    "project_id": "kisma-7abcf",
    "private_key_id": "bdfae531d52532909fcc4fa67c4f6c89b67cd7dc",
    "private_key":
        "-----BEGIN PRIVATE KEY-----\nMIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQC3kN/sJEQTtTDU\nmqNe0JsoJQDOlkWxv01kIqBdCXExQBLnuzXCQ+1gLRcqgVsGGjVVvznb9yPk52D2\nL7qRNZ4cDTfIIMfGtouQ+SxkfPikfY+andw4hHNSpqElpU4G90240ZioskPOeK7n\nxUhiP9KvknNS4x3+6la0dNj2VjXntT24MrtSlyJryuvD3rp2kL31fQdlmXCXQp0L\nqqtSgURu/wD3nwn26TMZhO0dSgGZuHUVqmBRwvxBuoSxORTynJPGRa8Pj4RGF1xq\n+qO5rh3GrK2l8F4euZUSiyyaK2I9Io24O1UstQ5uJGNfuSRV9KEOFgQdvoXnqM/q\nwPrT8N/RAgMBAAECggEANmMwzTzzhKlPFfbZR7rj9bF8+ziP3rmw+uW9gMNO68ox\nr8IKjAvnNXM2pWvdJcI3Ijg9stwXIPejBV4f12088s/BwsRfnJMyZ9pD2mQioU3o\nceWqvX4U0xy2qzo+k5bLSuKi6fyjVXXxUI9lwmJpkIaCL8FF/mS9GstyCw6A+yz5\nqq/vNZ8akzd4iNKd26CtVv1VGXBrMocWlSZIKzwTw7TSW5kLmF82KPPyPtXIE2HZ\nbaJSmPh2trLxSe49zUrdlOVKI/mWdIduK4f8waOebFkTGOACkQ0SfuM8RwfCfd+k\naEbOz83qpqKRBjUll9Y+RmMo3t7u8p4hTvmaiNRHbwKBgQDnMDPPaTqqUPsJqHkh\n5jgE6NVElTArBn2r9c39J9d/iSprSkS5p2iQPrkgpQfBkIAGB0hOMHPZsU+j1VQ9\nax9HhyBu+H69FTmj3zwewFw2kkB/MFTrwMFK+rKm6U2ra4dAyXqDkP+BZCTKlVtl\nORyZCDb9fIoBv+zwClRxo+84swKBgQDLRESxScqURlGOvaZwYefQzgXEqbI66C6T\nszpUHPz1x75Q6sqbEkkDM3hcezYubujU1+WfyBRAvyjEdltotElSVz9eCmY5csY7\nIjzAlWghaZmnXSE2U48t89SoOrsBy1ldHEZP4glAAs2/ACrzhpuiUDkfMOnD86tX\nwCn2ls+fawKBgQC3hCzsbRSzlBrifMjDHxPC2exJR7/3t2xU74c3eMP4qjJw/oB1\ney1mq1ObVUVF4uWtY2SDJLUhzj1wyOvY4UrwJZSaYkmA4PNjYNZBduL8MrZeAEi4\n58bINR9RnYsZEv9Hb2gAPj6EQLFv2oW1YVORKtMz/wMyBl8X4KtNlhtUPwKBgQDD\nEO/PJ56WLuljz5KjdQGPe7dDZQraxyizq6NFR1Bm2dpFMx1eNe0FemZ+ceusIdml\nMM93R/5PqGOKLn9IewOGVp5ENDyn0wJzi0a8FmWI8xt25sPRq9zS35VsIHiIn0pS\nNakwTh5MZKRoMNQHQl2nJc+7pCgiWXxMSOi8cTwsowKBgHUReBQyZZDPtyFaXZSt\nzCAx83QuVXe7B0l/tb5asI+ztVwicSEG3EU4CqNTsiv7Q/+PTljlm2QNmzbQnkVC\nD6CubaJRtDynl/u5++HQz2EdCYGsDvVwixYJtQB8qBsH8pfcG8cU8GeGCukajg+M\nY4AeWfBZSYa8u11HbwSAMGLs\n-----END PRIVATE KEY-----\n",
    "client_email":
        "firebase-adminsdk-fbsvc@kisma-7abcf.iam.gserviceaccount.com",
    "client_id": "110420554372944324462",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url":
        "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url":
        "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40kisma-7abcf.iam.gserviceaccount.com",
    "universe_domain": "googleapis.com",
  };

  static AutoRefreshingAuthClient? _authClient;

  static Future<AutoRefreshingAuthClient> _getClient() async {
    if (_authClient != null) return _authClient!;
    final credentials = ServiceAccountCredentials.fromJson(_serviceAccount);
    _authClient = await clientViaServiceAccount(
      credentials,
      _scopes,
      baseClient: http.Client(),
    );
    return _authClient!;
  }

  /// Obtiene los FCM tokens de todos los usuarios con un rol específico
  static Future<List<String>> _getTokensByRole(String role) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: role)
          .get();

      final tokens = <String>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final token = data['fcmToken'] as String?;
        if (token != null && token.isNotEmpty) {
          tokens.add(token);
        } else {
          debugPrint('FCM: ⚠️ El usuario ${data['email']} (Rol: $role) NO tiene fcmToken guardado en BD.');
        }
      }
      debugPrint('FCM: ${tokens.length} tokens encontrados para rol "$role"');
      return tokens;
    } catch (e) {
      debugPrint('FCM: Error obteniendo tokens para rol "$role": $e');
      return [];
    }
  }

  /// Envía una notificación a un token de dispositivo específico
  static Future<void> _sendToToken({
    required String token,
    required String title,
    required String body,
    required String type,
    Map<String, String>? extraData,
  }) async {
    try {
      final client = await _getClient();

      final message = {
        'message': {
          'token': token,
          'notification': {
            'title': title,
            'body': body,
          },
          'data': {
            'type': type,
            ...?extraData,
          },
          'android': {
            'priority': 'HIGH',
            'notification': {
              'sound': 'notificacion_caja',
              'channel_id': 'kisma_orders',
              'notification_priority': 'PRIORITY_MAX',
              'visibility': 'PUBLIC',
              'default_sound': false,
            },
          },
          'apns': {
            'payload': {
              'aps': {'sound': 'default', 'badge': 1},
            },
          },
        },
      };

      final response = await client.post(
        Uri.parse(_fcmUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(message),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ FCM enviado directamente a token [$type]: $title');
      } else {
        debugPrint(
            '❌ FCM error ${response.statusCode} para token: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ FCM excepción enviando a token: $e');
    }
  }

  /// Envía notificación a todos los dispositivos de un rol
  static Future<void> _notifyRole({
    required String role,
    required String title,
    required String body,
    required String type,
    Map<String, String>? extraData,
    String? excludeToken,
  }) async {
    final tokens = await _getTokensByRole(role);
    if (tokens.isEmpty) {
      debugPrint('⚠️ FCM: No hay tokens para rol "$role"');
      return;
    }
    for (final token in tokens) {
      if (token == excludeToken) {
        debugPrint('FCM: ⏩ Omitiendo notificación para el token local (Eco)');
        continue;
      }
      await _sendToToken(
        token: token,
        title: title,
        body: body,
        type: type,
        extraData: extraData,
      );
    }
  }

  // ─── Notificación 1: Nuevo pedido → Cocina ────────────────────────

  static Future<void> notifyNewOrder({
    required String tableNumber,
    required String waiterName,
    required int itemCount,
    required String orderId,
    String? excludeToken,
  }) async {
    await _notifyRole(
      role: 'kitchen',
      title: 'Nuevo Pedido — Mesa $tableNumber',
      body: '$itemCount item${itemCount > 1 ? 's' : ''} · Mesero: $waiterName',
      type: 'new_order',
      excludeToken: excludeToken,
      extraData: {
        'orderId': orderId,
        'tableNumber': tableNumber,
        'waiterName': waiterName,
        'itemCount': '$itemCount',
      },
    );
  }

  static Future<void> notifyOrderReady({
    required String tableNumber,
    required String orderId,
    bool isDelivery = false,
    String? creatorToken,
    String? excludeToken,
  }) async {
    final title = '✅ Pedido Listo — $tableNumber';
    final body = isDelivery 
        ? 'El pedido está LISTO PARA LLEVAR 🛍️' 
        : 'El pedido está listo para ser servido en mesa 🍽️';
    final type = 'order_ready';
    final extraData = {
      'orderId': orderId, 
      'tableNumber': tableNumber,
      'isDelivery': isDelivery.toString(),
    };

    // 1️⃣ Notificar solo al Mozo (Creador o Rol)
    if (creatorToken != null && creatorToken.isNotEmpty) {
      await _sendToToken(
        token: creatorToken,
        title: title,
        body: body,
        type: type,
        extraData: extraData,
      );
    } else {
      await _notifyRole(
        role: 'waiter',
        title: title,
        body: body,
        type: type,
        excludeToken: excludeToken,
        extraData: extraData,
      );
    }
  }

  // ─── Notificación 3: Mozo pide la cuenta → Caja ─────────────────────

  static Future<void> notifyRequestAccount({
    required String tableNumber,
    required String waiterName,
    required double total,
    String? excludeToken,
  }) async {
    await _notifyRole(
      role: 'cashier',
      title: '💰 Mesa $tableNumber — Lista para Cobrar',
      body: 'Mozo $waiterName solicitó la cuenta. Total: S/ ${total.toStringAsFixed(2)}',
      type: 'request_account',
      excludeToken: excludeToken,
      extraData: {
        'tableNumber': tableNumber,
        'waiterName': waiterName,
        'total': total.toStringAsFixed(2),
      },
    );
  }

  // ─── Notificación 4: Pedido Anulado → Cocina ──────────────────────
  static Future<void> notifyOrderCancelled({
    required String tableNumber,
    required String orderId,
    String? excludeToken,
  }) async {
    await _notifyRole(
      role: 'kitchen',
      title: '❌ Pedido ANULADO — Mesa $tableNumber',
      body: 'El pedido ha sido cancelado por el cajero/administrador.',
      type: 'order_cancelled',
      excludeToken: excludeToken,
      extraData: {
        'orderId': orderId,
        'tableNumber': tableNumber,
      },
    );
  }
}
