// Teacher name (saved on the phone) and the Jugnu PIN screens.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/core/session/teacher_profile.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/shared/widgets/jugnu.dart';

void main() {
  group('teacher profile', () {
    test('PROFILE-01 readable name from an email', () {
      expect(
        TeacherProfile.nameFromEmail('saima.rehman@school.pk'),
        'Saima Rehman',
      );
      expect(TeacherProfile.nameFromEmail('teacher@school.pk'), 'Teacher');
      expect(TeacherProfile.nameFromEmail('ali_raza92@x.pk'), 'Ali Raza');
      expect(TeacherProfile.nameFromEmail('123@x.pk'), 'Teacher');
      expect(
        const TeacherProfile(name: 'Saima Rehman', email: 's@x.pk').firstName,
        'Saima',
      );
    });

    test('PROFILE-02 saved, read back and forgotten', () async {
      final profiles = TeacherProfiles(InMemoryPinStore());
      expect(await profiles.read(), isNull);
      await profiles.write(
        const TeacherProfile(name: 'Saima', email: 'saima@school.pk'),
      );
      final back = await profiles.read();
      expect(back!.name, 'Saima');
      expect(back.email, 'saima@school.pk');
      await profiles.clear();
      expect(await profiles.read(), isNull);
    });

    test('PROFILE-03 sign-up name is kept for the next log-in', () async {
      final session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        screening: MockScreeningRepository(),
      );
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
      expect(session.teacher!.name, 'Saima Rehman');
      session.signOut();
      expect(session.teacher, isNull);

      await session.signIn('saima@school.pk', 'classroom1');
      expect(session.teacher!.name, 'Saima Rehman', reason: 'same email');

      session.signOut();
      await session.signIn('ali.khan@school.pk', 'classroom1');
      expect(session.teacher!.name, 'Ali Khan', reason: 'new email');
    });
  });

  test('BADGE-01 Independence Day badge only around 14 August', () {
    expect(
      JugnuAccessory.forDate(DateTime(2027, 8, 14)),
      JugnuAccessory.independence,
    );
    expect(
      JugnuAccessory.forDate(DateTime(2027, 8, 13)),
      JugnuAccessory.independence,
    );
    expect(JugnuAccessory.forDate(DateTime(2027, 8, 16)), JugnuAccessory.none);
    expect(JugnuAccessory.forDate(DateTime(2027, 3, 14)), JugnuAccessory.none);
  });

  testWidgets('BADGE-02 every new pose and the badge paint', (tester) async {
    for (final pose in JugnuPose.values) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Jugnu(
              pose: pose,
              size: 120,
              accessory: JugnuAccessory.independence,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: pose.name);
    }
  });

  group('screens', () {
    late AppSession session;

    setUp(() {
      session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        screening: MockScreeningRepository(),
      );
    });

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

    testWidgets('PIN-01 create PIN: greeting, Jugnu covers its eyes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
      await pumpApp(tester);
      expect(find.text('Salaam, Saima!'), findsOneWidget);
      expect(find.text("I'm not looking!"), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Jugnu covering its eyes so it cannot see your PIN',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('pin-key-1')).last);
      await tester.pumpAndSettle();
      final jugnu = tester.widget<Jugnu>(find.byKey(const Key('pin-jugnu')));
      expect(jugnu.glow, greaterThan(0.15), reason: 'antenna fills');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('PIN-03 chip, Jugnu and keypad are centred on a phone', (
      tester,
    ) async {
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(IlmApp(session: session));
      await tester.pumpAndSettle();
      const middle = 1080 / 2.75 / 2;
      for (final finder in [
        find.byKey(const Key('teacher-chip')),
        find.byKey(const Key('pin-jugnu')),
        find.byKey(const Key('pin-mood')),
        find.byKey(const ValueKey('pin-key-5')).last,
      ]) {
        expect(tester.getCenter(finder).dx, closeTo(middle, 1));
      }
    });

    testWidgets('PIN-02 wrong PIN: "Hmm?"; too many: Jugnu naps', (
      tester,
    ) async {
      await session.signIn('teacher@school.pk', 'classroom1');
      await session.createPin('1234');
      session.lock();
      await pumpApp(tester);
      await typePin(tester, '0000');
      expect(find.text("Hmm? Let's try again."), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await typePin(tester, '0000');
      }
      expect(
        find.text('Jugnu is taking a short nap. Try again soon.'),
        findsOneWidget,
      );
      expect(
        tester.widget<Jugnu>(find.byKey(const Key('pin-jugnu'))).pose,
        JugnuPose.sleep,
      );
    });

    testWidgets('LOGIN-01 log-in remembers the teacher; "Not you?" forgets', (
      tester,
    ) async {
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
      session.signOut();
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('go-log-in')));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back, Saima!'), findsOneWidget);
      final email = tester.widget<TextField>(
        find.byKey(const Key('email-field')),
      );
      expect(email.controller!.text, 'saima@school.pk');

      await tester.tap(find.byKey(const Key('not-you')));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back!'), findsOneWidget);
      expect(email.controller!.text, isEmpty);
      expect(await session.profiles.read(), isNull);
    });
  });
}
