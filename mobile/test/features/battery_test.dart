// BAT-05..06, BAT-08: how each task of the screening battery looks to the
// child and the teacher.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';
import 'package:ilm_mobile/features/child_session/widgets/prompt_card.dart';

import '../helpers.dart';

void main() {
  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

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

  testWidgets('BAT-11 sound games and repeat-after-me cards hide the items', (
    tester,
  ) async {
    final games = PromptBank.englishSoundGames.first;
    await pumpCard(tester, games);
    expect(find.text('Sound games'), findsOneWidget);
    expect(
      find.text('Listen to each question and answer out loud.'),
      findsOneWidget,
    );
    expect(find.text(games.items.first), findsNothing);
    expect(find.text('cake'), findsNothing);

    final repeat = PromptBank.englishRepeat.first;
    await pumpCard(tester, repeat);
    expect(find.text('Repeat after me'), findsOneWidget);
    for (final w in repeat.items) {
      expect(find.text(w), findsNothing, reason: w);
    }
  });

  testWidgets('BAT-12 dictation has a Hear the word button', (tester) async {
    var heard = 0;
    phoneSize(tester);
    await pumpIlm(
      tester,
      SingleChildScrollView(
        child: PromptCard(
          prompt: PromptBank.englishDictation.first,
          onHear: () => heard++,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('hear-word')));
    await tester.pump();
    expect(heard, 1);
    expect(find.text(PromptBank.englishDictation.first.text), findsNothing);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
