import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../../core/models/session_capture.dart';

/// Records handwriting for one prompt from raw pointer events.
///
/// * One finger at a time: a second simultaneous pointer is ignored, so a
///   resting palm or a second child's finger does not add strokes.
/// * Time is measured from [start] (when the prompt appears).
/// * Pressure is kept only when the device really reports it.
class WritingController extends ChangeNotifier {
  WritingController({Stopwatch? stopwatch}) : _clock = stopwatch ?? Stopwatch();

  final Stopwatch _clock;
  final List<List<StrokePoint>> _strokes = [];
  int? _activePointer;

  List<List<StrokePoint>> get strokes => List.unmodifiable(_strokes);

  bool get hasInk => _strokes.any((s) => s.isNotEmpty);

  /// Call when the prompt is shown.
  void start() {
    _clock
      ..reset()
      ..start();
  }

  void pointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    if (!_clock.isRunning) start();
    _strokes.add([_point(event)]);
    notifyListeners();
  }

  void pointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer || _strokes.isEmpty) return;
    _strokes.last.add(_point(event));
    notifyListeners();
  }

  void pointerUp(PointerEvent event) {
    if (event.pointer == _activePointer) _activePointer = null;
  }

  /// "Again": clear this prompt and restart its clock.
  void clear() {
    _strokes.clear();
    _activePointer = null;
    start();
    notifyListeners();
  }

  WritingSample toSample(String promptId, {required double width, required double height}) =>
      WritingSample(
        promptId: promptId,
        strokes: [for (final s in _strokes) List.of(s)],
        canvasWidth: width,
        canvasHeight: height,
      );

  StrokePoint _point(PointerEvent e) => StrokePoint(
        x: e.localPosition.dx,
        y: e.localPosition.dy,
        t: _clock.elapsedMilliseconds,
        p: e.pressureMax > e.pressureMin ? e.pressure : null,
      );
}
