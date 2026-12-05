import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/session/teacher_profile.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';
import 'auth_widgets.dart';
import 'sign_up_screen.dart';

/// Teacher log-in: lavender arch with Jugnu waving, then email + password.
/// Opened from [AuthWelcomeScreen]; on success the session moves to PIN
/// set-up or unlock and these screens close.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _errorKey;
  bool _busy = false;

  /// Last teacher on this phone, for "Welcome back, Saima!".
  TeacherProfile? _remembered;
  bool _lookedUp = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lookedUp) return;
    _lookedUp = true;
    SessionScope.read(context).profiles.read().then((profile) {
      if (!mounted || profile == null) return;
      setState(() {
        _remembered = profile;
        if (_email.text.isEmpty) _email.text = profile.email;
      });
    });
  }

  Future<void> _forget() async {
    await SessionScope.read(context).profiles.clear();
    if (!mounted) return;
    setState(() {
      _remembered = null;
      _email.clear();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    final error = await SessionScope.read(
      context,
    ).signIn(_email.text, _password.text);
    if (!mounted) return;
    if (error == null) {
      closeAuthScreens(context);
      return;
    }
    setState(() {
      _busy = false;
      _errorKey = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: IlmColors.cream,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: -120,
                  left: -40,
                  right: -40,
                  height: 400,
                  child: ExcludeSemantics(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: IlmColors.lavender,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.elliptical(240, 140),
                        ),
                      ),
                    ),
                  ),
                ),
                const PositionedDirectional(
                  top: 120,
                  end: 30,
                  child: ExcludeSemantics(
                    child: SizedBox.square(
                      dimension: 40,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: IlmColors.marigold,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 64,
                  child: Jugnu(
                    key: const Key('log-in-jugnu'),
                    pose: JugnuPose.wave,
                    size: 210,
                    semanticLabel: s.mascotWelcomeBack,
                  ),
                ),
                const PositionedDirectional(
                  top: 0,
                  start: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.all(IlmSpace.sm),
                      child: AuthBackButton(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              IlmSpace.xl,
              IlmSpace.lg,
              IlmSpace.xl,
              IlmSpace.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _remembered == null
                      ? s.welcomeBack
                      : s.welcomeBackName(_remembered!.firstName),
                  key: const Key('welcome-back'),
                  style: theme.textTheme.headlineMedium!.copyWith(fontSize: 32),
                ),
                const SizedBox(height: IlmSpace.xs),
                Text(
                  s.welcomeBackBody,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
                if (_remembered != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('not-you'),
                      onPressed: _forget,
                      style: TextButton.styleFrom(
                        foregroundColor: IlmColors.aubergine,
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        s.notYou,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: IlmSpace.lg),
                TextField(
                  key: const Key('email-field'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.email],
                  decoration: authField(s.email),
                ),
                const SizedBox(height: IlmSpace.sm),
                TextField(
                  key: const Key('password-field'),
                  controller: _password,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  autofillHints: const [AutofillHints.password],
                  decoration: authField(s.password),
                  onSubmitted: (_) => _submit(),
                ),
                if (_errorKey != null) ...[
                  const SizedBox(height: IlmSpace.sm),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      s.text(_errorKey!),
                      key: const Key('sign-in-error'),
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: IlmColors.rose,
                      ),
                    ),
                  ),
                ],
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: const Key('forgot-password'),
                    onPressed: () =>
                        showAuthMessage(context, s.forgotPasswordHelp),
                    style: TextButton.styleFrom(
                      foregroundColor: IlmColors.aubergine,
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(
                      s.forgotPassword,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                AuthButton(
                  key: const Key('sign-in-button'),
                  label: s.logIn,
                  shadow: IlmColors.lavenderDeep,
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: IlmSpace.sm),
                AuthSwitchLine(
                  key: const Key('to-sign-up'),
                  prompt: s.newHere,
                  action: s.signUp,
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignUpScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: IlmSpace.sm),
                Text(
                  s.signInHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "اردو" / "English" switch used on teacher screens.
class LanguageButton extends StatelessWidget {
  const LanguageButton({
    super.key,
    this.onPressed,
    this.color = IlmColors.white,
  });

  final VoidCallback? onPressed;

  /// White on dark headers; aubergine on cream screens.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return TextButton(
      key: const Key('toggle-language'),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(IlmSize.minTouchTarget, IlmSize.minTouchTarget),
      ),
      child: Text(
        s.isUrdu ? 'English' : 'اردو',
        style: TextStyle(
          fontFamily: s.isUrdu ? IlmFonts.body : IlmFonts.urdu,
          fontSize: 16,
          color: color,
        ),
      ),
    );
  }
}
