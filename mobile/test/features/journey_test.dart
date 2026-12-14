// F2-TC-14..20: end-to-end teacher journey on a 390 x 844 phone (design size),
// fully offline with mock data.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:ilm_mobile/core/audio/voice_library.dart';
import 'package:ilm_mobile/core/models/teacher_checklist.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/child_session/child_session_screen.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';
import 'package:ilm_mobile/features/child_session/widgets/prompt_card.dart';
import 'package:ilm_mobile/features/register/class_register_screen.dart';
import 'package:ilm_mobile/features/result/result_screen.dart';
import 'package:ilm_mobile/shared/widgets/child_tile.dart';

import '../fakes.dart';

void main() {
  late AppSession session;

  setUp(() {
    session = AppSession(
      auth: const MockAuthRepository(),
      pins: PinService(InMemoryPinStore()),
      // Same sample data as the app, read once from disk (see
      // InMemoryScreeningRepository for why assets are not used here).
      screening: InMemoryScreeningRepository(
        [
          MockScreeningRepository.parseClass(
            File('assets/mock/class_3b.json').readAsStringSync(),
          ),
        ],
        results: MockScreeningRepository.parseResults(
          File('assets/mock/results_class_3b.json').readAsStringSync(),
        ),
      ),
      audioCaptureFactory: FakeAudioCapture.new,
      speaker: FakeSpeaker(),
    );
  });

  ScreeningPrompt currentPrompt(WidgetTester tester) =>
      tester.widget<PromptCard>(find.byType(PromptCard)).prompt;

  String? readingStatus(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('reading-status'))).data;

  /// Taps "Start with …"; answers the teacher checklist the first time a
  /// child starts (nothing of concern), then lands on the hand-over.
  Future<void> startNext(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('start-next')));
    await tester.pumpAndSettle();
    if (find.byKey(const Key('checklist')).evaluate().isNotEmpty) {
      for (final q in ChecklistQuestion.values) {
        final answer = q == ChecklistQuestion.understandsSpeech ? 'yes' : 'no';
        final key = find.byKey(Key('check-${q.wire}-$answer'));
        await tester.ensureVisible(key);
        await tester.pumpAndSettle();
        await tester.tap(key);
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('checklist-continue')));
      await tester.pumpAndSettle();
    }
    // Room check before every sitting.
    expect(find.byKey(const Key('room-check')), findsOneWidget);
    await tester.tap(find.byKey(const Key('room-check-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('room-continue')));
    await tester.pumpAndSettle();
  }

  /// Start → the practice circle → "I'm ready!" → the first real task.
  Future<void> beginTasks(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('begin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-done')));
    await tester.pumpAndSettle();
  }

  /// "Story time! Shhh…" before the first reading.
  Future<void> passQuietReminder(WidgetTester tester) async {
    expect(find.byKey(const Key('quiet-reminder')), findsOneWidget);
    await tester.tap(find.byKey(const Key('quiet-ready')));
    await tester.pumpAndSettle();
  }

  /// Writes on the canvas and taps Done for every dictation word.
  Future<void> writeAll(WidgetTester tester) async {
    for (var i = 0; i < PromptPlanner.dictationCount; i++) {
      expect(currentPrompt(tester).task, PromptTask.dictation);
      await tester.drag(
        find.byKey(const Key('writing-canvas')),
        const Offset(60, 40),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('done')));
      await tester.pumpAndSettle();
    }
  }

  /// One-at-a-time task: Start, the phone speaks each item (microphone off),
  /// the child answers and taps Next, then Done.
  Future<void> answerItems(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('items-start')));
    await tester.pumpAndSettle();
    final count = currentPrompt(tester).items.length;
    for (var i = 1; i <= count; i++) {
      expect(find.text('$i of $count'), findsOneWidget);
      expect(find.text('Your turn! Say it out loud.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('items-next')));
      await tester.pumpAndSettle();
    }
    expect(find.text('All done! Tap Done.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('done')));
    await tester.pumpAndSettle();
  }

  /// Records and finishes every spoken task, checking the battery order.
  Future<void> recordAll(WidgetTester tester) async {
    const order = [
      (PromptTask.phonological, Script.urdu),
      (PromptTask.phonological, Script.latin),
      (PromptTask.nonWordRepetition, Script.urdu),
      (PromptTask.nonWordRepetition, Script.latin),
      (PromptTask.letterSounds, Script.urdu),
      (PromptTask.letterSounds, Script.latin),
      (PromptTask.rapidNaming, Script.latin),
      (PromptTask.wordList, Script.urdu),
      (PromptTask.wordList, Script.latin),
      (PromptTask.passage, Script.urdu),
      (PromptTask.passage, Script.latin),
    ];
    for (final (task, script) in order) {
      // "Stretch time!" before the letter sounds.
      if (find.byKey(const Key('break')).evaluate().isNotEmpty) {
        expect(task, PromptTask.letterSounds);
        await tester.tap(find.byKey(const Key('break-done')));
        await tester.pumpAndSettle();
      }
      expect(currentPrompt(tester).kind, PromptKind.reading);
      expect(
        (currentPrompt(tester).task, currentPrompt(tester).script),
        (task, script),
      );
      if (task == PromptTask.phonological ||
          task == PromptTask.nonWordRepetition) {
        await answerItems(tester);
        continue;
      }
      await tester.ensureVisible(find.byKey(const Key('start-recording')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-recording')));
      await tester.pumpAndSettle();
      expect(readingStatus(tester), 'Listening…');
      expect(
        find.byKey(const Key('stop-recording')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('stop-recording')));
      await tester.pumpAndSettle();
      expect(readingStatus(tester), 'Recorded. Tap Done.');
      await tester.tap(find.byKey(const Key('done')));
      await tester.pumpAndSettle();
    }
  }

  /// Completes one full child session: hand-over, six dictation words
  /// (a stroke on the canvas each), eleven recordings, then the celebration.
  Future<void> completeSession(
    WidgetTester tester, {
    bool tapContinue = true,
  }) async {
    await beginTasks(tester);
    await writeAll(tester);
    await passQuietReminder(tester);
    // Eleven recordings: sound games, repeat after me, letter sounds, RAN,
    // word lists, passages.
    await recordAll(tester);
    // The "all done" celebration plays once; Continue saves the session.
    expect(find.byKey(const Key('celebrate-title')), findsOneWidget);
    if (!tapContinue) return;
    await tester.tap(find.byKey(const Key('celebrate-continue')));
    await tester.pumpAndSettle();
  }

  /// Plans the register would make for a child (first screening).
  List<String> planIds(String childId, {Set<String> avoid = const {}}) =>
      const PromptPlanner()
          .planFor(childId, avoid: avoid)
          .map((p) => p.id)
          .toList();

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(IlmApp(session: session));
    await tester.pumpAndSettle();
  }

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(find.byKey(ValueKey('pin-key-$d')).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> signIn(
    WidgetTester tester, {
    String email = 'teacher@school.pk',
    String password = 'classroom1',
  }) async {
    // Signed-out teachers start on the Jugnu welcome screen.
    if (find.byKey(const Key('go-log-in')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('go-log-in')));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byKey(const Key('email-field')), email);
    await tester.enterText(find.byKey(const Key('password-field')), password);
    await tester.tap(find.byKey(const Key('sign-in-button')));
    await tester.pumpAndSettle();
  }

  testWidgets('F2-TC-14 invalid sign-in shows a translated error', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester, email: 'not-an-email');
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(session.stage, SessionStage.signedOut);
  });

  testWidgets(
    'F2-TC-15 PIN set-up: mismatch restarts, match unlocks the register',
    (tester) async {
      await pumpApp(tester);
      await signIn(tester);
      expect(find.text('Create a 4-digit PIN'), findsOneWidget);

      await typePin(tester, '1234');
      expect(find.text('Enter the same PIN again'), findsOneWidget);
      await typePin(tester, '1235');
      expect(find.text('The PINs did not match. Try again.'), findsOneWidget);
      expect(find.text('Create a 4-digit PIN'), findsOneWidget);

      await typePin(tester, '1234');
      await typePin(tester, '1234');
      expect(find.byType(ClassRegisterScreen), findsOneWidget);
      expect(find.text('Class 3-B'), findsOneWidget);
      expect(find.text('7 saved offline'), findsOneWidget);
      expect(find.bySemanticsLabel('5 of 8 screened'), findsOneWidget);
    },
  );

  Future<void> toRegister(WidgetTester tester) async {
    await session.signIn('teacher@school.pk', 'classroom1');
    await session.createPin('1234');
    await pumpApp(tester);
    expect(find.byType(ClassRegisterScreen), findsOneWidget);
  }

  testWidgets('LAYOUT-01 phone: tools live in the side drawer', (tester) async {
    await toRegister(tester);
    expect(find.byKey(const Key('register-drawer')), findsNothing);
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-drawer')), findsOneWidget);
    expect(find.byKey(const Key('drawer-teacher')), findsOneWidget);
    expect(find.byKey(const Key('tool-phone-check')), findsOneWidget);
    expect(find.byKey(const Key('sign-out')), findsOneWidget);
  });

  testWidgets('LAYOUT-02 tablet: side rail, and results open beside the list', (
    tester,
  ) async {
    await session.signIn('teacher@school.pk', 'classroom1');
    await session.createPin('1234');
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(IlmApp(session: session));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-tablet')), findsOneWidget);
    expect(find.byKey(const Key('register-rail')), findsOneWidget);
    expect(find.byKey(const Key('menu')), findsNothing);
    expect(find.byKey(const Key('pick-child-pane')), findsOneWidget);

    await tester.tap(find.text('Areeba Khan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pick-child-pane')), findsNothing);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.byKey(const Key('result-back')), findsNothing);
    expect(find.byKey(const Key('register-rail')), findsOneWidget);
  });

  testWidgets('HELP-07 Ask Jugnu pops up over the register and closes', (
    tester,
  ) async {
    await toRegister(tester);
    await tester.tap(find.byKey(const Key('ask-jugnu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-popup')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('help-input')),
      'how do I pause',
    );
    await tester.tap(find.byKey(const Key('help-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-answer-pause')), findsOneWidget);
    await tester.tap(find.byKey(const Key('help-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-popup')), findsNothing);
    expect(find.byType(ClassRegisterScreen), findsOneWidget);
  });

  testWidgets('F2-TC-16 filters show the right tiles', (tester) async {
    await toRegister(tester);
    await tester.tap(find.text('Follow up · 2'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildTile), findsNWidgets(2));
    expect(find.text('Areeba Khan'), findsOneWidget);

    await tester.tap(find.text('Not yet · 3'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildTile), findsNWidgets(3));
    expect(find.text('Needs consent'), findsOneWidget);
  });

  testWidgets(
    'F2-TC-17 child mode cannot be left with back; teacher exits with PIN',
    (tester) async {
      await toRegister(tester);
      await startNext(tester);
      expect(find.byType(ChildSessionScreen), findsOneWidget);
      expect(find.text('Hand the phone to Noor'), findsOneWidget);

      // System back is blocked and asks for the teacher PIN instead.
      await tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(ChildSessionScreen), findsOneWidget);
      expect(find.text('Enter your PIN to leave the exercise'), findsOneWidget);

      await typePin(tester, '0000');
      expect(find.text('Wrong PIN. 4 tries left.'), findsOneWidget);
      expect(find.byType(ChildSessionScreen), findsOneWidget);

      await typePin(tester, '1234');
      expect(find.byType(ChildSessionScreen), findsNothing);
      expect(
        find.text('7 saved offline'),
        findsOneWidget,
        reason: 'exit does not save a session',
      );
    },
  );

  testWidgets('F2-TC-18 cancel keeps the child in the exercise', (
    tester,
  ) async {
    await toRegister(tester);
    await startNext(tester);
    await tester.tap(find.byKey(const Key('teacher-exit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel-exit')));
    await tester.pumpAndSettle();
    expect(find.byType(ChildSessionScreen), findsOneWidget);
  });

  testWidgets(
    'F2-TC-19 finishing all steps saves offline and moves to the next child',
    (tester) async {
      await toRegister(tester);
      await startNext(tester);
      await completeSession(tester);
      expect(find.byType(ClassRegisterScreen), findsOneWidget);
      expect(find.text('8 saved offline'), findsOneWidget);
      expect(
        find.text('Saved on this phone. It will sync later.'),
        findsOneWidget,
      );
      expect(find.text('Start with Taha'), findsOneWidget);

      // Let the snackbar finish so no timers are left pending.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'CELEB-05 back on the celebration saves, like Continue (no PIN asked)',
    (tester) async {
      await toRegister(tester);
      await startNext(tester);
      expect(find.byKey(const Key('handover-jugnu')), findsOneWidget);
      await completeSession(tester, tapContinue: false);
      await tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(ClassRegisterScreen), findsOneWidget);
      expect(find.text('8 saved offline'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'F2-TC-20 sign out, then sign in again asks for the PIN (lockout after 5)',
    (tester) async {
      await toRegister(tester);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sign-out')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('go-log-in')), findsOneWidget);

      await signIn(tester);
      expect(find.text('Enter your PIN'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await typePin(tester, '9999');
      }
      expect(find.text('Wrong PIN. 1 tries left.'), findsOneWidget);
      await typePin(tester, '9999');
      expect(find.text('Too many tries. Wait 30 seconds.'), findsOneWidget);
      expect(session.stage, SessionStage.locked);
    },
  );

  testWidgets('register meets tap-target, label and contrast guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await toRegister(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('PIN pad meets tap-target and label guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await signIn(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('register works in Urdu (RTL)', (tester) async {
    await toRegister(tester);
    await tester.tap(find.byKey(const Key('menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggle-language')));
    await tester.pumpAndSettle();
    expect(find.text('شروع کریں: Noor'), findsOneWidget);
    final context = tester.element(find.byType(ClassRegisterScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('F3-TC-10 Done stays disabled until the child writes', (
    tester,
  ) async {
    await toRegister(tester);
    await startNext(tester);
    await beginTasks(tester);
    // Noor (c05) gets her own plan; the first prompt is its first letter.
    final plan = planIds('c05');
    expect(currentPrompt(tester).id, plan[0]);
    expect(find.text('Listen and write'), findsOneWidget);
    await tester.tap(find.byKey(const Key('done')));
    await tester.pumpAndSettle();
    expect(currentPrompt(tester).id, plan[0], reason: 'no ink, no advance');

    await tester.drag(
      find.byKey(const Key('writing-canvas')),
      const Offset(40, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('again')));
    await tester.pumpAndSettle();
    expect(
      find.text('Use your finger'),
      findsOneWidget,
      reason: 'Again clears the canvas',
    );

    await tester.drag(
      find.byKey(const Key('writing-canvas')),
      const Offset(40, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('done')));
    await tester.pumpAndSettle();
    expect(currentPrompt(tester).id, plan[1]);
  });

  testWidgets('F3-TC-11 a too-quiet reading must be read again', (
    tester,
  ) async {
    session = AppSession(
      auth: const MockAuthRepository(),
      pins: PinService(InMemoryPinStore()),
      screening: session.screening,
      audioCaptureFactory: () =>
          FakeAudioCapture(levelsToEmit: const [-58, -52]),
      speaker: FakeSpeaker(),
    );
    await toRegister(tester);
    await startNext(tester);
    await beginTasks(tester);
    await writeAll(tester);
    await passQuietReminder(tester);
    expect(find.text('Sound games'), findsOneWidget);
    // Silence is a valid answer in the one-at-a-time tasks.
    for (var i = 0; i < 4; i++) {
      await answerItems(tester);
    }
    await tester.tap(find.byKey(const Key('break-done')));
    await tester.pumpAndSettle();
    expect(find.text('Say the sound of each letter'), findsOneWidget);
    await tester.tap(find.byKey(const Key('start-recording')));
    await tester.pumpAndSettle();
    expect(find.text('Listening…'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stop-recording')));
    await tester.pumpAndSettle();
    expect(
      find.text('We could not hear well. Move closer and read again.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('done')));
    await tester.pumpAndSettle();
    expect(
      find.byType(ChildSessionScreen),
      findsOneWidget,
      reason: 'cannot finish without a usable recording',
    );
  });

  testWidgets(
    'F3-TC-12 writing and reading steps meet tap-target and label guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await toRegister(tester);
      await startNext(tester);
      await beginTasks(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await writeAll(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await passQuietReminder(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'F4-TC-06 teacher opens a result from the register and adds a referral',
    (tester) async {
      await toRegister(tester);
      await tester.tap(find.byKey(const ValueKey('tile-c01')));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.text('Teacher only'), findsOneWidget);
      expect(find.byKey(const Key('result-signal')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-referral')),
        200,
      );
      await tester.ensureVisible(find.byKey(const Key('add-referral')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-referral')));
      await tester.pumpAndSettle();
      expect(find.text('On the referral list'), findsOneWidget);
      await tester.tap(find.byKey(const Key('result-back')));
      await tester.pumpAndSettle();
      expect(find.byType(ClassRegisterScreen), findsOneWidget);
    },
  );

  testWidgets('F4-TC-07 children not yet scored have no result to open', (
    tester,
  ) async {
    await toRegister(tester);
    await startNext(tester);
    await completeSession(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for result'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tile-c05')));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsNothing);
    expect(find.byType(ChildSessionScreen), findsNothing);
  });

  testWidgets(
    'F3-TC-20 the next child on the same phone gets different letters and passages',
    (tester) async {
      await toRegister(tester);
      await startNext(tester);
      final noorPlan = planIds('c05');
      await completeSession(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Taha (c08) is next; his plan avoids everything Noor just used.
      expect(find.text('Start with Taha'), findsOneWidget);
      await startNext(tester);
      await beginTasks(tester);
      final tahaPlan = planIds('c08', avoid: noorPlan.toSet());
      expect(currentPrompt(tester).id, tahaPlan[0]);
      expect(tahaPlan.toSet().intersection(noorPlan.toSet()), isEmpty);
    },
  );

  group('Jugnu in the session', () {
    testWidgets('JUGNU-S1 hand-over names the teacher; practice is not saved', (
      tester,
    ) async {
      await toRegister(tester);
      await startNext(tester);
      expect(find.text('Teacher is right here with you.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('begin')));
      await tester.pumpAndSettle();
      expect(find.text('Draw a circle with me!'), findsOneWidget);
      expect(find.text('Practice · not saved'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('writing-canvas')),
        const Offset(60, 40),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('practice-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('practice')), findsNothing);
      expect(currentPrompt(tester).id, planIds('c05').first);
      expect(
        find.text('Use your finger'),
        findsOneWidget,
        reason: 'practice ink does not carry over to the real canvas',
      );
    });

    testWidgets('JUGNU-S2 halfway cheer shows briefly, then leaves', (
      tester,
    ) async {
      await toRegister(tester);
      await startNext(tester);
      await beginTasks(tester);
      await writeAll(tester);
      // Halfway is the first spoken task, right after the quiet reminder.
      expect(find.byKey(const Key('quiet-reminder')), findsOneWidget);
      await tester.tap(find.byKey(const Key('quiet-ready')));
      // First frame starts the animation; then move to the "hold" part.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text("You're doing great!"), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text("You're doing great!"), findsNothing);
    });

    testWidgets('JUGNU-S3 quiet reminder comes before the first reading only', (
      tester,
    ) async {
      await toRegister(tester);
      await startNext(tester);
      await beginTasks(tester);
      await writeAll(tester);
      expect(find.text('Story time! Shhh…'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Jugnu with a finger on its lips'),
        findsOneWidget,
      );
      await passQuietReminder(tester);
      expect(currentPrompt(tester).kind, PromptKind.reading);
    });

    testWidgets('JUGNU-S4 microphone off shows Jugnu cupping its ear', (
      tester,
    ) async {
      session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        screening: session.screening,
        audioCaptureFactory: () => FakeAudioCapture(permission: false),
        speaker: FakeSpeaker(),
      );
      await toRegister(tester);
      await startNext(tester);
      await beginTasks(tester);
      await writeAll(tester);
      await passQuietReminder(tester);
      await tester.tap(find.byKey(const Key('items-start')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mic-off-jugnu')), findsOneWidget);
      expect(
        find.text('The microphone is off. Ask your teacher.'),
        findsOneWidget,
      );
    });

    testWidgets('JUGNU-R1 register greets the teacher and Jugnu gives a tip', (
      tester,
    ) async {
      await toRegister(tester);
      expect(find.text('Salaam, Teacher!'), findsOneWidget);
      expect(
        find.text('Teacher, 3 children left. Start with Noor?'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('register-jugnu')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('JUGNU-R2 saved-offline opens the sleeping Jugnu sheet', (
      tester,
    ) async {
      await toRegister(tester);
      await tester.tap(find.byKey(const Key('saved-offline-button')));
      await tester.pumpAndSettle();
      expect(find.text('7 sessions safe on this phone'), findsOneWidget);
      expect(find.bySemanticsLabel('Jugnu taking a short nap'), findsOneWidget);
    });
  });

  group('Pilot features', () {
    testWidgets('PAUSE-01 pause keeps finished steps; continue resumes there', (
      tester,
    ) async {
      await toRegister(tester);
      await startNext(tester);
      await beginTasks(tester);
      // Two dictation words, then the bell rings.
      for (var i = 0; i < 2; i++) {
        await tester.drag(
          find.byKey(const Key('writing-canvas')),
          const Offset(60, 40),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('done')));
        await tester.pumpAndSettle();
      }
      final plan = planIds('c05');
      expect(currentPrompt(tester).id, plan[2]);
      await tester.tap(find.byKey(const Key('teacher-exit')));
      await tester.pumpAndSettle();
      await typePin(tester, '1234');
      expect(find.byKey(const Key('exit-choice')), findsOneWidget);
      await tester.tap(find.byKey(const Key('exit-pause')));
      await tester.pumpAndSettle();
      expect(find.byType(ChildSessionScreen), findsNothing);
      expect(find.text('Continue with Noor'), findsOneWidget);
      expect(find.text('7 saved offline'), findsOneWidget);

      // Later: same plan, from the third word, no practice.
      await startNext(tester);
      expect(find.byKey(const Key('resume-note')), findsOneWidget);
      await tester.tap(find.byKey(const Key('begin')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('practice')), findsNothing);
      expect(currentPrompt(tester).id, plan[2]);
      for (var i = 2; i < PromptPlanner.dictationCount; i++) {
        await tester.drag(
          find.byKey(const Key('writing-canvas')),
          const Offset(60, 40),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('done')));
        await tester.pumpAndSettle();
      }
      await passQuietReminder(tester);
      await recordAll(tester);
      await tester.tap(find.byKey(const Key('celebrate-continue')));
      await tester.pumpAndSettle();
      expect(find.text('8 saved offline'), findsOneWidget);
    });

    testWidgets('TOOLS-01 tools open phone check, overview, uploads, tour', (
      tester,
    ) async {
      await toRegister(tester);
      Future<void> openTool(String key) async {
        await tester.tap(find.byKey(const Key('menu')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }

      await openTool('tool-overview');
      expect(find.byKey(const Key('class-overview')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('ov-follow-up-count'))).data,
        '2',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('ov-consent-count'))).data,
        '1',
      );
      await tester.tap(find.byKey(const Key('overview-back')));
      await tester.pumpAndSettle();

      await openTool('tool-sync');
      expect(find.text('7 sessions saved on this phone'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sync-back')));
      await tester.pumpAndSettle();

      await openTool('tool-tour');
      expect(find.text('Pick a child'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('tour-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('Read the result'), findsOneWidget);
      await tester.tap(find.byKey(const Key('tour-next')));
      await tester.pumpAndSettle();
      expect(find.byType(ClassRegisterScreen), findsOneWidget);
    });

    testWidgets('TOUR-01 a dot on the menu until the tour is opened', (
      tester,
    ) async {
      await toRegister(tester);
      expect(find.byKey(const Key('tools-badge')), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tool-tour')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour')), findsOneWidget);
      await tester.tap(find.byKey(const Key('tour-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tools-badge')), findsNothing);
      expect(await session.profiles.tourSeen(), isTrue);
    });

    testWidgets('VOICES-01 a teacher records a word; children hear it', (
      tester,
    ) async {
      final voices = MemoryVoiceLibrary();
      final speaker = FakeSpeaker();
      session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        screening: session.screening,
        audioCaptureFactory: FakeAudioCapture.new,
        speaker: speaker,
        voices: voices,
      );
      await toRegister(tester);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tool-voices')));
      await tester.pumpAndSettle();

      final urdu = allVoiceClips().where((c) => c.urdu).toList();
      final first = urdu.first;
      expect(find.text('0 of ${urdu.length} recorded'), findsOneWidget);
      // Tap to record, tap again to stop and keep it.
      await tester.tap(find.byKey(Key('voice-record-${first.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('voice-record-${first.id}')));
      await tester.pumpAndSettle();
      expect(voices.clips[first.id], '/tmp/ilm_voice_${first.id}.wav');
      expect(find.text('1 of ${urdu.length} recorded'), findsOneWidget);
      await tester.tap(find.byKey(Key('voice-play-${first.id}')));
      await tester.pumpAndSettle();
      expect(speaker.clips.last, first.id);
    });

    test('VOICES-02 every spoken word has a clip id the session uses', () {
      final clips = allVoiceClips();
      expect(clips.map((c) => c.id).toSet().length, clips.length);
      // Dictation, sound games and repeat-after-me, in both languages.
      expect(clips.where((c) => c.urdu), isNotEmpty);
      expect(clips.where((c) => !c.urdu), isNotEmpty);
      expect(clips.any((c) => c.id.startsWith('pa-ur-')), isTrue);
      expect(clips.any((c) => c.id.startsWith('nwr-en-')), isTrue);
    });

    testWidgets('ROOM-01 the room level travels with the session', (
      tester,
    ) async {
      await toRegister(tester);
      await startNext(tester);
      await completeSession(tester);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tool-sync')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sync-c05')), findsOneWidget);
      expect(find.textContaining('room -15 dB'), findsOneWidget);
    });
  });
}
