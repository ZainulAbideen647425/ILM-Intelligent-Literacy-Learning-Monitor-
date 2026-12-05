// CHECK-01..04, TREND-01..03: the teacher checklist and "since last time".
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/models/models.dart';
import 'package:ilm_mobile/core/models/session_capture.dart';
import 'package:ilm_mobile/core/models/teacher_checklist.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/checklist/teacher_checklist_screen.dart';
import 'package:ilm_mobile/features/register/register_controller.dart';
import 'package:ilm_mobile/features/result/result_screen.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final room = MockScreeningRepository.parseClass(
    File('assets/mock/class_3b.json').readAsStringSync(),
  );
  final results = MockScreeningRepository.parseResults(
    File('assets/mock/results_class_3b.json').readAsStringSync(),
  );
  Child child(String id) => room.children.firstWhere((c) => c.id == id);

  late RegisterController controller;

  setUp(() async {
    controller = RegisterController(
      repository: InMemoryScreeningRepository([room], results: results),
      classId: room.id,
    );
    await controller.load();
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  Future<void> answer(WidgetTester tester, String q, String a) async {
    final key = find.byKey(Key('check-$q-$a'));
    await tester.ensureVisible(key);
    await tester.pumpAndSettle();
    await tester.tap(key);
    await tester.pump();
  }

  test('CHECK-01 cautions follow the answers; JSON uses wire names', () {
    const none = TeacherChecklist({
      ChecklistQuestion.vision: ChecklistAnswer.no,
      ChecklistQuestion.hearing: ChecklistAnswer.no,
      ChecklistQuestion.missedSchool: ChecklistAnswer.no,
      ChecklistQuestion.newLanguage: ChecklistAnswer.no,
      ChecklistQuestion.understandsSpeech: ChecklistAnswer.yes,
      ChecklistQuestion.familyHistory: ChecklistAnswer.unsure,
    });
    expect(none.isComplete, isTrue);
    expect(none.cautions, isEmpty);
    final worried = none
        .withAnswer(ChecklistQuestion.hearing, ChecklistAnswer.unsure)
        .withAnswer(ChecklistQuestion.missedSchool, ChecklistAnswer.yes)
        .withAnswer(ChecklistQuestion.understandsSpeech, ChecklistAnswer.no);
    expect(worried.cautions, [
      ChecklistCaution.checkSenses,
      ChecklistCaution.missedSchool,
      ChecklistCaution.broaderLanguage,
    ]);
    expect(worried.toJson()['missed_school'], 'yes');
    expect(worried.toJson()['understands_speech'], 'no');

    final capture = SessionCapture(
      childId: 'c05',
      startedAt: DateTime.utc(2026, 12, 3),
      writing: const [],
    ).withChecklist(worried);
    expect(
      (capture.toJson()['teacher_checklist']! as Map)['hearing'],
      'unsure',
    );
  });

  testWidgets('CHECK-02 Continue waits for all six answers', (tester) async {
    phone(tester);
    TeacherChecklist? returned;
    await pumpIlmScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const Key('open'),
              onPressed: () async {
                returned = await Navigator.of(context).push<TeacherChecklist>(
                  MaterialPageRoute(
                    builder: (_) =>
                        TeacherChecklistScreen(student: child('c05')),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    expect(
      find.text('Does Noor seem to have trouble hearing you?'),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    Future<void> tapContinue() async {
      await tester.tap(find.byKey(const Key('checklist-continue')));
      await tester.pumpAndSettle();
    }

    for (final q in ChecklistQuestion.values.take(5)) {
      await answer(tester, q.wire, 'no');
    }
    await tapContinue();
    expect(returned, isNull, reason: 'one question still open');
    await answer(tester, 'family_history', 'unsure');
    await tapContinue();
    expect(returned, isNotNull);
    expect(returned![ChecklistQuestion.familyHistory], ChecklistAnswer.unsure);
  });

  Future<void> pumpResult(WidgetTester tester, String id) async {
    phone(tester);
    await pumpIlmScreen(
      tester,
      ResultScreen(
        student: child(id),
        classRoom: room,
        result: results[id]!,
        controller: controller,
      ),
    );
  }

  testWidgets('CHECK-03 checklist cautions show on the result', (tester) async {
    controller.setChecklist(
      'c01',
      const TeacherChecklist({
        ChecklistQuestion.vision: ChecklistAnswer.yes,
        ChecklistQuestion.hearing: ChecklistAnswer.no,
        ChecklistQuestion.missedSchool: ChecklistAnswer.no,
        ChecklistQuestion.newLanguage: ChecklistAnswer.yes,
        ChecklistQuestion.understandsSpeech: ChecklistAnswer.yes,
        ChecklistQuestion.familyHistory: ChecklistAnswer.no,
      }),
    );
    await pumpResult(tester, 'c01');
    expect(find.byKey(const Key('caution-card')), findsOneWidget);
    expect(
      find.text('• Check eyesight and hearing before any referral.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('caution-newLanguage')), findsOneWidget);
    expect(find.byKey(const Key('caution-missedSchool')), findsNothing);
  });

  testWidgets('CHECK-04 without a checklist the result asks for one', (
    tester,
  ) async {
    await pumpResult(tester, 'c03');
    expect(find.byKey(const Key('caution-card')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('edit-checklist')),
      200,
    );
    expect(find.text('Answer the teacher checklist'), findsOneWidget);
  });

  testWidgets('TREND-01 still showing after teaching suggests a referral', (
    tester,
  ) async {
    expect(results['c01']!.trend, ScreeningTrend.stillShowing);
    await pumpResult(tester, 'c01');
    expect(find.text('Since the last screening (15/9/2026)'), findsOneWidget);
    expect(find.text('Spelling: Many → Many'), findsOneWidget);
    expect(find.byKey(const Key('trend-stillShowing')), findsOneWidget);
  });

  testWidgets('TREND-02 better than last time says keep teaching', (
    tester,
  ) async {
    expect(results['c02']!.trend, ScreeningTrend.improving);
    await pumpResult(tester, 'c02');
    expect(find.byKey(const Key('trend-improving')), findsOneWidget);
  });

  testWidgets('TREND-03 a first follow-up asks to screen again first', (
    tester,
  ) async {
    expect(results['c07']!.trend, ScreeningTrend.firstTime);
    await pumpResult(tester, 'c07');
    expect(find.byKey(const Key('trend-firstTime')), findsOneWidget);
    // All clear with no history needs no trend card.
    await pumpResult(tester, 'c03');
    expect(find.byKey(const Key('trend-card')), findsNothing);
  });
}
