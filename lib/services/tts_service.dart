import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

class TtsService {
  static final FlutterTts _flutterTts = FlutterTts();
  static bool _isInitialized = false;

  static Future<void> init() async {
    if (_isInitialized) return;
    try {
      await _flutterTts.setLanguage("es-ES");
      await _flutterTts.setSpeechRate(0.58);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
      debugPrint("TTS Inicializado correctamente.");
    } catch (e) {
      debugPrint("Error inicializando TTS: $e");
    }
  }

  static Future<void> speak(String text) async {
    try {
      if (!_isInitialized) await init();
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint("Error reproduciendo TTS: $e");
    }
  }

  static Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint("Error deteniendo TTS: $e");
    }
  }
}
