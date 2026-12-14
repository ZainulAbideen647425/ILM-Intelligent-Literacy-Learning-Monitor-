// Teachers add their own classes and students (saved on the phone).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:ilm_mobile/core/models/models.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/roster.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/roster/add_class_screen.dart';
import 'package:ilm_mobile/features/roster/manage_students_screen.dart';

void main() {
  group('roster data', () {
    test('ROSTER-01 classes are saved on the phone and read back', () async {
      final store = InMemoryPinStore();
      final roster = Roster(store);
      await roster.load();
      final c = await roster.addClass(grade: 4, section: ' c ', medium: 'en');
      expect(c.name, 'Class 4-C');
      expect(c.nameUr, 'جماعت 4-C');
      expect(roster.hasClass(4, 'c'), isTrue);
      expect(roster.hasClass(4, 'D'), isFalse);

      final again = Roster(store);
      await again.load();
      expect(again.classes.single.name, 'Class 4-C');
      expect(again.classes.single.medium, 'en');
    });

    test(
      'ROSTER-02 a child can be screened only with consent AND assent',
      () async {
        final roster = Roster(InMemoryPinStore());
        final c = await roster.addClass(grade: 2, section: 'A');
        final both = await roster.addStudent(
          c.id,
          name: ' Ali  Raza ',
          rollNumber: '12',
          hand: WritingHand.left,
          parentConsent: true,
          childAssent: true,
        );
        final onlyParent = await roster.addStudent(
          c.id,
          name: 'Sana',
          parentConsent: true,
        );
        expect(both.name, 'Ali Raza');
        expect(both.toChild().hasConsent, isTrue);
        expect(both.toChild().signal, Signal.notYet);
        expect(onlyParent.toChild().hasConsent, isFalse);
        final room = roster.classById(c.id)!.toClassRoom();
        expect(room.total, 2);
        expect(room.nextChild!.id, both.id);
      },
    );

    test('ROSTER-03 quick add: one name per line or comma', () {
      expect(Roster.splitNames('Ali\n\n  Sana   Khan \nBilal, Hira، Zara'), [
        'Ali',
        'Sana Khan',
        'Bilal',
        'Hira',
        'Zara',
      ]);
      expect(Roster.splitNames('  \n '), isEmpty);
    });

    test('ROSTER-04 edit and remove students; remove a class', () async {
      final roster = Roster(InMemoryPinStore());
      final c = await roster.addClass(grade: 1, section: 'B');
      final n = await roster.addMany(c.id, 'Ali\nSana', parentConsent: true);
      expect(n, 2);
      final ali = roster.classById(c.id)!.students.first;
      expect(ali.childAssent, isFalse);
      await roster.updateStudent(c.id, ali.copyWith(childAssent: true));
      expect(roster.classById(c.id)!.students.first.canScreen, isTrue);
      await roster.removeStudent(c.id, ali.id);
      expect(roster.classById(c.id)!.students.single.name, 'Sana');
      await roster.removeClass(c.id);
      expect(roster.classes, isEmpty);
    });

    test(
      'ROSTER-05 own classes come from the phone, others from samples',
      () async {
        final roster = Roster(InMemoryPinStore());
        final c = await roster.addClass(grade: 3, section: 'A');
        final base = InMemoryScreeningRepository([
          const ClassRoom(
            id: 'class-3b',
            name: 'Class 3-B',
            nameUr: '',
            children: [],
          ),
        ]);
        final repo = RosterAwareRepository(base, roster);
        expect((await repo.getClass(c.id)).name, 'Class 3-A');
        expect((await repo.getClass('class-3b')).name, 'Class 3-B');
      },
    );
  });

  group('screens', () {
    late AppSession session;

    setUp(() async {
      session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        // Sample data read from disk (the asset bundle can stall widget
        // tests; see InMemoryScreeningRepository).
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
      );
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
      await session.createPin('1234');
    });

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(IlmApp(session: session));
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<void> createClass(
      WidgetTester tester,
      int grade,
      String section,
    ) async {
      await tapKey(tester, 'switch-class');
      expect(find.byKey(const Key('class-picker')), findsOneWidget);
      await tapKey(tester, 'add-class');
      expect(find.byType(AddClassScreen), findsOneWidget);
      await tapKey(tester, 'grade-$grade');
      await tapKey(tester, 'section-$section');
      expect(find.text('Class $grade-$section'), findsOneWidget);
      await tapKey(tester, 'save-class');
    }

    testWidgets('ROSTER-06 create a class, add a student, start screening', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text('Class 3-B'), findsWidgets);
      expect(
        find.byKey(const Key('manage-students')),
        findsNothing,
        reason: 'the sample class cannot be edited',
      );

      await createClass(tester, 4, 'C');
      expect(find.text('Class 4-C'), findsOneWidget);
      expect(find.byKey(const Key('empty-class')), findsOneWidget);
      expect(find.text('No students yet'), findsOneWidget);

      await tapKey(tester, 'empty-add-students');
      expect(find.byType(ManageStudentsScreen), findsOneWidget);
      await tapKey(tester, 'add-student');
      expect(find.text("Enter the student's name."), findsOneWidget);

      await tester.enterText(find.byKey(const Key('student-name')), 'Ali Raza');
      await tester.enterText(find.byKey(const Key('student-roll')), '7');
      await tapKey(tester, 'student-consent');
      await tapKey(tester, 'student-assent');
      await tapKey(tester, 'add-student');
      expect(find.text('Ali Raza'), findsOneWidget);
      expect(find.textContaining('Roll 7'), findsOneWidget);
      expect(find.textContaining('Ready to screen'), findsOneWidget);

      await tapKey(tester, 'students-back');
      expect(find.byKey(const Key('empty-class')), findsNothing);
      expect(find.text('Start with Ali'), findsOneWidget);
      // Students sits in the side drawer for a class the teacher added.
      await tapKey(tester, 'menu');
      expect(find.byKey(const Key('manage-students')), findsOneWidget);
    });

    testWidgets('ROSTER-07 without consent the child cannot start', (
      tester,
    ) async {
      await pumpApp(tester);
      await createClass(tester, 2, 'A');
      await tapKey(tester, 'empty-add-students');
      await tester.enterText(find.byKey(const Key('student-name')), 'Sana');
      await tapKey(tester, 'add-student');
      expect(find.textContaining('Needs consent'), findsOneWidget);
      await tapKey(tester, 'students-back');
      expect(find.byKey(const Key('start-next')), findsNothing);
      expect(find.byKey(const Key('needs-consent')), findsOneWidget);
    });

    testWidgets('ROSTER-08 quick add many names', (tester) async {
      await pumpApp(tester);
      await createClass(tester, 5, 'B');
      await tapKey(tester, 'empty-add-students');
      await tester.enterText(
        find.byKey(const Key('many-names')),
        'Ali\nSana Khan\n\nBilal',
      );
      await tapKey(tester, 'many-consent');
      await tapKey(tester, 'add-many');
      expect(find.text('Added 3 students'), findsOneWidget);
      expect(find.text('In this class (3)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('ROSTER-09 edit and remove a student', (tester) async {
      await pumpApp(tester);
      await createClass(tester, 1, 'A');
      await tapKey(tester, 'empty-add-students');
      await tester.enterText(find.byKey(const Key('student-name')), 'Hira');
      await tapKey(tester, 'add-student');
      final id = session.roster.classes.single.students.single.id;

      await tapKey(tester, 'edit-$id');
      await tester.enterText(find.byKey(const Key('edit-name')), 'Hira Malik');
      await tapKey(tester, 'edit-consent');
      await tapKey(tester, 'edit-assent');
      await tapKey(tester, 'save-student');
      expect(find.text('Hira Malik'), findsOneWidget);
      expect(session.roster.classes.single.students.single.canScreen, isTrue);

      await tapKey(tester, 'edit-$id');
      await tapKey(tester, 'remove-student');
      expect(find.text('Hira Malik'), findsNothing);
      expect(find.text('In this class (0)'), findsOneWidget);
    });

    testWidgets('ROSTER-10 duplicate class is refused; switch back to sample', (
      tester,
    ) async {
      await pumpApp(tester);
      await createClass(tester, 3, 'A');
      await createClass(tester, 3, 'A');
      expect(find.text('This class is already on your phone.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapKey(tester, 'switch-class');
      await tapKey(tester, 'pick-${AppSession.sampleClassId}');
      expect(session.classId, AppSession.sampleClassId);
      expect(find.text('Class 3-B'), findsWidgets);
      expect(find.byKey(const Key('start-next')), findsOneWidget);
    });

    testWidgets('ROSTER-11 remove a class goes back to the sample class', (
      tester,
    ) async {
      await pumpApp(tester);
      await createClass(tester, 4, 'A');
      await tapKey(tester, 'empty-add-students');
      await tapKey(tester, 'remove-class');
      await tapKey(tester, 'confirm-remove-class');
      expect(session.roster.classes, isEmpty);
      expect(session.classId, AppSession.sampleClassId);
      expect(find.byType(ManageStudentsScreen), findsNothing);
    });

    testWidgets('ROSTER-12 screens meet accessibility guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await createClass(tester, 2, 'B');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tapKey(tester, 'empty-add-students');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
