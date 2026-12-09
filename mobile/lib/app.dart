import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'core/l10n/app_strings.dart';
import 'core/security/pin_service.dart';
import 'core/session/app_session.dart';
import 'core/theme/tokens.g.dart';
import 'core/parents/parent_notice.dart';
import 'core/session/teacher_profile.dart';
import 'core/theme/app_theme.dart';
import 'data/auth_repository.dart';
import 'core/storage/local_files.dart';
import 'data/roster.dart';
import 'data/session_store.dart';
import 'data/screening_repository.dart';
import 'features/auth/pin_screen.dart';
import 'features/auth/auth_welcome_screen.dart';
import 'features/register/class_register_screen.dart';
import 'features/splash/splash_screen.dart';

/// Root widget. Holds the current language (Urdu switches the whole app to
/// right-to-left with Gulzar) and the session, which decides the home screen.
class IlmApp extends StatefulWidget {
  const IlmApp({
    super.key,
    this.initialLocale = const Locale('en'),
    this.session,
    this.showSplash = false,
  });

  final Locale initialLocale;

  /// Plays the animated Jugnu splash before the first screen. On in
  /// `main.dart`; off by default so tests start straight on the app.
  final bool showSplash;

  /// Injected in tests; production builds the real dependencies.
  final AppSession? session;

  @override
  State<IlmApp> createState() => _IlmAppState();
}

class _IlmAppState extends State<IlmApp> {
  late Locale _locale = widget.initialLocale;
  late bool _splashing = widget.showSplash;
  late final AppSession _session =
      widget.session ??
      AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(SecurePinStore()),
        profiles: TeacherProfiles(SecurePinStore()),
        parents: ParentContacts(SecurePinStore()),
        roster: Roster(SecurePinStore()),
        screening: MockScreeningRepository(),
        store: SessionStore(DeviceFiles()),
        secureStore: SecurePinStore(),
      );

  @override
  void initState() {
    super.initState();
    // Teacher-made classes and saved sessions are read from the phone once,
    // at start.
    if (!_session.roster.isLoaded) _session.roster.load();
    _session.store.load();
    // "Remember me": open at the PIN screen for the last teacher.
    _session.restore();
  }

  @override
  void dispose() {
    if (widget.session == null) _session.dispose();
    super.dispose();
  }

  void _toggleLocale() => setState(() {
    _locale = _locale.languageCode == 'ur'
        ? const Locale('en')
        : const Locale('ur');
  });

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: _session,
      child: MaterialApp(
        title: 'ILM',
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: const [
          AppStrings.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light(locale: _locale),
        home: _splashing
            ? SplashScreen(onFinished: () => setState(() => _splashing = false))
            : _Home(onToggleLanguage: _toggleLocale),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.onToggleLanguage});

  final VoidCallback onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    if (session.restoring) {
      return const Scaffold(
        key: Key('restoring'),
        backgroundColor: IlmColors.cream,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return switch (session.stage) {
      SessionStage.signedOut => AuthWelcomeScreen(
        onToggleLanguage: onToggleLanguage,
      ),
      SessionStage.createPin => const PinScreen(
        key: ValueKey('pin-create'),
        mode: PinMode.create,
      ),
      SessionStage.locked => const PinScreen(
        key: ValueKey('pin-unlock'),
        mode: PinMode.unlock,
      ),
      SessionStage.unlocked => ClassRegisterScreen(
        onToggleLanguage: onToggleLanguage,
      ),
    };
  }
}
