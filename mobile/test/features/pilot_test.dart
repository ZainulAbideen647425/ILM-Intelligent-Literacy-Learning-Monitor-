// ROOM-02..03, PHONE-01, CONSENT-01, GRADE-01, NOISE-01: pilot features.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/audio/noise_meter.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/roster.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';
import 'package:ilm_mobile/features/roster/consent_form_screen.dart';
import 'package:ilm_mobile/features/tools/phone_check_screen.dart';
import 'package:ilm_mobile/features/tools/room_check_screen.dart';

import '../fakes.dart';
import '../helpers.dart';

void main() {
  final room = MockScreeningRepository.parseClass(
    File('assets/mock/class_3b.json').readAsStringSync(),
  );

  AppSession sessionWith({
    List<double> levels = const [-55, -52, -50],
    FakeSpeaker? speaker,
  }) => AppSession(
    auth: const MockAuthRepository(),
    pins: PinService(InMemoryPinStore()),
    screening: InMemoryScreeningRepository([room]),
    audioCaptureFactory: () => FakeAudioCapture(levelsToEmit: levels),
    speaker: speaker ?? FakeSpeaker(),
  );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  test(
    'NOISE-01 power average: quiet room passes, a talking class does not',
    () async {
      final quiet = NoiseMeter(
        FakeAudioCapture(levelsToEmit: const [-55, -50, -52]),
        duration: const Duration(milliseconds: 10),
      );
      await quiet.measure();
      expect(quiet.state, NoiseState.quiet);
      expect(quiet.averageDb, closeTo(-52, 1.5));
      quiet.dispose();

      final loud = NoiseMeter(
        FakeAudioCapture(levelsToEmit: const [-55, -25, -50]),
        duration: const Duration(milliseconds: 10),
      );
      await loud.measure();
      expect(loud.state, NoiseState.noisy, reason: 'one loud moment counts');
      loud.dispose();
    },
  );

  testWidgets('ROOM-02 a quiet room says ready; Continue returns the level', (
    tester,
  ) async {
    phone(tester);
    RoomCheck? result;
    await pumpIlmScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            key: const Key('open'),
            onPressed: () async =>
                result = await Navigator.of(context).push<RoomCheck>(
                  MaterialPageRoute(
                    builder: (_) =>
                        RoomCheckScreen(student: room.children.first),
                  ),
                ),
            child: const Text('open'),
          ),
        ),
      ),
      session: sessionWith(),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    final continueButton = find.descendant(
      of: find.byKey(const Key('room-continue')),
      matching: find.byType(ElevatedButton),
    );
    expect(tester.widget<ElevatedButton>(continueButton).enabled, isFalse);
    await tester.tap(find.byKey(const Key('room-check-button')));
    await tester.pumpAndSettle();
    expect(find.text('Quiet enough. Ready to start.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('room-continue')));
    await tester.pumpAndSettle();
    expect(result!.averageDb, lessThan(-40));
  });

  testWidgets('ROOM-03 a noisy room asks to move or use a headset', (
    tester,
  ) async {
    phone(tester);
    await pumpIlmScreen(
      tester,
      RoomCheckScreen(student: room.children.first),
      session: sessionWith(levels: const [-20, -18, -22]),
    );
    await tester.tap(find.byKey(const Key('room-check-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Too noisy. Move somewhere quieter, or use a headset.'),
      findsOneWidget,
    );
    expect(find.text('Continue anyway'), findsOneWidget);
  });

  testWidgets('PHONE-01 phone check finds a missing Urdu voice', (
    tester,
  ) async {
    phone(tester);
    final speaker = FakeSpeaker(voices: const {false});
    await pumpIlmScreen(
      tester,
      const PhoneCheckScreen(),
      session: sessionWith(levels: const [-30, -20], speaker: speaker),
    );
    await tester.tap(find.byKey(const Key('test-voice-en')));
    await tester.pumpAndSettle();
    expect(speaker.spoken, ['Hello! This is ILM.']);
    await tester.tap(find.byKey(const Key('heard-en')));
    await tester.pumpAndSettle();
    expect(find.text('Works'), findsOneWidget);

    await tester.tap(find.byKey(const Key('test-voice-ur')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No voice for this language'), findsOneWidget);
    await tester.tap(find.byKey(const Key('not-heard-ur')));
    await tester.pumpAndSettle();
    expect(find.text('Not working'), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const Key('test-mic')), 200);
    await tester.tap(find.byKey(const Key('test-mic')));
    await tester.pumpAndSettle();
    expect(find.text('The microphone hears you.'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('CONSENT-01 consent needs a name and the agree tick', (
    tester,
  ) async {
    phone(tester);
    ConsentRecord? record;
    final speaker = FakeSpeaker();
    await pumpIlmScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            key: const Key('open'),
            onPressed: () async =>
                record = await Navigator.of(context).push<ConsentRecord>(
                  MaterialPageRoute(
                    builder: (_) =>
                        const ConsentFormScreen(childName: 'Noor Fatima'),
                  ),
                ),
            child: const Text('open'),
          ),
        ),
      ),
      session: sessionWith(speaker: speaker),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(find.text('For Noor Fatima'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('consent-listen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('consent-listen')));
    await tester.pump();
    expect(speaker.spoken.single, startsWith('ILM is a short reading'));

    Future<void> save() async {
      await tester.ensureVisible(find.byKey(const Key('consent-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('consent-save')));
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byKey(const Key('consent-name')), 'Sara Bibi');
    await save();
    expect(record, isNull, reason: 'not agreed yet');
    await tester.ensureVisible(find.byKey(const Key('consent-agree')));
    await tester.tap(find.byKey(const Key('consent-agree')));
    await tester.pumpAndSettle();
    await save();
    expect(record!.parentName, 'Sara Bibi');
    expect(record!.relation, 'mother');
    expect(record!.language, 'en');
    final round = ConsentRecord.fromJson(record!.toJson());
    expect(round.parentName, 'Sara Bibi');
  });

  test('GRADE-01 Grade 1 is shorter: 4 words and no passages', () {
    const planner = PromptPlanner();
    final first = planner.planFor('c05', grade: 1);
    expect(first, hasLength(PromptPlanner.stepsFor(1)));
    expect(first, hasLength(13));
    expect(first.where((p) => p.task == PromptTask.dictation), hasLength(4));
    expect(first.where((p) => p.task == PromptTask.passage), isEmpty);
    final third = planner.planFor('c05', grade: 3);
    expect(third, hasLength(17));
    expect(planner.planFor('c05'), hasLength(17), reason: 'grade unknown');
  });
}
