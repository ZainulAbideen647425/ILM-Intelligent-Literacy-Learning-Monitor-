import 'dart:async';

import 'package:ilm_mobile/core/audio/audio_capture.dart';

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
  bool disposed = false;
  String? fileName;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start(String fileName) async {
    started = true;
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
  Future<String?> stop() async => started ? '/tmp/$fileName' : null;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _levels.close();
  }
}
