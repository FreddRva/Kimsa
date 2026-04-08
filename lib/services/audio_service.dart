import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioPlayer _player = AudioPlayer();

  /// Reproduce el sonido de nuevo pedido (notification.mp3)
  static Future<void> newOrder() async {
    try {
      if (kIsWeb) return;
      await _player.play(AssetSource('sounds/Ding.mp3'));
    } catch (e) {
      debugPrint('Error al reproducir audio (New Order): $e');
    }
  }

  /// Reproduce el sonido de pedido cancelado (error.mp3)
  static Future<void> orderCancelled() async {
    try {
      await _player.play(AssetSource('sounds/Cancelado.mp3'));
    } catch (e) {
      debugPrint('Error al reproducir audio (Cancelled): $e');
    }
  }
  
  /// Reproduce el sonido de notificación de caja (success.mp3)
  static Future<void> cashierNotification() async {
    try {
      await _player.play(AssetSource('sounds/NotificacionCaja.mp3'));
    } catch (e) {
      debugPrint('Error al reproducir audio (Cashier): $e');
    }
  }

  /// Alerta de conexión restaurada (Online)
  static Future<void> onlineAlert() async {
    try {
      await _player.play(AssetSource('sounds/Ding.mp3'));
    } catch (e) {
      debugPrint('Error al reproducir audio (Online): $e');
    }
  }

  /// Alerta de conexión perdida (Offline)
  static Future<void> offlineAlert() async {
    try {
      await _player.play(AssetSource('sounds/Cancelado.mp3'));
    } catch (e) {
      debugPrint('Error al reproducir audio (Offline): $e');
    }
  }
}
