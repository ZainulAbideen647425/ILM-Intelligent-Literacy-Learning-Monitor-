import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';

/// Animated launch screen: Jugnu pops in, the antenna glows, then the
/// wordmark rises. Calls [onFinished] once, after [duration].
///
/// Android shows a plain aubergine window first (`launch_background.xml`),
/// so there is no white flash before this frame. With the phone's
/// reduce-motion setting on, everything is drawn in its final state and
/// only the short pause remains.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1800),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _t.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    });
    _t.forward();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  static double _phase(double t, double begin, double end, Curve curve) =>
      curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      key: const Key('splash'),
      backgroundColor: IlmColors.aubergine,
      body: Semantics(
        label: '${s.appName}. ${s.splashLoading}',
        liveRegion: true,
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final t = still ? 1.0 : _t.value;
            final pop = _phase(t, 0, 0.45, Curves.elasticOut);
            final rise = _phase(t, 0.3, 0.65, Curves.easeOutCubic);
            final glow = still
                ? 0.8
                : 0.5 + 0.5 * math.sin(t * 4 * math.pi).abs();
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -80,
                  right: -90,
                  child: _circle(260, IlmColors.lavender, 0.18),
                ),
                Positioned(
                  bottom: 120,
                  left: 40,
                  child: _circle(36, IlmColors.peacock, 1),
                ),
                Positioned(
                  top: 120,
                  left: 50,
                  child: _circle(22, IlmColors.marigold, 1),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: pop,
                      child: Jugnu(
                        pose: JugnuPose.wave,
                        size: 180,
                        glow: glow,
                      ),
                    ),
                    const SizedBox(height: IlmSpace.lg),
                    Opacity(
                      opacity: rise,
                      child: Transform.translate(
                        offset: Offset(0, 24 * (1 - rise)),
                        child: Column(
                          children: [
                            Text(
                              s.appName,
                              style: theme.textTheme.displaySmall!.copyWith(
                                color: IlmColors.marigold,
                                fontSize: 56,
                              ),
                            ),
                            const SizedBox(height: IlmSpace.xs),
                            Text(
                              s.appTagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                color: IlmColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 56,
                  child: _LoadingDots(t: still ? 0 : t),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _circle(double size, Color color, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: alpha),
    ),
  );
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    const colors = [IlmColors.marigold, IlmColors.lavender, IlmColors.rose];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Transform.translate(
              offset: Offset(
                0,
                -8 * math.sin((t * 3 - i * 0.2) * math.pi).abs(),
              ),
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
