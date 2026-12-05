// Jugnu mascot: every pose paints at small and large sizes, and screen
// readers hear a label only when one is given.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/shared/widgets/jugnu.dart';

import '../helpers.dart';

void main() {
  for (final pose in JugnuPose.values) {
    for (final size in const [48.0, 220.0]) {
      testWidgets('MASCOT-01 ${pose.name} paints at ${size.toInt()} px', (
        tester,
      ) async {
        await pumpIlm(tester, Jugnu(pose: pose, size: size, glow: 1));
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(Jugnu)), Size(size, size));
      });
    }
  }

  testWidgets('MASCOT-02 a label is read out; no label hides Jugnu', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpIlm(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Jugnu(semanticLabel: 'Jugnu waving hello'),
          Jugnu(key: Key('decor')),
        ],
      ),
    );
    // Only the labelled Jugnu reaches screen readers.
    expect(find.bySemanticsLabel(RegExp('Jugnu')), findsOneWidget);
    expect(find.bySemanticsLabel('Jugnu waving hello'), findsOneWidget);
    handle.dispose();
  });

  test('MASCOT-03 repaints only when the pose or glow changes', () {
    final a = JugnuPainter(pose: JugnuPose.idle, glow: 0.5);
    expect(
      a.shouldRepaint(JugnuPainter(pose: JugnuPose.idle, glow: 0.5)),
      isFalse,
    );
    expect(
      a.shouldRepaint(JugnuPainter(pose: JugnuPose.cheer, glow: 0.5)),
      isTrue,
    );
    expect(
      a.shouldRepaint(JugnuPainter(pose: JugnuPose.idle, glow: 0.9)),
      isTrue,
    );
  });
}
