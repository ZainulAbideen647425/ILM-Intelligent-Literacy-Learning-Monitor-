import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/l10n/app_strings.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/core/theme/app_theme.dart';

/// Pumps [child] inside a themed, localised app shell.
Future<void> pumpIlm(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(locale: locale),
      home: Scaffold(
        body: Center(
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps a full screen (it brings its own Scaffold) in a themed, localised app.
/// With [session], the whole app (every pushed route) can reach it.
Future<void> pumpIlmScreen(
  WidgetTester tester,
  Widget screen, {
  Locale locale = const Locale('en'),
  AppSession? session,
}) async {
  final app = MaterialApp(
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(locale: locale),
      home: screen,
    );
  await tester.pumpWidget(
    session == null ? app : SessionScope(session: session, child: app),
  );
  await tester.pumpAndSettle();
}
