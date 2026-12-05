// F3-TC-13..19, BAT-01..04: every child gets their own screening battery
// (docs/content/prompt-bank.md): 6 dictation words, letter sounds, rapid
// naming, word lists and passages.
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';

void main() {
  const planner = PromptPlanner();
  final classIds = [
    for (var i = 1; i <= 30; i++) 'c${i.toString().padLeft(2, '0')}',
  ];

  List<ScreeningPrompt> readingsOf(List<ScreeningPrompt> plan) =>
      plan.where((p) => p.task == PromptTask.passage).toList();

  test(
    'F3-TC-13 a plan is 6 dictation words, then sound games, repeat after me, letter sounds, RAN, word lists and passages',
    () {
      final plan = planner.planFor('c05');
      expect(plan, hasLength(PromptPlanner.stepCount));
      expect(plan, hasLength(17));
      final writing = plan.take(6).toList();
      expect(writing.every((p) => p.kind == PromptKind.writing), isTrue);
      expect(writing.every((p) => p.task == PromptTask.dictation), isTrue);
      expect(writing.take(3).every((p) => p.isUrdu), isTrue);
      expect(writing.skip(3).every((p) => !p.isUrdu), isTrue);
      // One made-up word per script, after the real ones.
      expect(writing.map((p) => p.isMadeUp), [
        false,
        false,
        true,
        false,
        false,
        true,
      ]);
      final spoken = plan.skip(6).toList();
      expect(spoken.every((p) => p.kind == PromptKind.reading), isTrue);
      expect(spoken.map((p) => (p.task, p.script)), [
        (PromptTask.phonological, Script.urdu),
        (PromptTask.phonological, Script.latin),
        (PromptTask.nonWordRepetition, Script.urdu),
        (PromptTask.nonWordRepetition, Script.latin),
        (PromptTask.letterSounds, Script.urdu),
        (PromptTask.letterSounds, Script.latin),
        (PromptTask.rapidNaming, Script.latin),
        (PromptTask.wordList, Script.urdu),
        (PromptTask.wordList, Script.latin),
        (PromptTask.passage, Script.urdu),
        (PromptTask.passage, Script.latin),
      ]);
      expect(
        plan.map((p) => p.id).toSet(),
        hasLength(17),
        reason: 'no repeats inside a session',
      );
    },
  );

  test(
    'F3-TC-14 the same child and attempt always get the same plan (repeatable)',
    () {
      expect(
        planner.planFor('c05', attempt: 2).map((p) => p.id),
        planner.planFor('c05', attempt: 2).map((p) => p.id),
      );
    },
  );

  test('F3-TC-15 classmates get different plans', () {
    final plans = {
      for (final id in classIds) planner.planFor(id).map((p) => p.id).join('|'),
    };
    expect(
      plans,
      hasLength(classIds.length),
      reason: 'no two children in a class of 30 share a full plan',
    );
    final urduPassages = {
      for (final id in classIds) readingsOf(planner.planFor(id)).first.id,
    };
    final englishPassages = {
      for (final id in classIds) readingsOf(planner.planFor(id)).last.id,
    };
    expect(
      urduPassages.length,
      greaterThanOrEqualTo(6),
      reason: 'passages spread across the bank',
    );
    expect(englishPassages.length, greaterThanOrEqualTo(6));
  });

  test('F3-TC-16 a rescreen never repeats the previous passages', () {
    for (final id in classIds) {
      for (var attempt = 0; attempt < 4; attempt++) {
        final now = readingsOf(planner.planFor(id, attempt: attempt));
        final next = readingsOf(planner.planFor(id, attempt: attempt + 1));
        expect(
          next.first.id,
          isNot(now.first.id),
          reason: '$id Urdu, attempt $attempt → ${attempt + 1}',
        );
        expect(
          next.last.id,
          isNot(now.last.id),
          reason: '$id English, attempt $attempt → ${attempt + 1}',
        );
        final lists = planner.planFor(id, attempt: attempt).skip(6).take(9);
        final nextLists = planner
            .planFor(id, attempt: attempt + 1)
            .skip(6)
            .take(9);
        for (final (i, a) in lists.indexed) {
          expect(
            nextLists.elementAt(i).id,
            isNot(a.id),
            reason: '$id ${a.task} repeated',
          );
        }
      }
    }
  });

  test(
    'F3-TC-17 children screened one after another on the same phone never share a passage',
    () {
      var previous = <String>{};
      for (final id in classIds) {
        final plan = planner.planFor(id, avoid: previous);
        final ids = plan.map((p) => p.id).toSet();
        final sharedPassages = readingsOf(
          plan,
        ).map((p) => p.id).toSet().intersection(previous);
        expect(
          sharedPassages,
          isEmpty,
          reason: '$id repeated a passage from the child before',
        );
        final sharedItems = plan
            .map((p) => p.id)
            .toSet()
            .intersection(previous);
        expect(
          sharedItems,
          isEmpty,
          reason: '$id repeated an item from the child before',
        );
        previous = ids;
      }
    },
  );

  test(
    'F3-TC-18 bank integrity: unique ids, right script, sensible passage length',
    () {
      final all = PromptBank.all;
      expect(all.map((p) => p.id).toSet(), hasLength(all.length));
      final arabicScript = RegExp(r'[؀-ۿ]');
      final latin = RegExp(r'^[A-Za-z ,.!?\x27]+$');
      for (final p in all) {
        if (p.isUrdu) {
          expect(arabicScript.hasMatch(p.text), isTrue, reason: p.id);
        } else {
          expect(latin.hasMatch(p.text), isTrue, reason: p.id);
        }
        if (p.task == PromptTask.passage) {
          final words = p.text.trim().split(RegExp(r'\s+')).length;
          expect(
            words,
            inInclusiveRange(10, 25),
            reason: '${p.id} has $words words',
          );
        }
      }
      expect(PromptBank.urduPassages, hasLength(8));
      expect(PromptBank.englishPassages, hasLength(8));
    },
  );

  test('BAT-01 rapid-naming grids: 4 x 5, each colour 4 times, no repeats', () {
    const colours = {'red', 'blue', 'green', 'yellow', 'black'};
    for (final grid in PromptBank.ranGrids) {
      expect(grid.items, hasLength(20), reason: grid.id);
      expect(grid.items.toSet(), colours, reason: grid.id);
      for (final c in colours) {
        expect(grid.items.where((i) => i == c), hasLength(4), reason: grid.id);
      }
      for (var i = 1; i < grid.items.length; i++) {
        expect(
          grid.items[i],
          isNot(grid.items[i - 1]),
          reason: '${grid.id} item $i repeats the one before',
        );
      }
    }
  });

  test('BAT-02 word lists are 5 real words then 5 made-up words', () {
    for (final list in [
      ...PromptBank.urduWordLists,
      ...PromptBank.englishWordLists,
    ]) {
      expect(list.realItems, hasLength(5), reason: list.id);
      expect(list.madeUpItems, hasLength(5), reason: list.id);
    }
    // Urdu made-up words carry diacritics so there is one right reading.
    final diacritic = RegExp('[\u064B-\u0652]');
    for (final list in PromptBank.urduWordLists) {
      for (final w in list.madeUpItems) {
        expect(diacritic.hasMatch(w), isTrue, reason: '${list.id} $w');
      }
    }
    for (final w in PromptBank.urduDictationMadeUp) {
      expect(diacritic.hasMatch(w.text), isTrue, reason: w.id);
    }
  });

  test('BAT-03 letter sets have 6 different letters in one script', () {
    for (final set in PromptBank.urduLetterSets) {
      expect(set.items.toSet(), hasLength(6), reason: set.id);
      expect(set.isUrdu, isTrue);
    }
    for (final set in PromptBank.englishLetterSets) {
      expect(set.items.toSet(), hasLength(6), reason: set.id);
      expect(set.items.every((l) => RegExp(r'^[a-z]$').hasMatch(l)), isTrue);
    }
  });

  test('BAT-04 made-up words are not also used as real words', () {
    final real = {
      for (final p in [
        ...PromptBank.urduDictation,
        ...PromptBank.englishDictation,
      ])
        p.text,
      for (final l in [
        ...PromptBank.urduWordLists,
        ...PromptBank.englishWordLists,
      ])
        ...l.realItems,
    };
    final madeUp = {
      for (final p in [
        ...PromptBank.urduDictationMadeUp,
        ...PromptBank.englishDictationMadeUp,
      ])
        p.text,
      for (final l in [
        ...PromptBank.urduWordLists,
        ...PromptBank.englishWordLists,
      ])
        ...l.madeUpItems,
    };
    expect(real.intersection(madeUp), isEmpty);
  });

  test('F3-TC-19 bank content follows the language rules', () {
    final banned = RegExp(
      r'dyslexi|weak|diagnos|ڈسلیکس|کمزور|تشخیص',
      caseSensitive: false,
    );
    for (final p in PromptBank.all) {
      expect(banned.hasMatch(p.text), isFalse, reason: p.id);
    }
  });

  test('BAT-09 sound games: 5 questions with 5 hidden answers, same order', () {
    for (final set in [
      ...PromptBank.urduSoundGames,
      ...PromptBank.englishSoundGames,
    ]) {
      expect(set.items, hasLength(5), reason: set.id);
      expect(set.answers, hasLength(5), reason: set.id);
      expect(set.answers.every((a) => a.trim().isNotEmpty), isTrue);
    }
  });

  test('BAT-10 repeat-after-me words get longer through each set', () {
    for (final set in [...PromptBank.urduRepeat, ...PromptBank.englishRepeat]) {
      expect(set.items, hasLength(5), reason: set.id);
      for (var i = 1; i < set.items.length; i++) {
        expect(
          set.items[i].length,
          greaterThanOrEqualTo(set.items[i - 1].length),
          reason: '${set.id} word ${i + 1} is shorter than the one before',
        );
      }
    }
  });
}
