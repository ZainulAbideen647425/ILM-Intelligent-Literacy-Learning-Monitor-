import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/tokens.g.dart';
import '../../../shared/widgets/ilm_button.dart';
import '../../../shared/widgets/jugnu.dart';

/// "All tasks done" moment, shown once after the last reading step.
///
/// A slanted band swooshes in, Jugnu pops onto it cheering, confetti falls,
/// then the praise and Continue rise. The animation plays once (about 2.6 s)
/// and then rests, so it never loops forever. With reduce-motion on it is
/// drawn in its final state.
///
/// Every child gets the same praise for finishing: no score, no "perfect",
/// no ranking.
class CelebrationView extends StatefulWidget {
  const CelebrationView({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  State<CelebrationView> createState() => _CelebrationViewState();
}

class _CelebrationViewState extends State<CelebrationView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();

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

    return ColoredBox(
      color: IlmColors.aubergine,
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final t = still ? 1.0 : _t.value;
          final band = _phase(t, 0, 0.18, Curves.easeOutCubic);
          final pop = _phase(t, 0.12, 0.42, Curves.elasticOut);
          final words = _phase(t, 0.3, 0.55, Curves.easeOutCubic);
          final button = _phase(t, 0.45, 0.7, Curves.easeOutCubic);
          final bob = still ? 0.0 : -8 * math.sin(t * 3 * math.pi).abs();
          final glow = still
              ? 0.8
              : 0.5 + 0.5 * math.sin(t * 5 * math.pi).abs();

          return Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _CelebrationPainter(
                      band: band,
                      t: still ? 1.0 : t,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(IlmSpace.xl),
                  child: Column(
                    children: [
                      const Spacer(),
                      Flexible(
                        flex: 6,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Transform.translate(
                            offset: Offset(0, bob),
                            child: Transform.scale(
                              scale: pop,
                              child: Jugnu(
                                key: const Key('celebrate-jugnu'),
                                pose: JugnuPose.cheer,
                                size: 220,
                                glow: glow,
                                semanticLabel: s.mascotCheer,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Opacity(
                        opacity: words,
                        child: Transform.translate(
                          offset: Offset(0, 24 * (1 - words)),
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                liveRegion: true,
                                child: Text(
                                  s.celebrateTitle,
                                  key: const Key('celebrate-title'),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium!
                                      .copyWith(color: IlmColors.glow),
                                ),
                              ),
                              const SizedBox(height: IlmSpace.sm),
                              Text(
                                s.celebrateBody,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge!.copyWith(
                                  color: IlmColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      Opacity(
                        opacity: button,
                        child: IlmButton(
                          key: const Key('celebrate-continue'),
                          label: s.celebrateContinue,
                          icon: Icons.arrow_forward_rounded,
                          onPressed: widget.onContinue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter({required this.band, required this.t});

  /// 0 → 1 as the band sweeps in.
  final double band;

  /// Whole-animation progress, drives streaks and confetti.
  final double t;

  static const _confettiColors = [
    IlmColors.marigold,
    IlmColors.rose,
    IlmColors.lavender,
    IlmColors.cream,
    IlmColors.glow,
    IlmColors.lavenderDeep,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Slanted band behind Jugnu, growing from the left.
    if (band > 0) {
      canvas.save();
      canvas.translate(-w * 0.3, h * 0.36);
      canvas.rotate(-12 * math.pi / 180);
      final bandRect = Rect.fromLTWH(0, -h * 0.16, w * 1.6 * band, h * 0.32);
      canvas.drawRect(bandRect, Paint()..color = IlmColors.lavenderDeep);
      final streak = Paint()
        ..color = IlmColors.lavender.withValues(alpha: 0.55)
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round;
      final drift = 140 * ((t * 1.6) % 1);
      for (final (x, y, len) in const [
        (0.25, -0.1, 0.35),
        (0.75, 0.0, 0.45),
        (0.45, 0.1, 0.3),
      ]) {
        final start = w * x + drift;
        if (start + w * len < bandRect.right) {
          canvas.drawLine(
            Offset(start, h * y),
            Offset(start + w * len, h * y),
            streak,
          );
        }
      }
      canvas.restore();
    }

    // Confetti falls once, then rests off-screen.
    for (var i = 0; i < 16; i++) {
      final delay = (i % 6) * 0.06;
      final fall = ((t - delay) / 0.8).clamp(0.0, 1.0);
      if (fall <= 0 || fall >= 1) continue;
      final x = w * (((i * 37) % 100) / 100);
      final y = -20 + (h + 40) * fall;
      final side = 8.0 + (i % 3) * 3;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(fall * 6 * math.pi);
      final paint = Paint()
        ..color = _confettiColors[i % _confettiColors.length];
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, side / 2, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter old) => old.band != band || old.t != t;
}
