import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'voice_library.dart';

/// Says screening words and questions out loud, so the teacher does not
/// have to, and so only the child's voice is recorded: the microphone is
/// off while the phone speaks and turns on when it has finished.
///
/// Production uses [DeviceSpeaker], which prefers, in order:
/// 1. a voice recorded on this phone (Tools -> Record voices);
/// 2. a clip shipped with the app (`assets/audio/<clip>.mp3`);
/// 3. the phone's text-to-speech.
/// Tests use a fake.
abstract interface class PromptSpeaker {
  /// Speaks [text] and completes when speech has finished. [clip] names a
  /// recording to prefer (for example `nwr-ur-1-3`).
  Future<void> speak(String text, {required bool urdu, String? clip});

  /// Whether the phone has a text-to-speech voice for the language.
  Future<bool> hasVoice({required bool urdu});

  Future<void> stop();
}

/// Asset path for a clip id (`w-ur-ghar` → `assets/audio/w-ur-ghar.mp3`).
String clipAsset(String clip) => 'assets/audio/$clip.mp3';

class DeviceSpeaker implements PromptSpeaker {
  DeviceSpeaker({FlutterTts? tts, AssetBundle? bundle, this.voices})
    : _tts = tts ?? FlutterTts(),
      _bundle = bundle ?? rootBundle;

  final FlutterTts _tts;
  final VoiceLibrary? voices;
  final AssetBundle _bundle;
  AudioPlayer? _player;
  Set<String>? _clips;
  bool? _ready;
  bool? _urdu;

  Future<Set<String>> _availableClips() async {
    if (_clips != null) return _clips!;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      _clips = manifest
          .listAssets()
          .where((a) => a.startsWith('assets/audio/'))
          .toSet();
    } catch (_) {
      _clips = {};
    }
    return _clips!;
  }

  @override
  Future<void> speak(String text, {required bool urdu, String? clip}) async {
    final recorded = clip == null ? null : await voices?.pathFor(clip);
    if (recorded != null) {
      try {
        final player = _player ??= AudioPlayer();
        final done = player.onPlayerComplete.first;
        await player.play(DeviceFileSource(recorded));
        await done.timeout(const Duration(seconds: 15));
        return;
      } catch (_) {
        // Fall through to the shipped clip or the phone's voice.
      }
    }
    if (clip != null && (await _availableClips()).contains(clipAsset(clip))) {
      try {
        final player = _player ??= AudioPlayer();
        final done = player.onPlayerComplete.first;
        // AssetSource paths are relative to assets/.
        await player.play(AssetSource('audio/$clip.mp3'));
        await done.timeout(const Duration(seconds: 15));
        return;
      } catch (_) {
        // Fall back to the phone's voice.
      }
    }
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
  Future<bool> hasVoice({required bool urdu}) async {
    try {
      for (final language in urdu ? ['ur-PK', 'ur'] : ['en-US', 'en-GB']) {
        if (await _tts.isLanguageAvailable(language) == true) return true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
      await _player?.stop();
    } catch (_) {}
  }
}
