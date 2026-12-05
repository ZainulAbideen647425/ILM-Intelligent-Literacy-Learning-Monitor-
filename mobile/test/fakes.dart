import 'dart:async';

import 'package:ilm_mobile/core/audio/audio_capture.dart';
import 'package:ilm_mobile/core/audio/prompt_speaker.dart';

/// Scripted microphone for tests: no plugin, no real audio.
class FakeAudioCapture implements AudioCapture {
  FakeAudioCapture({
    this.permission = true,
    this.levelsToEmit = const [-20, -12, -18],
  });

  final bool permission;

  /// dBFS values emitted right after [start].
  final List<double> levelsToEmit;

  final _levels = StreamController<double>.broadcast();
  bool started = false;

  /// True between start and stop.
  bool recording = false;
  bool disposed = false;
  String? fileName;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start(String fileName) async {
    started = true;
    recording = true;
    this.fileName = fileName;
    // A timer (not a microtask) so the listener is attached first.
    Timer.run(() {
      for (final level in levelsToEmit) {
        if (!_levels.isClosed) _levels.add(level);
      }
    });
  }

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<String?> stop() async {
    recording = false;
    return started ? '/tmp/$fileName' : null;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _levels.close();
  }
}

/// Speaks instantly and remembers what was said (and whether the
/// microphone was recording at the time).
class FakeSpeaker implements PromptSpeaker {
  FakeSpeaker({this.recording, this.voices = const {true, false}});

  /// Languages with a voice: true = Urdu, false = English.
  final Set<bool> voices;
  final clips = <String?>[];

  /// When set, records whether a capture was running during each speak.
  final bool Function()? recording;

  final spoken = <String>[];
  final spokeWhileRecording = <bool>[];

  @override
  Future<void> speak(String text, {required bool urdu, String? clip}) async {
    spoken.add(text);
    clips.add(clip);
    spokeWhileRecording.add(recording?.call() ?? false);
  }

  @override
  Future<bool> hasVoice({required bool urdu}) async => voices.contains(urdu);

  @override
  Future<void> stop() async {}
}
