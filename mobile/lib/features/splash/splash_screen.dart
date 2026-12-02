import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';

/// Animated launch screen (design option D, "Out of a book"): an open book
/// on cream; Jugnu springs out of the pages cheering, little sparks float
/// up, then "ILM · علم" rises. Calls [onFinished] once, after [duration].
///
/// Android shows a plain cream window first (`launch_background.xml`) so the
/// switch to this frame is seamless. With reduce-motion on, everything is
/// drawn in its final state and only the short pause remains.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2000),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // `preserve`: when the phone has animations turned down or off, Flutter
  // would otherwise shrink this to ~5 % of its length and the splash would
  // vanish in a blink. The motion itself still honours reduce-motion (see
  // `still` below); only the time on screen is kept.
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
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
      backgroundColor: IlmColors.cream,
      body: Semantics(
        label: '${s.appName}. ${s.splashLoading}',
        liveRegion: true,
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final t = still ? 1.0 : _t.value;
            final spring = _phase(t, 0.1, 0.5, Curves.elasticOut);
            final words = _phase(t, 0.4, 0.75, Curves.easeOutCubic);
            final glow = still
                ? 0.9
                : 0.5 + 0.5 * math.sin(t * 4 * math.pi).abs();

            // Full width so everything is centred on the screen (a bare
            // Column is only as wide as its widest child).
            return SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    const Spacer(),
                    Opacity(
                      opacity: words,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - words)),
                        child: Column(
                          children: [
                            Text(
                              'ILM',
                              style: theme.textTheme.displaySmall!.copyWith(
                                fontFamily: IlmFonts.heading,
                                fontSize: 56,
                                height: 1,
                                color: IlmColors.aubergine,
                              ),
                            ),
                            const Text(
                              'علم',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: IlmFonts.urdu,
                                fontSize: 26,
                                height: 1.7,
                                color: IlmColors.aubergine,
                              ),
                            ),
                            Text(
                              s.appTagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                color: IlmColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 320,
                      height: 330,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        clipBehavior: Clip.none,
                        children: [
                          // Soft halo behind the book.
                          const Positioned(
                            bottom: 20,
                            child: SizedBox.square(
                              dimension: 300,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFF6E7C8),
                                ),
                              ),
                            ),
                          ),
                          // Jugnu rises out of the pages (drawn behind the
                          // book so it looks like it comes from inside).
                          Positioned(
                            bottom: 70 + 120 * spring - 120,
                            child: Opacity(
                              opacity: t < 0.1 ? 0 : 1,
                              child: Jugnu(
                                key: const Key('splash-jugnu'),
                                pose: JugnuPose.cheer,
                                size: 210,
                                glow: glow,
                                semanticLabel: s.mascotBook,
                              ),
                            ),
                          ),
                          const Positioned(
                            bottom: 0,
                            child: SizedBox(
                              width: 300,
                              height: 120,
                              child: CustomPaint(painter: _BookPainter()),
                            ),
                          ),
                          for (final (x, y, delay) in const [
                            (-90.0, 150.0, 0.2),
                            (95.0, 190.0, 0.35),
                            (-60.0, 230.0, 0.5),
                            (70.0, 260.0, 0.6),
                          ])
                            Positioned(
                              bottom:
                                  y *
                                  _phase(t, delay, delay + 0.4, Curves.easeOut),
                              left: 160 + x,
                              child: Opacity(
                                opacity:
                                    1 -
                                    _phase(t, delay + 0.25, 1, Curves.easeIn) *
                                        0.7,
                                child: const SizedBox.square(
                                  dimension: 9,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: IlmColors.marigold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _LoadingDots(t: still ? 0 : t),
                    const SizedBox(height: IlmSpace.xxl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// An open book with a rose cover and lined pages, 300 × 120.
class _BookPainter extends CustomPainter {
  const _BookPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300, size.height / 120);
    final cover = Path()
      ..moveTo(150, 30)
      ..cubicTo(110, 8, 50, 8, 10, 20)
      ..lineTo(10, 110)
      ..cubicTo(50, 98, 110, 98, 150, 118)
      ..cubicTo(190, 98, 250, 98, 290, 110)
      ..lineTo(290, 20)
      ..cubicTo(250, 8, 190, 8, 150, 30)
      ..close();
    canvas.drawPath(cover, Paint()..color = IlmColors.rose);
    final pages = Path()
      ..moveTo(150, 30)
      ..cubicTo(114, 14, 62, 14, 24, 24)
      ..lineTo(24, 100)
      ..cubicTo(62, 92, 114, 92, 150, 108)
      ..cubicTo(186, 92, 238, 92, 276, 100)
      ..lineTo(276, 24)
      ..cubicTo(238, 14, 186, 14, 150, 30)
      ..close();
    canvas.drawPath(pages, Paint()..color = IlmColors.white);
    final line = Paint()
      ..color = IlmColors.sand
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(150, 30), const Offset(150, 108), line);
    for (final (x1, x2, y) in const [
      (44.0, 120.0, 44.0),
      (44.0, 112.0, 60.0),
      (44.0, 118.0, 76.0),
      (180.0, 256.0, 44.0),
      (188.0, 256.0, 60.0),
      (182.0, 252.0, 76.0),
    ]) {
      canvas.drawLine(Offset(x1, y), Offset(x2, y), line);
    }
  }

  @override
  bool shouldRepaint(_BookPainter oldDelegate) => false;
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    const colors = [IlmColors.rose, IlmColors.marigold, IlmColors.lavenderDeep];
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
