// F4-TC-01..05, 08..09: results, the teacher-only result screen and next steps.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/models/models.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/register/register_controller.dart';
import 'package:ilm_mobile/features/result/result_screen.dart';
import 'package:ilm_mobile/shared/widgets/result_widgets.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final room = MockScreeningRepository.parseClass(
    File('assets/mock/class_3b.json').readAsStringSync(),
  );
  final results = MockScreeningRepository.parseResults(
    File('assets/mock/results_class_3b.json').readAsStringSync(),
  );

  late RegisterController controller;

  setUp(() async {
    controller = RegisterController(
      repository: InMemoryScreeningRepository([room], results: results),
      classId: room.id,
    );
    await controller.load();
  });

  Child child(String id) => room.children.firstWhere((c) => c.id == id);

  Future<void> pumpResult(
    WidgetTester tester,
    String childId, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpIlmScreen(
      tester,
      ResultScreen(
        student: child(childId),
        classRoom: room,
        result: results[childId]!,
        controller: controller,
      ),
      locale: locale,
    );
  }

  test(
    'F4-TC-01 results parse from the contract shape; at most 3 observations',
    () {
      expect(results.keys, containsAll(['c01', 'c02', 'c03', 'c04', 'c07']));
      expect(results['c01']!.signal, Signal.followUp);
      expect(results['c01']!.writingLevel, Level.many);
      expect(results['c04']!.observations, isEmpty);
      for (final r in results.values) {
        expect(r.observations.length, lessThanOrEqualTo(3));
      }
    },
  );

  group('F4-TC-02 each signal shows its label, note and word gauges', () {
    const cases = {
      'c01': (
        'Follow up',
        'Worth a closer look by a specialist. A screening, not a diagnosis.',
      ),
      'c02': (
        'Watch',
        'Keep an eye on this and screen again later. A screening, not a diagnosis.',
      ),
      'c03': (
        'All clear',
        'Nothing that needs follow-up right now. A screening, not a diagnosis.',
      ),
    };
    cases.forEach((id, expected) {
      testWidgets(id, (tester) async {
        await pumpResult(tester, id);
        expect(
          tester.widget<Text>(find.byKey(const Key('result-signal'))).data,
          expected.$1,
        );
        expect(find.text(expected.$2), findsOneWidget);
        // Word-only gauges (no numbers); their screen-reader labels are
        // covered by F1-TC-22.
        expect(
          find.descendant(
            of: find.byType(LevelGauge),
            matching: find.textContaining(RegExp(r'^(Many|Some|Few)$')),
          ),
          findsNWidgets(2),
        );
      });
    });
  });

  testWidgets(
    'F4-TC-03 add to referral list once; button then shows the state',
    (tester) async {
      await pumpResult(tester, 'c01');
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-referral')),
        200,
      );
      await tester.ensureVisible(find.byKey(const Key('add-referral')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-referral')));
      await tester.pumpAndSettle();
      expect(controller.referralOf('c01'), ReferralStatus.meetParents);
      expect(find.text('On the referral list'), findsOneWidget);
      final button = tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byKey(const Key('add-referral')),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.enabled, isFalse);
    },
  );

  testWidgets('BAT-07 a handwriting note shows apart from the reading signal', (
    tester,
  ) async {
    expect(results['c02']!.handwritingNote, isTrue);
    expect(results['c01']!.handwritingNote, isFalse);
    await pumpResult(tester, 'c02');
    expect(find.byKey(const Key('handwriting-note')), findsOneWidget);
    expect(find.text('Handwriting note'), findsOneWidget);
    expect(find.text('Spelling'), findsOneWidget);
    await pumpResult(tester, 'c01');
    expect(find.byKey(const Key('handwriting-note')), findsNothing);
  });

  testWidgets('F4-TC-04 rescreen later toggles on and off', (tester) async {
    await pumpResult(tester, 'c02');
    await tester.scrollUntilVisible(find.byKey(const Key('rescreen')), 200);
    await tester.ensureVisible(find.byKey(const Key('rescreen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rescreen')));
    await tester.pumpAndSettle();
    expect(find.text('Rescreen planned'), findsOneWidget);
    expect(controller.isRescreenPlanned('c02'), isTrue);
    await tester.tap(find.byKey(const Key('rescreen')));
    await tester.pumpAndSettle();
    expect(controller.isRescreenPlanned('c02'), isFalse);
  });

  testWidgets('F4-TC-05 a note is saved, shown, and cleared when emptied', (
    tester,
  ) async {
    await pumpResult(tester, 'c07');
    await tester.scrollUntilVisible(find.byKey(const Key('add-note')), 200);
    await tester.ensureVisible(find.byKey(const Key('add-note')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-note')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('note-field')),
      '  Parents meeting on Friday  ',
    );
    await tester.tap(find.byKey(const Key('save-note')));
    await tester.pumpAndSettle();
    expect(controller.noteOf('c07'), 'Parents meeting on Friday');
    expect(find.text('Parents meeting on Friday'), findsOneWidget);

    controller.setNote('c07', '   ');
    expect(controller.noteOf('c07'), isNull);
  });

  testWidgets('F4-TC-08 result screen in Urdu: RTL, Urdu observations', (
    tester,
  ) async {
    await pumpResult(tester, 'c01', locale: const Locale('ur'));
    expect(find.text('صرف استاد کے لیے'), findsOneWidget);
    expect(find.text('کئی حروف میں ب اور پ آپس میں ملا دیے'), findsOneWidget);
    final context = tester.element(find.byType(ResultScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets(
    'F4-TC-09 result screen meets tap-target, label and contrast guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pumpResult(tester, 'c01');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );
}
