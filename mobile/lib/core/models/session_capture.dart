/// What one screening session records, in the shape of the API contract
/// (`SessionUpload` in docs/api-contract.yaml).
library;

import 'teacher_checklist.dart';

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

  factory StrokePoint.fromJson(Map<String, Object?> json) => StrokePoint(
    x: (json['x']! as num).toDouble(),
    y: (json['y']! as num).toDouble(),
    t: (json['t']! as num).toInt(),
    p: (json['p'] as num?)?.toDouble(),
  );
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

  factory WritingSample.fromJson(Map<String, Object?> json) => WritingSample(
    promptId: json['prompt_id']! as String,
    canvasWidth: (json['canvas_width']! as num).toDouble(),
    canvasHeight: (json['canvas_height']! as num).toDouble(),
    strokes: [
      for (final stroke in json['strokes']! as List<Object?>)
        [
          for (final point in stroke! as List<Object?>)
            StrokePoint.fromJson((point! as Map).cast<String, Object?>()),
        ],
    ],
  );
}

/// One reading-aloud recording.
class ReadingSample {
  const ReadingSample({
    required this.promptId,
    required this.audioPath,
    this.item,
  });

  final String promptId;

  /// For one-at-a-time tasks (sound games, repeat after me): which item this
  /// answer is (1-based). Null for a recording of the whole prompt.
  final int? item;

  /// Local path (or blob URL on web) of the 16 kHz mono WAV recording.
  final String audioPath;

  Map<String, Object?> toJson() => {
    'prompt_id': promptId,
    if (item != null) 'item': item,
    'audio_path': audioPath,
  };

  factory ReadingSample.fromJson(Map<String, Object?> json) => ReadingSample(
    promptId: json['prompt_id']! as String,
    item: (json['item'] as num?)?.toInt(),
    audioPath: json['audio_path']! as String,
  );

  ReadingSample withPath(String path) =>
      ReadingSample(promptId: promptId, audioPath: path, item: item);

  /// Multipart part name for the upload (`reading_<prompt>[_<item>]`).
  String get partName => 'reading_$promptId${item == null ? '' : '_$item'}';
}

class SessionCapture {
  const SessionCapture({
    required this.childId,
    required this.startedAt,
    required this.writing,
    this.readings = const [],
    this.checklist,
    this.roomNoiseDb,
    this.clientId = '',
  });

  final String childId;

  /// Made on this phone when the session is saved; the server stores a
  /// retried upload with the same id only once.
  final String clientId;
  final DateTime startedAt;
  final List<WritingSample> writing;

  /// Eleven recordings in task order: sound games, repeat after me and
  /// letter sounds (each Urdu, then English), rapid naming, word lists and
  /// passages (each Urdu, then English).
  final List<ReadingSample> readings;

  /// The teacher's answers about eyesight, hearing, schooling and language.
  final TeacherChecklist? checklist;

  /// Average room level from the check before the session (dBFS).
  final double? roomNoiseDb;

  SessionCapture withChecklist(TeacherChecklist? value) =>
      copyWith(checklist: value);

  SessionCapture copyWith({
    TeacherChecklist? checklist,
    double? roomNoiseDb,
    String? clientId,
    List<ReadingSample>? readings,
  }) => SessionCapture(
    childId: childId,
    startedAt: startedAt,
    writing: writing,
    readings: readings ?? this.readings,
    checklist: checklist ?? this.checklist,
    roomNoiseDb: roomNoiseDb ?? this.roomNoiseDb,
    clientId: clientId ?? this.clientId,
  );

  /// Every prompt this session used (for "don't repeat for the next child").
  Set<String> get promptIds => {
    for (final w in writing) w.promptId,
    for (final r in readings) r.promptId,
  };

  Map<String, Object?> toJson() => {
    'child_id': childId,
    if (clientId.isNotEmpty) 'client_id': clientId,
    'started_at': startedAt.toUtc().toIso8601String(),
    'writing': [for (final w in writing) w.toJson()],
    'readings': [for (final r in readings) r.toJson()],
    if (checklist case final c?) 'teacher_checklist': c.toJson(),
    if (roomNoiseDb case final db?)
      'room_noise_db': double.parse(db.toStringAsFixed(1)),
  };

  factory SessionCapture.fromJson(Map<String, Object?> json) => SessionCapture(
    childId: json['child_id']! as String,
    clientId: json['client_id'] as String? ?? '',
    startedAt: DateTime.parse(json['started_at']! as String),
    writing: [
      for (final w in json['writing']! as List<Object?>)
        WritingSample.fromJson((w! as Map).cast<String, Object?>()),
    ],
    readings: [
      for (final r in json['readings'] as List<Object?>? ?? const [])
        ReadingSample.fromJson((r! as Map).cast<String, Object?>()),
    ],
    checklist: switch (json['teacher_checklist']) {
      final Map<Object?, Object?> c => TeacherChecklist.fromJson(
        c.cast<String, Object?>(),
      ),
      _ => null,
    },
    roomNoiseDb: (json['room_noise_db'] as num?)?.toDouble(),
  );
}

/// A child's session paused by the teacher (bell, tired child, phone call).
/// Finished steps are kept; the child continues from [step], which starts
/// again from the beginning.
class SessionProgress {
  const SessionProgress({
    required this.childId,
    required this.promptIds,
    required this.step,
    required this.startedAt,
    required this.writing,
    required this.readings,
  });

  final String childId;

  /// The plan the child started with, so the resumed session uses it.
  final List<String> promptIds;
  final int step;
  final DateTime startedAt;
  final List<WritingSample> writing;

  /// Recordings of finished spoken steps (one per item for one-at-a-time
  /// tasks).
  final List<ReadingSample> readings;

  SessionProgress withReadings(List<ReadingSample> value) => SessionProgress(
    childId: childId,
    promptIds: promptIds,
    step: step,
    startedAt: startedAt,
    writing: writing,
    readings: value,
  );

  Map<String, Object?> toJson() => {
    'child_id': childId,
    'prompt_ids': promptIds,
    'step': step,
    'started_at': startedAt.toUtc().toIso8601String(),
    'writing': [for (final w in writing) w.toJson()],
    'readings': [for (final r in readings) r.toJson()],
  };

  factory SessionProgress.fromJson(Map<String, Object?> json) =>
      SessionProgress(
        childId: json['child_id']! as String,
        promptIds: (json['prompt_ids']! as List<Object?>).cast<String>(),
        step: (json['step']! as num).toInt(),
        startedAt: DateTime.parse(json['started_at']! as String),
        writing: [
          for (final w in json['writing']! as List<Object?>)
            WritingSample.fromJson((w! as Map).cast<String, Object?>()),
        ],
        readings: [
          for (final r in json['readings']! as List<Object?>)
            ReadingSample.fromJson((r! as Map).cast<String, Object?>()),
        ],
      );
}
