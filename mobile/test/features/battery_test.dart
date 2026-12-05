// BAT-05..06, BAT-08: how each task of the screening battery looks to the
// child and the teacher.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';
import 'package:ilm_mobile/features/child_session/widgets/prompt_card.dart';

import '../helpers.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester,
    ScreeningPrompt prompt, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpIlm(
      tester,
      SingleChildScrollView(child: PromptCard(prompt: prompt)),
      locale: locale,
    );
  }

  testWidgets(
    'BAT-05 dictation hides the word until the teacher holds the button',
    (tester) async {
      final word = PromptBank.englishDictation.first;
      await pumpCard(tester, word);
      expect(find.text('Listen and write'), findsOneWidget);
      expect(find.text(word.text), findsNothing, reason: 'hidden from child');
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('teacher-word'))),
      );
      await tester.pump();
      expect(find.text(word.text), findsOneWidget);
      await gesture.up();
      await tester.pump();
      expect(find.text(word.text), findsNothing);
      expect(find.byKey(const Key('made-up-badge')), findsNothing);

      await pumpCard(tester, PromptBank.urduDictationMadeUp.first);
      expect(find.byKey(const Key('made-up-badge')), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    },
  );

  testWidgets('BAT-06 word list shows real words, then pretend words', (
    tester,
  ) async {
    final list = PromptBank.englishWordLists.first;
    await pumpCard(tester, list);
    expect(find.text('Read these words'), findsOneWidget);
    expect(find.text('Pretend words'), findsOneWidget);
    for (final w in list.items) {
      expect(find.text(w), findsOneWidget, reason: w);
    }
    final label = tester.getTopLeft(find.byKey(const Key('made-up-words'))).dy;
    expect(
      tester.getTopLeft(find.text(list.realItems.first)).dy,
      lessThan(label),
    );
    expect(
      tester.getTopLeft(find.text(list.madeUpItems.first)).dy,
      greaterThan(label),
    );
  });

  testWidgets(
    'BAT-08 rapid naming shows a 20-circle grid with a spoken label',
    (tester) async {
      final handle = tester.ensureSemantics();
      final grid = PromptBank.ranGrids.first;
      await pumpCard(tester, grid);
      expect(find.text('Say the colours, as fast as you can'), findsOneWidget);
      final circles = find.descendant(
        of: find.byKey(const Key('ran-grid')),
        matching: find.byType(Container),
      );
      expect(circles, findsNWidgets(20));
      expect(
        find.bySemanticsLabel(RegExp(r'^red, blue, green')),
        findsOneWidget,
      );
      handle.dispose();
    },
  );

  testWidgets('letter sounds and Urdu lists render right to left', (
    tester,
  ) async {
    await pumpCard(
      tester,
      PromptBank.urduLetterSets.first,
      locale: const Locale('ur'),
    );
    expect(find.text('ہر حرف کی آواز بولیں'), findsOneWidget);
    for (final l in PromptBank.urduLetterSets.first.items) {
      expect(find.text(l), findsOneWidget);
    }
    final first = tester.getCenter(find.text('ب')).dx;
    final second = tester.getCenter(find.text('ت')).dx;
    expect(first, greaterThan(second), reason: 'first letter on the right');
  });

  testWidgets('BAT-11 sound games show the questions, never the answers', (
    tester,
  ) async {
    final set = PromptBank.englishSoundGames.first;
    await pumpCard(tester, set);
    expect(find.text('Sound games'), findsOneWidget);
    for (final q in set.items) {
      expect(find.text(q), findsOneWidget, reason: q);
    }
    expect(find.text('cake'), findsNothing);
  });

  testWidgets('BAT-12 repeat-after-me words stay hidden until held', (
    tester,
  ) async {
    final set = PromptBank.englishRepeat.first;
    await pumpCard(tester, set);
    expect(find.text('Repeat after me'), findsOneWidget);
    expect(find.text(set.items.first), findsNothing);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('teacher-word'))),
    );
    await tester.pump();
    for (final w in set.items) {
      expect(find.text(w), findsOneWidget, reason: w);
    }
    await gesture.up();
    await tester.pump();
    expect(find.text(set.items.last), findsNothing);
  });
}
