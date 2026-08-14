import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Real, on-device speech I/O — no backend or API key needed:
/// - Speech-to-text uses the OS/browser's native speech recognizer.
/// - Text-to-speech uses the OS/browser's native TTS engine.
///
/// Unlike AIService (which is genuinely stubbed pending a real LLM
/// backend), this service is fully functional as written.
class SpeechService {
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _sttInitialized = false;
  bool _isListening = false;

  bool get isListening => _isListening;

  Future<bool> _ensureSttInitialized() async {
    if (_sttInitialized) return true;
    _sttInitialized = await _speechToText.initialize(
      onError: (error) => _isListening = false,
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
        }
      },
    );
    return _sttInitialized;
  }

  /// Starts listening and streams partial/final recognized text via
  /// [onResult]. Call [stopListening] to end early.
  Future<void> startListening({
    required void Function(String recognizedText, bool isFinal) onResult,
    String localeId = 'en_US',
  }) async {
    final available = await _ensureSttInitialized();
    if (!available) return;

    _isListening = true;
    await _speechToText.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      localeId: localeId,
    );
  }

  Future<void> stopListening() async {
    _isListening = false;
    await _speechToText.stop();
  }

  /// Speaks [text] aloud using the device's native TTS voice.
  Future<void> speak(String text, {String languageCode = 'en-US'}) async {
    await _tts.setLanguage(languageCode);
    await _tts.setPitch(1.0);
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await _tts.stop();
  }
}
