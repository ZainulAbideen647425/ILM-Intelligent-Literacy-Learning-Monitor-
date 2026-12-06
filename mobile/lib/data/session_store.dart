import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/models/session_capture.dart';
import '../core/storage/local_files.dart';

enum UploadState {
  /// Saved on the phone, waiting to upload.
  waiting,

  /// The server refused it (for example no consent); kept for the teacher.
  refused,
}

/// A finished session kept on the phone until the school server has it.
@immutable
class SavedSession {
  const SavedSession({
    required this.classId,
    required this.capture,
    this.state = UploadState.waiting,
    this.message,
  });

  final String classId;
  final SessionCapture capture;
  final UploadState state;

  /// Why the server refused it, in the server's words.
  final String? message;

  SavedSession refused(String why) => SavedSession(
    classId: classId,
    capture: capture,
    state: UploadState.refused,
    message: why,
  );

  Map<String, Object?> toJson() => {
    'class_id': classId,
    'capture': capture.toJson(),
    'state': state.name,
    if (message != null) 'message': message,
  };

  factory SavedSession.fromJson(Map<String, Object?> json) => SavedSession(
    classId: json['class_id']! as String,
    capture: SessionCapture.fromJson(
      (json['capture']! as Map).cast<String, Object?>(),
    ),
    state: UploadState.values.byName(json['state'] as String? ?? 'waiting'),
    message: json['message'] as String?,
  );
}

/// Finished and paused sessions, kept in app storage so nothing is lost when
/// the app closes or the phone restarts. Recordings are moved out of the
/// temporary folder when a session is saved.
class SessionStore extends ChangeNotifier {
  SessionStore(this._files);

  /// In memory only (tests and the plain demo).
  SessionStore.memory() : _files = MemoryFiles();

  final LocalFiles _files;
  static const _fileName = 'ilm_sessions.json';

  final List<SavedSession> _saved = [];
  final Map<String, SessionProgress> _paused = {};
  bool _loaded = false;
  Future<void> _writing = Future.value();
  final _random = Random.secure();

  List<SavedSession> get saved => List.unmodifiable(_saved);
  List<SavedSession> get waiting =>
      _saved.where((s) => s.state == UploadState.waiting).toList();
  Map<String, SessionProgress> get paused => Map.unmodifiable(_paused);

  List<SessionCapture> capturesFor(String classId) => [
    for (final s in _saved)
      if (s.classId == classId) s.capture,
  ];

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final raw = await _files.read(_fileName);
    if (raw == null) return;
    try {
      final json = (jsonDecode(raw) as Map).cast<String, Object?>();
      _saved.addAll([
        for (final s in json['saved'] as List<Object?>? ?? const [])
          SavedSession.fromJson((s! as Map).cast<String, Object?>()),
      ]);
      for (final p in json['paused'] as List<Object?>? ?? const []) {
        final progress = SessionProgress.fromJson(
          (p! as Map).cast<String, Object?>(),
        );
        _paused[progress.childId] = progress;
      }
    } on Object {
      // A damaged file must not stop the app; start empty.
    }
    notifyListeners();
  }

  String _newClientId() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  /// Keeps a finished session (and its recordings) until it uploads. It is
  /// in the list straight away; the recordings move to app storage next.
  Future<SessionCapture> add(String classId, SessionCapture capture) async {
    final id = capture.clientId.isEmpty ? _newClientId() : capture.clientId;
    final withId = capture.copyWith(clientId: id);
    _saved.add(SavedSession(classId: classId, capture: withId));
    _paused.remove(capture.childId);
    notifyListeners();
    final kept = withId.copyWith(
      readings: [
        for (final r in capture.readings)
          r.withPath(await _files.keep(r.audioPath)),
      ],
    );
    final index = _saved.indexWhere((s) => s.capture.clientId == id);
    if (index >= 0) {
      _saved[index] = SavedSession(classId: classId, capture: kept);
    }
    await _persist();
    return kept;
  }

  Future<void> pause(SessionProgress progress) async {
    _paused[progress.childId] = progress;
    notifyListeners();
    _paused[progress.childId] = progress.withReadings([
      for (final r in progress.readings)
        r.withPath(await _files.keep(r.audioPath)),
    ]);
    await _persist();
  }

  /// The server has it: forget it and delete its recordings.
  Future<void> uploaded(String clientId) async {
    final index = _saved.indexWhere((s) => s.capture.clientId == clientId);
    if (index < 0) return;
    final gone = _saved.removeAt(index);
    for (final r in gone.capture.readings) {
      await _files.remove(r.audioPath);
    }
    await _persist();
  }

  Future<void> refused(String clientId, String why) async {
    final index = _saved.indexWhere((s) => s.capture.clientId == clientId);
    if (index < 0) return;
    _saved[index] = _saved[index].refused(why);
    await _persist();
  }

  Future<void> _persist() {
    final contents = jsonEncode({
      'saved': [for (final s in _saved) s.toJson()],
      'paused': [for (final p in _paused.values) p.toJson()],
    });
    notifyListeners();
    // One write at a time, in order.
    return _writing = _writing.then((_) => _files.write(_fileName, contents));
  }
}
