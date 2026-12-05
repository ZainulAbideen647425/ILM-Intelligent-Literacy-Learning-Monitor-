import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/audio/audio_capture.dart';
import '../../core/audio/prompt_speaker.dart';
import 'prompts.dart';
import 'reading_controller.dart';

enum ItemTaskState {
  /// Before the child taps Start.
  ready,

  /// The phone is saying the item; the microphone is off.
  speaking,

  /// The microphone is on for the child's answer.
  listening,

  /// Every item answered.
  finished,

  permissionDenied,
}

/// Runs a "listen and answer" task (sound games, repeat after me) one item
/// at a time: the phone says the item with the microphone off, then
/// records only the child's answer, each item in its own file. No teacher
/// voice is needed, so voices never mix and the time per answer is exact.
///
/// The child (or teacher) taps Next after answering; after [answerTime]
/// the task moves on by itself. Saying nothing is a valid answer and is
/// kept as a gap (no file).
class ItemTaskController extends ChangeNotifier {
  ItemTaskController({
    required this.prompt,
    required this.childId,
    required this.speaker,
    required AudioCapture capture,
    this.answerTime = const Duration(seconds: 8),
  }) : _reader = ReadingController(capture, quietThresholdDb: -45) {
    _reader.addListener(_relay);
  }

  final ScreeningPrompt prompt;
  final String childId;
  final PromptSpeaker speaker;
  final Duration answerTime;
  final ReadingController _reader;

  ItemTaskState _state = ItemTaskState.ready;
  ItemTaskState get state => _state;

  int _index = 0;

  /// Zero-based item being asked.
  int get index => _index;
  int get count => prompt.items.length;

  /// Microphone level 0..1 while listening.
  double get meter => _reader.meter;

  /// One entry per item: the answer file, or null when nothing was heard.
  final Map<int, String?> _answers = {};
  Map<int, String?> get answers => Map.unmodifiable(_answers);

  bool get isFinished => _state == ItemTaskState.finished;

  Timer? _timeout;
  bool _disposed = false;

  /// Run number, so a stale speak/record finishing late is ignored.
  int _run = 0;

  Future<void> start() async {
    if (_state != ItemTaskState.ready) return;
    _index = 0;
    _answers.clear();
    await _ask();
  }

  /// Plays the current item again; the answer so far is discarded.
  Future<void> hearAgain() async {
    if (_state != ItemTaskState.listening) return;
    _timeout?.cancel();
    await _reader.stopRecording();
    _reader.reset();
    await _ask();
  }

  /// Keeps the answer and moves to the next item (or finishes).
  Future<void> next() async {
    if (_state != ItemTaskState.listening) return;
    _timeout?.cancel();
    final run = _run;
    await _reader.stopRecording();
    if (_disposed || run != _run) return;
    _answers[_index] = _reader.audioPath;
    _reader.reset();
    if (_index + 1 >= count) {
      _set(ItemTaskState.finished);
      return;
    }
    _index++;
    await _ask();
  }

  /// "Again": the whole task from the first item.
  Future<void> restart() async {
    _run++;
    _timeout?.cancel();
    await speaker.stop();
    await _reader.stopRecording();
    _reader.reset();
    _answers.clear();
    _index = 0;
    _set(ItemTaskState.ready);
  }

  Future<void> _ask() async {
    final run = ++_run;
    _set(ItemTaskState.speaking);
    await speaker.speak(
      prompt.items[_index],
      urdu: prompt.isUrdu,
      clip: '${prompt.id}-${_index + 1}',
    );
    if (_disposed || run != _run) return;
    await _reader.startRecording(
      'ilm_${childId}_${prompt.id}_${_index + 1}.wav',
    );
    if (_disposed || run != _run) return;
    if (_reader.state == ReadingState.permissionDenied) {
      _set(ItemTaskState.permissionDenied);
      return;
    }
    _set(ItemTaskState.listening);
    _timeout = Timer(answerTime, () => unawaited(next()));
  }

  void _relay() {
    if (!_disposed && _state == ItemTaskState.listening) notifyListeners();
  }

  void _set(ItemTaskState next) {
    _state = next;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timeout?.cancel();
    unawaited(speaker.stop());
    _reader.removeListener(_relay);
    _reader.dispose();
    super.dispose();
  }
}
