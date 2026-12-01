import 'dart:async';

import 'package:record/record.dart';

import 'temp_path.dart';

/// Microphone access used by the reading exercise. Production uses
/// [RecordAudioCapture]; tests use a fake.
abstract interface class AudioCapture {
  Future<bool> hasPermission();

  /// Starts a 16 kHz mono WAV recording.
  Future<void> start(String fileName);

  /// Input level in dBFS (about -60 quiet to 0 loud), sampled while recording.
  Stream<double> get levels;

  /// Stops and returns the file path (or blob URL on web).
  Future<String?> stop();

  Future<void> dispose();
}

class RecordAudioCapture implements AudioCapture {
  RecordAudioCapture([AudioRecorder? recorder])
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String fileName) async {
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: tempFilePath(fileName),
    );
  }

  @override
  Stream<double> get levels => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 150))
      .map((a) => a.current);

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> dispose() => _recorder.dispose();
}
