import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

/// First screen for a signed-out teacher: Sign up or Log in, with Jugnu
/// peeking up from the bottom edge.
class AuthWelcomeScreen extends StatelessWidget {
  const AuthWelcomeScreen({super.key, this.onToggleLanguage});

  final VoidCallback? onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: IlmColors.cream,
      body: Stack(
        children: [
          const Positioned(
            top: -150,
            left: -110,
            child: _Dot(size: 300, color: IlmColors.lavender),
          ),
          const Positioned(
            top: 36,
            left: 200,
            child: _Dot(size: 96, color: IlmColors.aubergine),
          ),
          const Positioned(
            top: 30,
            right: -70,
            child: _Dot(size: 150, color: IlmColors.marigold),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.topStart,
                  child: Padding(
                    padding: const EdgeInsets.all(IlmSpace.sm),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: IlmColors.cream,
                        borderRadius: BorderRadius.circular(IlmRadius.pill),
                      ),
                      child: LanguageButton(
                        onPressed: onToggleLanguage,
                        color: IlmColors.aubergine,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 72),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: IlmSpace.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.authWelcomeTitle,
                        style: theme.textTheme.displaySmall!.copyWith(
                          fontSize: 36,
                          height: s.isUrdu ? 1.8 : 1.1,
                        ),
                      ),
                      const SizedBox(height: IlmSpace.sm),
                      Text(
                        s.authWelcomeBody,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          color: IlmColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: IlmSpace.xl),
                      AuthButton(
                        key: const Key('go-sign-up'),
                        label: s.signUp,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SignUpScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: IlmSpace.md),
                      AuthButton(
                        key: const Key('go-log-in'),
                        label: s.logIn,
                        outlined: true,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SignInScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: JugnuPeek(
                        key: const Key('welcome-jugnu'),
                        width: width.clamp(240.0, 360.0),
                        semanticLabel: s.mascotPeek,
                      ),
                    ),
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

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}
