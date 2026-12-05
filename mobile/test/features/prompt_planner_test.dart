// F3-TC-13..19: every child gets their own writing patterns and passages —
// 3 Urdu + 2 English letters, one Urdu and one English paragraph.
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/child_session/prompts.dart';

void main() {
  const planner = PromptPlanner();
  final classIds = [
    for (var i = 1; i <= 30; i++) 'c${i.toString().padLeft(2, '0')}',
  ];

  List<ScreeningPrompt> readingsOf(List<ScreeningPrompt> plan) =>
      plan.where((p) => p.kind == PromptKind.reading).toList();

  String groupOf(ScreeningPrompt letter) => [
    ...PromptBank.urduLetters,
    ...PromptBank.englishLetters,
  ].firstWhere((g) => g.letters.any((l) => l.id == letter.id)).name;

  test(
    'F3-TC-13 a plan is 3 Urdu letters, 2 English letters, then one Urdu and one English passage',
    () {
      final plan = planner.planFor('c05');
      expect(plan, hasLength(7));
      final writing = plan.take(5).toList();
      expect(writing.every((p) => p.kind == PromptKind.writing), isTrue);
      expect(writing.take(3).every((p) => p.isUrdu), isTrue);
      expect(writing.skip(3).every((p) => !p.isUrdu), isTrue);
      // Each letter from a different confusion group.
      expect(writing.map(groupOf).toSet(), hasLength(5));
      final readings = readingsOf(plan);
      expect(readings.map((p) => p.script), [Script.urdu, Script.latin]);
      expect(
        plan.map((p) => p.id).toSet(),
        hasLength(7),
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
        final sharedLetters = plan
            .take(5)
            .map((p) => p.id)
            .toSet()
            .intersection(previous);
        expect(
          sharedLetters,
          isEmpty,
          reason: '$id repeated a letter from the child before',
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
        if (p.kind == PromptKind.reading) {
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

  test('F3-TC-19 bank content follows the language rules', () {
    final banned = RegExp(
      r'dyslexi|weak|diagnos|ڈسلیکس|کمزور|تشخیص',
      caseSensitive: false,
    );
    for (final p in PromptBank.all) {
      expect(banned.hasMatch(p.text), isFalse, reason: p.id);
    }
  });
}
