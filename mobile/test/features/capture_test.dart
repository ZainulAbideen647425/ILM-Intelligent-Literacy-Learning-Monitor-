// F3-TC-01..09: handwriting capture, reading recorder and the session payload.
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/models/session_capture.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';
import 'package:ilm_mobile/features/child_session/reading_controller.dart';
import 'package:ilm_mobile/features/child_session/writing_controller.dart';

import '../fakes.dart';

PointerDownEvent down(
  int pointer,
  double x,
  double y, {
  double pressure = 1,
  double min = 1,
  double max = 1,
}) => PointerDownEvent(
  pointer: pointer,
  position: Offset(x, y),
  pressure: pressure,
  pressureMin: min,
  pressureMax: max,
);

PointerMoveEvent move(
  int pointer,
  double x,
  double y, {
  double pressure = 1,
  double min = 1,
  double max = 1,
}) => PointerMoveEvent(
  pointer: pointer,
  position: Offset(x, y),
  pressure: pressure,
  pressureMin: min,
  pressureMax: max,
);

void main() {
  group('WritingController', () {
    test('F3-TC-01 records strokes with coordinates and rising time', () async {
      final c = WritingController()..start();
      c.pointerDown(down(1, 10, 20));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      c.pointerMove(move(1, 15, 25));
      c.pointerUp(const PointerUpEvent(pointer: 1));
      c.pointerDown(down(2, 40, 40));
      c.pointerUp(const PointerUpEvent(pointer: 2));

      expect(c.strokes, hasLength(2));
      expect(c.strokes.first, hasLength(2));
      expect(c.strokes.first.first.x, 10);
      expect(c.strokes.first.last.y, 25);
      expect(
        c.strokes.first.last.t,
        greaterThanOrEqualTo(c.strokes.first.first.t),
      );
      expect(c.hasInk, isTrue);
    });

    test('F3-TC-02 pressure is kept only when the device reports a range', () {
      final c = WritingController()..start();
      c.pointerDown(down(1, 0, 0)); // budget phone: min == max
      c.pointerUp(const PointerUpEvent(pointer: 1));
      c.pointerDown(down(2, 0, 0, pressure: 0.42, min: 0, max: 1)); // stylus
      expect(c.strokes.first.first.p, isNull);
      expect(c.strokes.last.first.p, closeTo(0.42, 1e-9));
    });

    test(
      'F3-TC-03 a second finger during a stroke is ignored (palm rejection)',
      () {
        final c = WritingController()..start();
        c.pointerDown(down(1, 0, 0));
        c.pointerDown(down(2, 50, 50));
        c.pointerMove(move(2, 60, 60));
        c.pointerMove(move(1, 5, 5));
        expect(c.strokes, hasLength(1));
        expect(c.strokes.single.map((p) => p.x), [0, 5]);
      },
    );

    test('F3-TC-04 Again clears the prompt', () {
      final c = WritingController()..start();
      c.pointerDown(down(1, 0, 0));
      c.clear();
      expect(c.hasInk, isFalse);
      expect(c.strokes, isEmpty);
    });
  });

  group('ReadingController', () {
    test('F3-TC-05 records when the voice is loud enough', () async {
      final mic = FakeAudioCapture(levelsToEmit: const [-30, -14, -22]);
      final r = ReadingController(mic);
      await r.startRecording('a.wav');
      await Future<void>.delayed(Duration.zero);
      expect(r.state, ReadingState.recording);
      expect(r.peak, -14);
      expect(r.meter, closeTo((-22 + 60) / 60, 1e-9));
      await r.stopRecording();
      expect(r.state, ReadingState.recorded);
      expect(r.hasUsableRecording, isTrue);
      expect(r.audioPath, '/tmp/a.wav');
      r.dispose();
      expect(mic.disposed, isTrue);
    });

    test(
      'F3-TC-06 too-quiet recording is rejected (boundary -45 dBFS)',
      () async {
        final quiet = ReadingController(
          FakeAudioCapture(levelsToEmit: const [-60, -46]),
        );
        await quiet.startRecording('q.wav');
        await Future<void>.delayed(Duration.zero);
        await quiet.stopRecording();
        expect(quiet.state, ReadingState.tooQuiet);
        expect(quiet.hasUsableRecording, isFalse);

        final edge = ReadingController(
          FakeAudioCapture(levelsToEmit: const [-45]),
        );
        await edge.startRecording('e.wav');
        await Future<void>.delayed(Duration.zero);
        await edge.stopRecording();
        expect(edge.state, ReadingState.recorded);
      },
    );

    test(
      'F3-TC-07 no microphone permission is reported, not crashed',
      () async {
        final r = ReadingController(FakeAudioCapture(permission: false));
        await r.startRecording('x.wav');
        expect(r.state, ReadingState.permissionDenied);
        expect(r.hasUsableRecording, isFalse);
      },
    );

    test('F3-TC-08 Again discards the recording', () async {
      final r = ReadingController(FakeAudioCapture());
      await r.startRecording('a.wav');
      await Future<void>.delayed(Duration.zero);
      await r.stopRecording();
      r.reset();
      expect(r.state, ReadingState.idle);
      expect(r.audioPath, isNull);
    });
  });

  test('F3-TC-09 session payload matches the API contract shape', () {
    final capture = SessionCapture(
      childId: 'c05',
      startedAt: DateTime.utc(2026, 12, 1, 9),
      writing: const [
        WritingSample(
          promptId: 'w-ur-be',
          canvasWidth: 320,
          canvasHeight: 240,
          strokes: [
            [
              StrokePoint(x: 1.234, y: 2, t: 0),
              StrokePoint(x: 3, y: 4, t: 16, p: 0.5),
            ],
          ],
        ),
      ],
      readingPromptId: 'r-ur-1',
      readingAudioPath: '/tmp/r.wav',
    );
    final json =
        jsonDecode(jsonEncode(capture.toJson())) as Map<String, Object?>;
    expect(
      json.keys,
      containsAll([
        'child_id',
        'started_at',
        'writing',
        'reading_prompt_id',
        'reading_audio_path',
      ]),
    );
    final sample = (json['writing']! as List).single as Map<String, Object?>;
    expect(
      sample.keys,
      containsAll(['prompt_id', 'canvas_width', 'canvas_height', 'strokes']),
    );
    final point =
        ((sample['strokes']! as List).single as List).first
            as Map<String, Object?>;
    expect(point, {'x': 1.2, 'y': 2.0, 't': 0, 'p': null});
    expect(capture.writing.single.pointCount, 2);
  });

  test('prompt set: 5 writing prompts then 1 reading passage', () {
    final kinds = ScreeningPrompts.standard.map((p) => p.kind).toList();
    expect(kinds.where((k) => k == PromptKind.writing), hasLength(5));
    expect(kinds.last, PromptKind.reading);
    expect(
      ScreeningPrompts.standard.map((p) => p.id).toSet(),
      hasLength(ScreeningPrompts.standard.length),
    );
  });
}
