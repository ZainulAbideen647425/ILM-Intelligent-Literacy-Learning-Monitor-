import 'package:flutter_tts/flutter_tts.dart';

/// Says screening words and questions out loud, so the teacher does not
/// have to, and so only the child's voice is recorded: the microphone is
/// off while the phone speaks and turns on when it has finished.
///
/// Production uses the phone's text-to-speech ([DeviceSpeaker]); tests use
/// a fake. Before the pilot, recordings by one native speaker should
/// replace text-to-speech for made-up words, so every child hears exactly
/// the same sounds (docs/content/prompt-bank.md).
abstract interface class PromptSpeaker {
  /// Speaks [text] and completes when speech has finished.
  Future<void> speak(String text, {required bool urdu});

  Future<void> stop();
}

class DeviceSpeaker implements PromptSpeaker {
  DeviceSpeaker([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool? _ready;
  bool? _urdu;

  @override
  Future<void> speak(String text, {required bool urdu}) async {
    try {
      if (_ready == null) {
        await _tts.awaitSpeakCompletion(true);
        // Slow and clear for young children.
        await _tts.setSpeechRate(0.4);
        _ready = true;
      }
      if (_urdu != urdu) {
        final language = urdu ? 'ur-PK' : 'en-US';
        final available = await _tts.isLanguageAvailable(language);
        await _tts.setLanguage(
          available == true ? language : (urdu ? 'ur' : 'en'),
        );
        _urdu = urdu;
      }
      await _tts.speak(text);
    } catch (_) {
      // No voice on this phone: carry on; the teacher can say the word.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
