import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/session_capture.dart';
import '../../../core/theme/tokens.g.dart';
import '../writing_controller.dart';

/// Plain white writing area with a baseline guide. Repaints only itself
/// (RepaintBoundary + CustomPaint bound to the controller) so drawing stays
/// smooth on low-end phones.
class WritingCanvas extends StatelessWidget {
  const WritingCanvas({super.key, required this.controller});

  final WritingController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Semantics(
      label: s.writingArea,
      child: RepaintBoundary(
        child: Listener(
          key: const Key('writing-canvas'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: controller.pointerDown,
          onPointerMove: controller.pointerMove,
          onPointerUp: controller.pointerUp,
          onPointerCancel: controller.pointerUp,
          child: CustomPaint(
            painter: _InkPainter(controller),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => controller.hasInk
                  ? const SizedBox.expand()
                  : Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Padding(
                        padding: const EdgeInsets.all(IlmSpace.md),
                        child: Text(
                          s.useYourFinger,
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(color: IlmColors.inkMuted),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.controller) : super(repaint: controller);

  final WritingController controller;

  @override
  void paint(Canvas canvas, Size size) {
    // Baseline guide at two-thirds height.
    final baselineY = size.height * 0.66;
    final guide = Paint()
      ..color = IlmColors.sand
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(IlmSpace.lg, baselineY),
      Offset(size.width - IlmSpace.lg, baselineY),
      guide,
    );

    final ink = Paint()
      ..color = IlmColors.aubergine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final stroke in controller.strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          _o(stroke.first),
          3.5,
          Paint()..color = IlmColors.aubergine,
        );
        continue;
      }
      final path = Path()..moveTo(stroke.first.x, stroke.first.y);
      for (final p in stroke.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      canvas.drawPath(path, ink);
    }
  }

  Offset _o(StrokePoint p) => Offset(p.x, p.y);

  @override
  bool shouldRepaint(_InkPainter old) => old.controller != controller;
}
