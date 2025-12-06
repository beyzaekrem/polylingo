import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;
  TTSService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  String _currentLanguage = 'en-US';

  // Dil kodu -> TTS dil kodu eşleştirmesi
  static const Map<String, String> languageCodes = {
    'en': 'en-US',
    'de': 'de-DE',
    'es': 'es-ES',
    'fr': 'fr-FR',
    'it': 'it-IT',
    'pt': 'pt-PT',
    'tr': 'tr-TR',
    'ja': 'ja-JP',
    'ko': 'ko-KR',
    'zh': 'zh-CN',
    'ru': 'ru-RU',
    'ar': 'ar-SA',
  };

  Future<void> init() async {
    if (_isInitialized) return;

    await _flutterTts.setVolume(1.0);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setPitch(1.0);

    _isInitialized = true;
  }

  Future<void> setLanguage(String languageCode) async {
    final ttsCode = languageCodes[languageCode] ?? 'en-US';
    if (ttsCode != _currentLanguage) {
      await _flutterTts.setLanguage(ttsCode);
      _currentLanguage = ttsCode;
    }
  }

  Future<void> speak(String text, {String? languageCode}) async {
    if (!_isInitialized) await init();

    if (languageCode != null) {
      await setLanguage(languageCode);
    }

    await _flutterTts.stop();
    await _flutterTts.speak(text);
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> setSpeechRate(double rate) async {
    await _flutterTts.setSpeechRate(rate);
  }

  Future<void> setVolume(double volume) async {
    await _flutterTts.setVolume(volume);
  }

  Future<List<dynamic>> getAvailableLanguages() async {
    return await _flutterTts.getLanguages;
  }

  void dispose() {
    _flutterTts.stop();
  }
}
