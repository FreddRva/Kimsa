import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Servicio centralizado de reproducción de sonidos locales.
/// Crea una nueva instancia de AudioPlayer por reproducción para evitar
/// bloqueos cuando los sonidos se superponen.
class AudioService {

  /// Reproduce el sonido de nuevo pedido (Ding.mp3)
  static void newOrder() {
    try {
      final player = AudioPlayer();
      player.play(AssetSource('sounds/Ding.mp3')).catchError((e) {
        debugPrint('Audio: Error reproduciendo Ding.mp3: $e');
      });
    } catch (e) {
      debugPrint('Audio: Error en newOrder: $e');
    }
  }

  /// Reproduce el sonido de pedido cancelado (Cancelado.mp3)
  static void orderCancelled() {
    try {
      final player = AudioPlayer();
      player.play(AssetSource('sounds/Cancelado.mp3')).catchError((e) {
        debugPrint('Audio: Error reproduciendo Cancelado.mp3: $e');
      });
    } catch (e) {
      debugPrint('Audio: Error en orderCancelled: $e');
    }
  }

  /// Reproduce el sonido de notificación de caja (NotificacionCaja.mp3)
  static void cashierNotification() {
    try {
      final player = AudioPlayer();
      player.play(AssetSource('sounds/NotificacionCaja.mp3')).catchError((e) {
        debugPrint('Audio: Error reproduciendo NotificacionCaja.mp3: $e');
      });
    } catch (e) {
      debugPrint('Audio: Error en cashierNotification: $e');
    }
  }
}
