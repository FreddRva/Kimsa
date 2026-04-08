import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

class TtsService {
  static final FlutterTts _flutterTts = FlutterTts();
  static bool _isInitialized = false;

  static Future<void> init() async {
    try {
      if (_isInitialized) return;
      _isInitialized = true;
      
      if (defaultTargetPlatform == TargetPlatform.windows) {
        debugPrint('TTS: Modo Windows simple');
      } else {
        await _flutterTts.setLanguage("es-ES");
        await _flutterTts.setSpeechRate(0.5);
        await _flutterTts.setPitch(1.0);
        await _flutterTts.setVolume(1.0);
      }
      debugPrint('TTS Inicializado.');
    } catch (e) {
      debugPrint('Error TTS Init: $e');
    }
  }

  static Future<void> speak(String text) async {
    try {
      if (text.isEmpty) return;
      if (!_isInitialized) await init();
      
      debugPrint('🎤 TTS: "$text"');
      
      if (defaultTargetPlatform == TargetPlatform.windows) {
        // En Windows simplemente intentamos hablar sin esperar nada
        _flutterTts.speak(text).catchError((e) => debugPrint('Error Voice: $e'));
      } else {
        await _flutterTts.awaitSpeakCompletion(true);
        await _flutterTts.speak(text);
      }
    } catch (e) {
      debugPrint('Error TTS Speak: $e');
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
