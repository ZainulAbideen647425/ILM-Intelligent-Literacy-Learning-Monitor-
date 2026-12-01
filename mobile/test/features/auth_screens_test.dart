// Jugnu welcome, log-in and sign-up screens.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/auth/auth_welcome_screen.dart';
import 'package:ilm_mobile/features/auth/pin_screen.dart';
import 'package:ilm_mobile/features/auth/sign_in_screen.dart';
import 'package:ilm_mobile/features/auth/sign_up_screen.dart';

void main() {
  late AppSession session;

  setUp(() {
    session = AppSession(
      auth: const MockAuthRepository(),
      pins: PinService(InMemoryPinStore()),
      screening: MockScreeningRepository(),
    );
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(IlmApp(session: session, initialLocale: locale));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('AUTH-01 welcome: Jugnu peeks, Sign up and Log in', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    expect(find.byType(AuthWelcomeScreen), findsOneWidget);
    expect(find.text("Let's light up some reading!"), findsOneWidget);
    expect(
      find.bySemanticsLabel('Jugnu peeking up to say hello'),
      findsOneWidget,
    );
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('AUTH-02 Log in opens, Back returns to welcome', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Welcome back!'), findsOneWidget);
    await tapKey(tester, 'auth-back');
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(AuthWelcomeScreen), findsOneWidget);
  });

  testWidgets('AUTH-03 sign-up checks the name, then goes to PIN set-up', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-sign-up');
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Ready to read together?'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('sign-up-email-field')),
      'saima@school.pk',
    );
    await tester.enterText(
      find.byKey(const Key('sign-up-password-field')),
      'classroom1',
    );
    await tapKey(tester, 'sign-up-button');
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(session.stage, SessionStage.signedOut);

    await tester.enterText(find.byKey(const Key('name-field')), 'Saima');
    await tapKey(tester, 'sign-up-button');
    expect(session.stage, SessionStage.createPin);
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(PinScreen), findsOneWidget);
    expect(find.text('Create a 4-digit PIN'), findsOneWidget);
  });

  testWidgets('AUTH-04 log-in success closes the auth screens', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'teacher@school.pk',
    );
    await tester.enterText(
      find.byKey(const Key('password-field')),
      'classroom1',
    );
    await tapKey(tester, 'sign-in-button');
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(PinScreen), findsOneWidget);
  });

  testWidgets('AUTH-05 switch between log-in and sign-up', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    // Back still lands on the welcome screen, not a stack of auth screens.
    await tapKey(tester, 'auth-back');
    expect(find.byType(AuthWelcomeScreen), findsOneWidget);
  });

  testWidgets('AUTH-06 school login, SMS and forgot password explain', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-sign-up');
    await tapKey(tester, 'school-login');
    expect(find.text('Coming soon. Use your email for now.'), findsWidgets);
    await tapKey(tester, 'sms-code');
    expect(find.text('Coming soon. Use your email for now.'), findsWidgets);
    // Let the message go so it does not cover the links below.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'forgot-password');
    expect(find.text('Ask your school admin to reset it.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  for (final screen in ['go-log-in', 'go-sign-up']) {
    testWidgets('AUTH-07 $screen screen meets accessibility guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await tapKey(tester, screen);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }

  testWidgets('AUTH-08 Urdu: welcome and sign-up are right-to-left', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('ur'));
    expect(find.text('آئیے پڑھائی کو روشن کریں!'), findsOneWidget);
    await tapKey(tester, 'go-sign-up');
    expect(find.text('مل کر پڑھنے کو تیار؟'), findsOneWidget);
    final context = tester.element(find.byType(SignUpScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
