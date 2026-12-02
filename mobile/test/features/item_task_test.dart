// VOICE-01..04: the phone says each item with the microphone off, then
// records only the child's answer, one file per item.
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/child_session/item_task_controller.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';

import '../fakes.dart';

void main() {
  late FakeAudioCapture mic;
  late FakeSpeaker speaker;
  late ItemTaskController task;

  ItemTaskController make({List<double> levels = const [-20, -12, -18]}) {
    mic = FakeAudioCapture(levelsToEmit: levels);
    speaker = FakeSpeaker(recording: () => mic.recording);
    return ItemTaskController(
      prompt: PromptBank.englishRepeat.first,
      childId: 'c05',
      speaker: speaker,
      capture: mic,
    );
  }

  tearDown(() => task.dispose());

  test('VOICE-01 speaks each item with the mic off, then listens', () async {
    task = make();
    expect(task.state, ItemTaskState.ready);
    await task.start();
    expect(task.state, ItemTaskState.listening);
    expect(mic.recording, isTrue);
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero); // levels arrive
      await task.next();
    }
    expect(task.state, ItemTaskState.finished);
    expect(speaker.spoken, PromptBank.englishRepeat.first.items);
    expect(
      speaker.spokeWhileRecording,
      everyElement(isFalse),
      reason: 'the phone never speaks into the recording',
    );
    expect(task.answers.keys, [0, 1, 2, 3, 4]);
    expect(task.answers[0], '/tmp/ilm_c05_nwr-en-1_1.wav');
    expect(task.answers[4], '/tmp/ilm_c05_nwr-en-1_5.wav');
  });

  test('VOICE-02 saying nothing is kept as a gap, not an error', () async {
    task = make(levels: const [-58, -52]);
    await task.start();
    await Future<void>.delayed(Duration.zero);
    await task.next();
    expect(task.answers[0], isNull);
    expect(task.index, 1);
    expect(task.state, ItemTaskState.listening);
  });

  test(
    'VOICE-03 hear again repeats the same item; restart goes back',
    () async {
      task = make();
      await task.start();
      await task.hearAgain();
      expect(task.index, 0);
      expect(speaker.spoken, ['bep', 'bep']);
      expect(speaker.spokeWhileRecording, [false, false]);
      await task.restart();
      expect(task.state, ItemTaskState.ready);
      expect(mic.recording, isFalse);
      expect(task.answers, isEmpty);
    },
  );

  test('VOICE-04 no microphone permission stops the task', () async {
    mic = FakeAudioCapture(permission: false);
    speaker = FakeSpeaker();
    task = ItemTaskController(
      prompt: PromptBank.urduSoundGames.first,
      childId: 'c05',
      speaker: speaker,
      capture: mic,
    );
    await task.start();
    expect(task.state, ItemTaskState.permissionDenied);
  });
}
