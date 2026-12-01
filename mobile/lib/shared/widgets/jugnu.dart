import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.g.dart';

/// The poses Jugnu has. Each one belongs to a kind of screen (see
/// `docs/content/mascot.md`); there is deliberately no sad or judging pose.
enum JugnuPose {
  /// Standing, eyes open: welcome and teacher screens.
  idle,

  /// Waving with happy eyes: sign-in and greetings.
  wave,

  /// Head tilted, looking up: hand-over to the child.
  curious,

  /// Both arms up, mouth open: all tasks done.
  cheer,

  /// Squashed and asleep: offline or idle.
  sleep,
}

/// Jugnu (جگنو, "firefly"), ILM's mascot: a soft lavender buddy with a cream
/// face window and an antenna that glows marigold.
///
/// Drawn in code (no image assets) so it stays sharp at any size and adds
/// nothing to the APK. Design rule: Jugnu frames screens (welcome, hand-over,
/// celebration); it never appears on the writing canvas, the reading text or
/// any result screen.
class Jugnu extends StatelessWidget {
  const Jugnu({
    super.key,
    this.pose = JugnuPose.idle,
    this.size = 160,
    this.glow = 0.6,
    this.semanticLabel,
  });

  final JugnuPose pose;
  final double size;

  /// Antenna glow strength, 0 (off) to 1 (bright). Animate it for a pulse.
  final double glow;

  /// Read by screen readers. Null makes Jugnu decorative (hidden).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final drawing = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: JugnuPainter(pose: pose, glow: glow.clamp(0.0, 1.0)),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: drawing);
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: drawing,
    );
  }
}

/// Paints Jugnu in a 240 × 240 design space, scaled to the canvas.
class JugnuPainter extends CustomPainter {
  JugnuPainter({required this.pose, required this.glow});

  final JugnuPose pose;
  final double glow;

  static const _bodyLight = Color(0xFFD9C9F7);
  static const _ballLight = Color(0xFFFFE7A8);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 240);

    // Ground shadow (not tilted).
    _oval(
      canvas,
      const Offset(120, 226),
      72,
      8,
      0,
      Paint()..color = IlmColors.aubergine.withValues(alpha: 0.14),
    );

    switch (pose) {
      case JugnuPose.curious:
        canvas.translate(120, 140);
        canvas.rotate(-9 * math.pi / 180);
        canvas.translate(-120, -140);
      case JugnuPose.sleep:
        canvas.translate(0, 60);
        canvas.scale(1, 0.72);
      case JugnuPose.idle || JugnuPose.wave || JugnuPose.cheer:
        break;
    }

    final body = Paint()
      ..shader = ui.Gradient.radial(const Offset(91, 72), 190, const [
        _bodyLight,
        IlmColors.lavenderDeep,
      ]);

    _antenna(canvas);

    canvas.drawPath(_bodyPath, body);
    _oval(
      canvas,
      const Offset(120, 116),
      58,
      42,
      0,
      Paint()..color = IlmColors.cream,
    );
    _eyes(canvas);
    _mouth(canvas);
    final cheek = Paint()..color = IlmColors.rose.withValues(alpha: 0.28);
    _oval(canvas, const Offset(80, 132), 9, 5, 0, cheek);
    _oval(canvas, const Offset(160, 132), 9, 5, 0, cheek);
    _arms(canvas, body);

    canvas.restore();
  }

  static final Path _bodyPath = Path()
    ..moveTo(120, 42)
    ..cubicTo(178, 42, 202, 82, 202, 132)
    ..lineTo(202, 196)
    ..cubicTo(202, 210, 192, 216, 182, 216)
    ..lineTo(152, 216)
    ..cubicTo(146, 216, 144, 210, 140, 202)
    ..cubicTo(136, 194, 128, 192, 120, 192)
    ..cubicTo(112, 192, 104, 194, 100, 202)
    ..cubicTo(96, 210, 94, 216, 88, 216)
    ..lineTo(58, 216)
    ..cubicTo(48, 216, 38, 210, 38, 196)
    ..lineTo(38, 132)
    ..cubicTo(38, 82, 62, 42, 120, 42)
    ..close();

  void _antenna(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(123, 46)
        ..cubicTo(124, 34, 126, 26, 128, 20),
      Paint()
        ..color = IlmColors.lavenderDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    const tip = Offset(129, 16);
    if (glow > 0) {
      final radius = 18 + 14 * glow;
      canvas.drawCircle(
        tip,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(tip, radius, [
            IlmColors.glow.withValues(alpha: 0.75 * glow),
            IlmColors.glow.withValues(alpha: 0),
          ]),
      );
    }
    canvas.drawCircle(
      tip,
      12,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(125, 11), 16, const [
          _ballLight,
          IlmColors.marigold,
        ]),
    );
  }

  void _eyes(Canvas canvas) {
    final ink = Paint()
      ..color = IlmColors.aubergine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const y = 112.0;
    for (final x in const [98.0, 142.0]) {
      switch (pose) {
        case JugnuPose.wave || JugnuPose.cheer:
          canvas.drawPath(
            Path()
              ..moveTo(x - 10, y + 3)
              ..cubicTo(x - 6, y - 8, x + 6, y - 8, x + 10, y + 3),
            ink,
          );
        case JugnuPose.sleep:
          canvas.drawPath(
            Path()
              ..moveTo(x - 10, y)
              ..cubicTo(x - 6, y + 8, x + 6, y + 8, x + 10, y),
            ink,
          );
        case JugnuPose.idle || JugnuPose.curious:
          final look = pose == JugnuPose.curious ? 5.0 : 0.0;
          _oval(
            canvas,
            Offset(x + look, y),
            8.5,
            11,
            0,
            Paint()..color = IlmColors.aubergine,
          );
          canvas.drawCircle(
            Offset(x + look + 3, y - 4),
            3.2,
            Paint()..color = IlmColors.white,
          );
      }
    }
  }

  void _mouth(Canvas canvas) {
    switch (pose) {
      case JugnuPose.cheer:
        canvas.drawPath(
          Path()
            ..moveTo(110, 132)
            ..cubicTo(112, 146, 128, 146, 130, 132)
            ..close(),
          Paint()..color = IlmColors.rose,
        );
      case JugnuPose.sleep:
        break;
      case JugnuPose.idle || JugnuPose.wave || JugnuPose.curious:
        canvas.drawPath(
          Path()
            ..moveTo(112, 134)
            ..cubicTo(116, 140, 124, 140, 128, 134),
          Paint()
            ..color = IlmColors.aubergine
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  void _arms(Canvas canvas, Paint body) {
    switch (pose) {
      case JugnuPose.wave:
        _oval(canvas, const Offset(44, 150), 17, 26, 0, body);
        _oval(canvas, const Offset(204, 100), 17, 26, 30, body);
      case JugnuPose.cheer:
        _oval(canvas, const Offset(34, 96), 17, 26, -30, body);
        _oval(canvas, const Offset(206, 96), 17, 26, 30, body);
      case JugnuPose.sleep:
        _oval(canvas, const Offset(70, 200), 24, 14, 0, body);
        _oval(canvas, const Offset(170, 200), 24, 14, 0, body);
      case JugnuPose.idle || JugnuPose.curious:
        _oval(canvas, const Offset(44, 150), 17, 26, 0, body);
        _oval(canvas, const Offset(196, 150), 17, 26, 0, body);
    }
  }

  static void _oval(
    Canvas canvas,
    Offset center,
    double rx,
    double ry,
    double degrees,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (degrees != 0) canvas.rotate(degrees * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(JugnuPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.glow != glow;
}

/// Jugnu's head and face only, cut off below the mouth, for "peeking"
/// layouts (welcome, sign-up). [width] is the visible width.
class JugnuPeek extends StatelessWidget {
  const JugnuPeek({
    super.key,
    required this.width,
    this.glow = 0.6,
    this.semanticLabel,
  });

  final double width;
  final double glow;
  final String? semanticLabel;

  /// Visible window in Jugnu's 240-unit design space: x 28–212, y 0–150.
  static const double _windowWidth = 184;
  static const double _windowHeight = 150;

  @override
  Widget build(BuildContext context) {
    final full = 240 * width / _windowWidth;
    return SizedBox(
      width: width,
      height: _windowHeight * width / _windowWidth,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: full,
          maxWidth: full,
          minHeight: full,
          maxHeight: full,
          child: Jugnu(size: full, glow: glow, semanticLabel: semanticLabel),
        ),
      ),
    );
  }
}
