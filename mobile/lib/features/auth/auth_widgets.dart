import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';

/// Big rounded button used on the welcome, log-in and sign-up screens.
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = IlmColors.aubergine,
    this.foreground = IlmColors.cream,
    this.outlined = false,
    this.shadow,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;

  /// Transparent with a lavender outline (secondary action).
  final bool outlined;

  /// Solid offset shadow colour under the button, if any.
  final Color? shadow;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: 18,
      color: outlined ? IlmColors.aubergine : foreground,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: outlined
          ? const BorderSide(color: IlmColors.lavenderDeep, width: 2.5)
          : BorderSide.none,
    );
    final button = SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: outlined ? Colors.transparent : background,
          foregroundColor: outlined ? IlmColors.aubergine : foreground,
          disabledBackgroundColor: IlmColors.sand,
          shape: shape,
        ),
        child: Text(label, style: text),
      ),
    );
    if (shadow == null || outlined) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: shadow!, offset: const Offset(0, 4))],
      ),
      child: button,
    );
  }
}

/// Soft, borderless field decoration from the Jugnu auth designs.
InputDecoration authField(String label, {Color fill = IlmColors.white}) =>
    InputDecoration(
      labelText: label,
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: IlmSpace.lg,
        vertical: IlmSpace.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: IlmColors.aubergine, width: 2),
      ),
    );

/// Round back button on a soft white disc.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('auth-back'),
      tooltip: AppStrings.of(context).back,
      style: IconButton.styleFrom(
        backgroundColor: IlmColors.white.withValues(alpha: 0.6),
        minimumSize: const Size(48, 48),
      ),
      icon: const Icon(Icons.arrow_back_rounded, color: IlmColors.aubergine),
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}

/// "New here? Sign up" style line with a tappable link.
class AuthSwitchLine extends StatelessWidget {
  const AuthSwitchLine({
    super.key,
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: style),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: IlmColors.aubergine,
            minimumSize: const Size(48, 48),
          ),
          child: Text(
            action,
            style: style.copyWith(
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

/// After a successful sign-in or sign-up the session moves on (PIN set-up);
/// drop the pushed auth screens so the app root shows it.
void closeAuthScreens(BuildContext context) =>
    Navigator.of(context).popUntil((route) => route.isFirst);

void showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
