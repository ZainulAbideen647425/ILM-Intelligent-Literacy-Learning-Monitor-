// Splash screen and the "all done" celebration (Jugnu).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/auth/auth_welcome_screen.dart';
import 'package:ilm_mobile/features/child_session/widgets/celebration_view.dart';
import 'package:ilm_mobile/features/splash/splash_screen.dart';

import '../helpers.dart';

void main() {
  AppSession newSession() => AppSession(
    auth: const MockAuthRepository(),
    pins: PinService(InMemoryPinStore()),
    screening: MockScreeningRepository(),
  );

  group('splash', () {
    testWidgets('SPLASH-01 plays, then opens the welcome screen', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(IlmApp(session: newSession(), showSplash: true));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.bySemanticsLabel('ILM. Getting ready…'), findsOneWidget);
      expect(find.byType(AuthWelcomeScreen), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(AuthWelcomeScreen), findsOneWidget);
      handle.dispose();
    });

    testWidgets('SPLASH-02 is off by default (tests start on the app)', (
      tester,
    ) async {
      await tester.pumpWidget(IlmApp(session: newSession()));
      await tester.pump();
      expect(find.byType(SplashScreen), findsNothing);
    });

    testWidgets('SPLASH-03 respects reduce-motion and still moves on', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(IlmApp(session: newSession(), showSplash: true));
      await tester.pump();
      // Drawn in its final state straight away.
      expect(find.text('ILM'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(AuthWelcomeScreen), findsOneWidget);
    });

    testWidgets('SPLASH-05 stays on screen even with animations turned off', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(IlmApp(session: newSession(), showSplash: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byKey(const Key('splash-jugnu')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(AuthWelcomeScreen), findsOneWidget);
    });

    testWidgets('SPLASH-06 Jugnu rises out of the book', (tester) async {
      await tester.pumpWidget(IlmApp(session: newSession(), showSplash: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final before = tester
          .getTopLeft(find.byKey(const Key('splash-jugnu')))
          .dy;
      await tester.pump(const Duration(milliseconds: 900));
      final after = tester.getTopLeft(find.byKey(const Key('splash-jugnu'))).dy;
      expect(after, lessThan(before), reason: 'Jugnu moves up out of the book');
      await tester.pumpAndSettle();
    });

    testWidgets('SPLASH-07 book, Jugnu and wordmark are centred on a phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(IlmApp(session: newSession(), showSplash: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      final middle =
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
      for (final finder in [
        find.byKey(const Key('splash-jugnu')),
        find.text('ILM'),
      ]) {
        expect(tester.getCenter(finder).dx, closeTo(middle, 1));
      }
      await tester.pumpAndSettle();
    });

    testWidgets('SPLASH-04 Urdu splash shows the Urdu name', (tester) async {
      await tester.pumpWidget(
        IlmApp(
          session: newSession(),
          showSplash: true,
          initialLocale: const Locale('ur'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('علم'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('celebration', () {
    Future<void> pumpCelebration(
      WidgetTester tester, {
      required VoidCallback onContinue,
      Locale locale = const Locale('en'),
    }) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await pumpIlmScreen(
        tester,
        Scaffold(body: CelebrationView(onContinue: onContinue)),
        locale: locale,
      );
    }

    testWidgets('CELEB-01 praises the child and Continue hands back', (
      tester,
    ) async {
      var continued = 0;
      await pumpCelebration(tester, onContinue: () => continued++);
      expect(find.text('Shabash! All done!'), findsOneWidget);
      expect(
        find.text('You finished every task. Jugnu is proud of you!'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('celebrate-continue')));
      expect(continued, 1);
    });

    testWidgets('CELEB-02 never shows a score or a grade', (tester) async {
      await pumpCelebration(tester, onContinue: () {});
      for (final word in ['score', 'perfect', '%', '/10', 'rank']) {
        expect(
          find.textContaining(
            RegExp(RegExp.escape(word), caseSensitive: false),
          ),
          findsNothing,
          reason: '"$word" must not appear',
        );
      }
    });

    testWidgets('CELEB-03 meets tap-target, label and contrast guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpCelebration(tester, onContinue: () {});
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.bySemanticsLabel('Jugnu cheering'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('CELEB-04 Urdu celebration', (tester) async {
      await pumpCelebration(
        tester,
        onContinue: () {},
        locale: const Locale('ur'),
      );
      expect(find.text('شاباش! سب مکمل!'), findsOneWidget);
      expect(find.text('آگے چلیں'), findsOneWidget);
    });
  });
}
