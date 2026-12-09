// Jugnu welcome and log-in screens. Accounts come from the school admin,
// so there is no sign-up in the app.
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

  testWidgets(
    'AUTH-01 welcome: Jugnu peeks, Log in only (admin gives accounts)',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      expect(find.byType(AuthWelcomeScreen), findsOneWidget);
      expect(find.text("Let's light up some reading!"), findsOneWidget);
      expect(
        find.bySemanticsLabel('Jugnu peeking up to say hello'),
        findsOneWidget,
      );
      expect(find.text('Sign up'), findsNothing);
      expect(find.text('Log in'), findsOneWidget);
      expect(
        find.text('Your school admin gives you your email and password.'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );

  testWidgets('AUTH-02 Log in opens, Back returns to welcome', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Welcome back!'), findsOneWidget);
    await tapKey(tester, 'auth-back');
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(AuthWelcomeScreen), findsOneWidget);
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

  testWidgets('AUTH-05 log-in has no sign-up link; admin note shown', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    expect(find.text('Sign up'), findsNothing);
    expect(find.byKey(const Key('login-from-admin')), findsOneWidget);
  });

  testWidgets('AUTH-06 forgot password explains', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'go-log-in');
    await tapKey(tester, 'forgot-password');
    expect(find.text('Ask your school admin to reset it.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  for (final screen in ['go-log-in']) {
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

  testWidgets('AUTH-08 Urdu: welcome and log-in are right-to-left', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('ur'));
    expect(find.text('آئیے پڑھائی کو روشن کریں!'), findsOneWidget);
    expect(
      find.text('ای میل اور پاس ورڈ آپ کو اسکول ایڈمن دیں گے۔'),
      findsOneWidget,
    );
    await tapKey(tester, 'go-log-in');
    final context = tester.element(find.byType(SignInScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
