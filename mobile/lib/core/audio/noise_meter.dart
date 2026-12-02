import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'audio_capture.dart';

enum NoiseState { idle, measuring, quiet, noisy, permissionDenied }

/// Listens to the room for a few seconds before a child starts, so noisy
/// recordings are caught early and the level is saved with the session.
///
/// Uses the average input level: about -50 dBFS in a quiet room, -30 or
/// louder with a class talking nearby. [quietBelowDb] is a first guess to
/// tune with pilot recordings.
class NoiseMeter extends ChangeNotifier {
  NoiseMeter(
    this._capture, {
    this.duration = const Duration(seconds: 3),
    this.quietBelowDb = -40,
  });

  final AudioCapture _capture;
  final Duration duration;
  final double quietBelowDb;

  NoiseState _state = NoiseState.idle;
  NoiseState get state => _state;

  /// Average level of the last check, in dBFS.
  double? _average;
  double? get averageDb => _average;

  /// Loudest moment of the last check (for the microphone test).
  double? _peak;
  double? get peakDb => _peak;

  /// Live level 0..1 while measuring.
  double _level = 0;
  double get meter => _level;

  bool _disposed = false;

  Future<void> measure() async {
    if (_state == NoiseState.measuring) return;
    if (!await _capture.hasPermission()) {
      _set(NoiseState.permissionDenied);
      return;
    }
    final samples = <double>[];
    _set(NoiseState.measuring);
    await _capture.start('ilm_room_check.wav');
    final sub = _capture.levels.listen((db) {
      samples.add(db);
      _level = ((db + 60) / 60).clamp(0.0, 1.0);
      if (!_disposed) notifyListeners();
    });
    await Future<void>.delayed(duration);
    unawaited(sub.cancel());
    await _capture.stop();
    if (_disposed) return;
    // Power average, so a few loud moments count like they sound.
    _average = samples.isEmpty
        ? -60
        : 10 *
              math.log(
                samples
                        .map((db) => math.pow(10, db / 10))
                        .reduce((a, b) => a + b) /
                    samples.length,
              ) /
              math.ln10;
    _peak = samples.isEmpty ? -60 : samples.reduce(math.max);
    _level = 0;
    _set(_average! < quietBelowDb ? NoiseState.quiet : NoiseState.noisy);
  }

  void _set(NoiseState next) {
    _state = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_capture.dispose());
    super.dispose();
  }
}
