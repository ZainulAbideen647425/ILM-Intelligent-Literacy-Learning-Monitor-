import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';

/// Teacher sign-up: lavender screen, Jugnu's big eyes on top.
///
/// The demo build has no real accounts yet: [AppSession.signUp] checks the
/// fields and continues to PIN set-up, like signing in. School login and
/// SMS code are shown for the design and say "coming soon".
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _errorKey;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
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
    ).signUp(_name.text, _email.text, _password.text);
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
    final fill = IlmColors.white.withValues(alpha: 0.65);

    return Scaffold(
      backgroundColor: IlmColors.lavender,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            IlmSpace.xl,
            IlmSpace.sm,
            IlmSpace.xl,
            IlmSpace.xl,
          ),
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: AuthBackButton(),
            ),
            Center(
              child: JugnuPeek(
                key: const Key('sign-up-jugnu'),
                width: 220,
                glow: 0.9,
                semanticLabel: s.mascotBigEyes,
              ),
            ),
            const SizedBox(height: IlmSpace.md),
            Text(
              s.signUpTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium!.copyWith(fontSize: 30),
            ),
            const SizedBox(height: IlmSpace.lg),
            TextField(
              key: const Key('name-field'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: authField(s.yourName, fill: fill),
            ),
            const SizedBox(height: IlmSpace.sm),
            TextField(
              key: const Key('sign-up-email-field'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              decoration: authField(s.email, fill: fill),
            ),
            const SizedBox(height: IlmSpace.sm),
            TextField(
              key: const Key('sign-up-password-field'),
              controller: _password,
              obscureText: true,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.newPassword],
              decoration: authField(s.password, fill: fill),
              onSubmitted: (_) => _submit(),
            ),
            if (_errorKey != null) ...[
              const SizedBox(height: IlmSpace.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  s.text(_errorKey!),
                  key: const Key('sign-up-error'),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: IlmColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: IlmSpace.md),
            Row(
              children: [
                Expanded(
                  child: _AltButton(
                    key: const Key('school-login'),
                    icon: Icons.account_balance_outlined,
                    label: s.schoolLogin,
                    dark: true,
                  ),
                ),
                const SizedBox(width: IlmSpace.sm),
                Expanded(
                  child: _AltButton(
                    key: const Key('sms-code'),
                    icon: Icons.sms_outlined,
                    label: s.smsCode,
                    dark: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: IlmSpace.md),
            AuthButton(
              key: const Key('sign-up-button'),
              label: s.signUpGo,
              background: IlmColors.marigold,
              foreground: IlmColors.aubergine,
              shadow: IlmColors.aubergine,
              onPressed: _busy ? null : _submit,
            ),
            const SizedBox(height: IlmSpace.sm),
            AuthSwitchLine(
              key: const Key('to-log-in'),
              prompt: s.haveAccount,
              action: s.logIn,
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AltButton extends StatelessWidget {
  const _AltButton({
    super.key,
    required this.icon,
    required this.label,
    required this.dark,
  });

  final IconData icon;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? IlmColors.cream : IlmColors.aubergine;
    return TextButton.icon(
      onPressed: () =>
          showAuthMessage(context, AppStrings.of(context).comingSoon),
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: dark ? IlmColors.aubergine : IlmColors.cream,
        foregroundColor: fg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: Icon(icon, size: 20, color: fg),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelMedium!.copyWith(color: fg, fontSize: 15),
      ),
    );
  }
}
