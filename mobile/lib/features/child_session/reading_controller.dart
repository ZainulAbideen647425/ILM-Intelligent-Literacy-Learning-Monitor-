import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/audio/audio_capture.dart';

enum ReadingState { idle, permissionDenied, recording, recorded, tooQuiet }

/// Reading-aloud recorder with a microphone level check: if the loudest
/// moment stays below [quietThresholdDb], the recording is rejected and the
/// child is asked to read again closer to the phone (proposal risk:
/// classroom noise and weak microphones).
class ReadingController extends ChangeNotifier {
  ReadingController(this._capture, {this.quietThresholdDb = -45});

  final AudioCapture _capture;
  final double quietThresholdDb;

  ReadingState _state = ReadingState.idle;
  ReadingState get state => _state;

  /// Current input level in dBFS while recording.
  double _level = -60;
  double get level => _level;

  /// Level as 0..1 for a meter (-60 dBFS = 0, 0 dBFS = 1).
  double get meter => ((_level + 60) / 60).clamp(0.0, 1.0);

  double _peak = -160;
  double get peak => _peak;

  String? _audioPath;
  String? get audioPath => _audioPath;

  bool get hasUsableRecording =>
      _state == ReadingState.recorded && _audioPath != null;

  StreamSubscription<double>? _levels;
  bool _disposed = false;

  Future<void> startRecording(String fileName) async {
    if (_state == ReadingState.recording) return;
    if (!await _capture.hasPermission()) {
      _set(ReadingState.permissionDenied);
      return;
    }
    _peak = -160;
    _level = -60;
    _audioPath = null;
    await _capture.start(fileName);
    _levels = _capture.levels.listen((db) {
      _level = db;
      _peak = math.max(_peak, db);
      if (!_disposed) notifyListeners();
    });
    _set(ReadingState.recording);
  }

  Future<void> stopRecording() async {
    if (_state != ReadingState.recording) return;
    // Stop listening first. Not awaited: nothing depends on the cancel
    // finishing, and awaiting it can stall under a fake clock.
    final levels = _levels;
    _levels = null;
    if (levels != null) unawaited(levels.cancel());
    final path = await _capture.stop();
    if (_peak >= quietThresholdDb && path != null) {
      _audioPath = path;
      _set(ReadingState.recorded);
    } else {
      _audioPath = null;
      _set(ReadingState.tooQuiet);
    }
  }

  /// "Again": discard and return to idle.
  void reset() {
    _audioPath = null;
    _set(ReadingState.idle);
  }

  void _set(ReadingState next) {
    _state = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    final levels = _levels;
    if (levels != null) unawaited(levels.cancel());
    unawaited(_capture.dispose());
    super.dispose();
  }
}
