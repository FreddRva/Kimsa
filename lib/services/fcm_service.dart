import 'package:flutter/foundation.dart';

/// Servicio FCM (Refactorizado para Seguridad y Web).
/// Las notificaciones ahora se envían automáticamente mediante Firebase Cloud Functions
/// cuando se detectan cambios en los documentos de Firestore.
class FcmService {
  // Se ha eliminado la clave privada y el uso de googleapis_auth por seguridad y compatibilidad web.

  /// Stub para notifyNewOrder. La notificación ahora la maneja `notifyKitchenOnNewOrder` en Cloud Functions.
  static Future<void> notifyNewOrder({
    required String tableNumber,
    required String waiterName,
    required int itemCount,
    required String orderId,
    String? excludeToken,
  }) async {
    debugPrint('FCM: Notificación "Nuevo Pedido" delegada a Cloud Functions.');
  }

  /// Stub para notifyOrderReady. La notificación ahora la maneja `notifyWaiterOnOrderReady` en Cloud Functions.
  static Future<void> notifyOrderReady({
    required String tableNumber,
    required String orderId,
    bool isDelivery = false,
    String? creatorToken,
    String? excludeToken,
  }) async {
    debugPrint('FCM: Notificación "Pedido Listo" delegada a Cloud Functions.');
  }

  /// Stub para notifyRequestAccount. La notificación ahora la maneja `notifyCashierOnRequestAccount` en Cloud Functions.
  static Future<void> notifyRequestAccount({
    required String tableNumber,
    required String waiterName,
    required double total,
    String? excludeToken,
  }) async {
    debugPrint('FCM: Notificación "Solicitud de Cuenta" delegada a Cloud Functions.');
  }

  /// Stub para notifyOrderCancelled. La notificación ahora la maneja `notifyKitchenOnOrderCancelled` en Cloud Functions.
  static Future<void> notifyOrderCancelled({
    required String tableNumber,
    required String orderId,
    String? excludeToken,
  }) async {
    debugPrint('FCM: Notificación "Pedido Anulado" delegada a Cloud Functions.');
  }
}
