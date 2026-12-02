/// What one screening session records, in the shape of the API contract
/// (`SessionUpload` in docs/api-contract.yaml).
library;

class StrokePoint {
  const StrokePoint({
    required this.x,
    required this.y,
    required this.t,
    this.p,
  });

  /// Position in logical pixels from the canvas's top-left corner.
  final double x;
  final double y;

  /// Milliseconds since the prompt was shown.
  final int t;

  /// Pressure 0..1, or null when the device does not report pressure
  /// (most budget phones). The model treats pressure as optional.
  final double? p;

  Map<String, Object?> toJson() => {
    'x': double.parse(x.toStringAsFixed(1)),
    'y': double.parse(y.toStringAsFixed(1)),
    't': t,
    'p': p == null ? null : double.parse(p!.toStringAsFixed(3)),
  };
}

/// Handwriting for one prompt: a list of strokes (finger down to finger up).
class WritingSample {
  const WritingSample({
    required this.promptId,
    required this.strokes,
    required this.canvasWidth,
    required this.canvasHeight,
  });

  final String promptId;
  final List<List<StrokePoint>> strokes;
  final double canvasWidth;
  final double canvasHeight;

  int get pointCount => strokes.fold(0, (sum, s) => sum + s.length);

  Map<String, Object?> toJson() => {
    'prompt_id': promptId,
    'canvas_width': canvasWidth,
    'canvas_height': canvasHeight,
    'strokes': [
      for (final stroke in strokes)
        [for (final point in stroke) point.toJson()],
    ],
  };
}

/// One reading-aloud recording.
class ReadingSample {
  const ReadingSample({required this.promptId, required this.audioPath});

  final String promptId;

  /// Local path (or blob URL on web) of the 16 kHz mono WAV recording.
  final String audioPath;

  Map<String, Object?> toJson() => {
    'prompt_id': promptId,
    'audio_path': audioPath,
  };
}

class SessionCapture {
  const SessionCapture({
    required this.childId,
    required this.startedAt,
    required this.writing,
    this.readings = const [],
  });

  final String childId;
  final DateTime startedAt;
  final List<WritingSample> writing;

  /// Seven recordings in task order: letter sounds (Urdu, English), rapid
  /// naming, word lists (Urdu, English), passages (Urdu, English).
  final List<ReadingSample> readings;

  /// Every prompt this session used (for "don't repeat for the next child").
  Set<String> get promptIds => {
    for (final w in writing) w.promptId,
    for (final r in readings) r.promptId,
  };

  Map<String, Object?> toJson() => {
    'child_id': childId,
    'started_at': startedAt.toUtc().toIso8601String(),
    'writing': [for (final w in writing) w.toJson()],
    'readings': [for (final r in readings) r.toJson()],
  };
}
