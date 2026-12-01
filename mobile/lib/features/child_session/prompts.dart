/// Screening content: a bank of writing patterns and reading passages, and a
/// planner that gives every child their own set.
///
/// Each session has 5 writing prompts (3 Urdu letters, 2 English letters,
/// each from a different confusion group) and 2 reading passages (one Urdu,
/// then one English). Every prompt keeps a stable id, recorded with the
/// child's strokes and audio, so the model can compare like with like.
///
/// All passages are original. The bank is a first draft and must be reviewed
/// by a teacher and the clinician for grade level and equal difficulty
/// before the pilot (docs/content/prompt-bank.md).
library;

import 'dart:math';

enum PromptKind { writing, reading }

enum Script { urdu, latin }

class ScreeningPrompt {
  const ScreeningPrompt({
    required this.id,
    required this.kind,
    required this.text,
    required this.script,
  });

  final String id;
  final PromptKind kind;

  /// The letter to copy, or the passage to read aloud.
  final String text;
  final Script script;

  bool get isUrdu => script == Script.urdu;
}

/// Letters that early readers commonly confuse with each other. A session
/// takes at most one letter from each group.
class LetterGroup {
  const LetterGroup(this.name, this.letters);

  final String name;
  final List<ScreeningPrompt> letters;
}

ScreeningPrompt _ur(String id, String letter) => ScreeningPrompt(
  id: 'w-ur-$id',
  kind: PromptKind.writing,
  text: letter,
  script: Script.urdu,
);

ScreeningPrompt _en(String letter) => ScreeningPrompt(
  id: 'w-en-$letter',
  kind: PromptKind.writing,
  text: letter,
  script: Script.latin,
);

ScreeningPrompt _readUr(int n, String text) => ScreeningPrompt(
  id: 'r-ur-$n',
  kind: PromptKind.reading,
  text: text,
  script: Script.urdu,
);

ScreeningPrompt _readEn(int n, String text) => ScreeningPrompt(
  id: 'r-en-$n',
  kind: PromptKind.reading,
  text: text,
  script: Script.latin,
);

abstract final class PromptBank {
  /// Urdu letters grouped by shape: same body, different dots or marks.
  static final List<LetterGroup> urduLetters = [
    LetterGroup('be-family', [
      _ur('be', 'ب'),
      _ur('pe', 'پ'),
      _ur('te', 'ت'),
      _ur('tte', 'ٹ'),
      _ur('se', 'ث'),
    ]),
    LetterGroup('jeem-family', [
      _ur('jeem', 'ج'),
      _ur('che', 'چ'),
      _ur('hay', 'ح'),
      _ur('khay', 'خ'),
    ]),
    LetterGroup('daal-family', [
      _ur('daal', 'د'),
      _ur('ddaal', 'ڈ'),
      _ur('zaal', 'ذ'),
    ]),
    LetterGroup('ray-family', [
      _ur('ray', 'ر'),
      _ur('rray', 'ڑ'),
      _ur('zay', 'ز'),
      _ur('zhay', 'ژ'),
    ]),
    LetterGroup('seen-family', [_ur('seen', 'س'), _ur('sheen', 'ش')]),
    LetterGroup('suad-family', [_ur('suad', 'ص'), _ur('zuad', 'ض')]),
    LetterGroup('toay-family', [_ur('toay', 'ط'), _ur('zoay', 'ظ')]),
    LetterGroup('ain-family', [_ur('ain', 'ع'), _ur('ghain', 'غ')]),
    LetterGroup('fay-family', [_ur('fay', 'ف'), _ur('qaaf', 'ق')]),
    LetterGroup('kaaf-family', [_ur('kaaf', 'ک'), _ur('gaaf', 'گ')]),
  ];

  /// English letters that are mirror or rotation images of each other.
  static final List<LetterGroup> englishLetters = [
    LetterGroup('reversal-bd', [_en('b'), _en('d')]),
    LetterGroup('reversal-pq', [_en('p'), _en('q')]),
    LetterGroup('inversion-mw', [_en('m'), _en('w')]),
    LetterGroup('inversion-nu', [_en('n'), _en('u')]),
    LetterGroup('mirror', [_en('s'), _en('z'), _en('j')]),
  ];

  /// Short, everyday passages for early primary readers (2–3 sentences).
  static final List<ScreeningPrompt> urduPassages = [
    _readUr(
      1,
      'میرا نام علی ہے۔ میں روز اسکول جاتا ہوں۔ مجھے کتابیں پڑھنا اچھا لگتا ہے۔',
    ),
    _readUr(
      2,
      'ہمارے گھر میں ایک سفید بلی ہے۔ وہ دودھ پیتی ہے اور دھوپ میں سوتی ہے۔',
    ),
    _readUr(3, 'آج بارش ہو رہی ہے۔ بچے چھتری لے کر صحن میں کھیل رہے ہیں۔'),
    _readUr(
      4,
      'میری امی باغ میں پھول لگاتی ہیں۔ سرخ اور پیلے پھول بہت خوبصورت ہیں۔',
    ),
    _readUr(
      5,
      'سارہ کے پاس ایک نیلی سائیکل ہے۔ وہ شام کو پارک میں سائیکل چلاتی ہے۔',
    ),
    _readUr(
      6,
      'ہم نے چڑیا گھر میں شیر اور ہاتھی دیکھے۔ ہاتھی کی سونڈ بہت لمبی تھی۔',
    ),
    _readUr(7, 'دادا جان مجھے کہانی سناتے ہیں۔ کہانی میں ایک چالاک لومڑی تھی۔'),
    _readUr(
      8,
      'صبح سورج نکلتا ہے تو پرندے گاتے ہیں۔ میں جلدی اٹھ کر ناشتہ کرتا ہوں۔',
    ),
  ];

  static final List<ScreeningPrompt> englishPassages = [
    _readEn(
      1,
      'Sam has a red ball. He kicks the ball to his dog. The dog runs fast.',
    ),
    _readEn(
      2,
      'It is a sunny day. We go to the park and sit under a big tree.',
    ),
    _readEn(
      3,
      'My sister likes to draw. She draws a cat, a fish and a green hill.',
    ),
    _readEn(
      4,
      'The bus stops near our school. Ali gets on the bus with his bag.',
    ),
    _readEn(5, 'Mum makes hot rice for lunch. I help her wash the plates.'),
    _readEn(
      6,
      'A little bird sits on the wall. It sings a song and flies away.',
    ),
    _readEn(7, 'We plant a seed in a pot. We give it water and it grows tall.'),
    _readEn(8, 'Dad reads me a book at night. The book is about a brave fox.'),
  ];

  /// Every prompt in the bank, for integrity checks and reports.
  static List<ScreeningPrompt> get all => [
    for (final g in urduLetters) ...g.letters,
    for (final g in englishLetters) ...g.letters,
    ...urduPassages,
    ...englishPassages,
  ];
}

/// Picks each child's prompts from the bank.
///
/// * **Different for every child:** the choice is seeded by the child's id,
///   so classmates sitting together get different letters and passages.
/// * **Different on every rescreen:** [attempt] (0 for the first screening)
///   moves the reading passages on by one and reshuffles the letters, so a
///   child never reads the same passage twice in a row.
/// * **Different from the previous child on this phone:** prompts in `avoid`
///   (the last session's ids) are skipped whenever the bank allows it.
/// * **Repeatable:** the same child and attempt always get the same plan,
///   so a session can be audited or replayed.
class PromptPlanner {
  const PromptPlanner();

  static const int urduLetterCount = 3;
  static const int englishLetterCount = 2;

  List<ScreeningPrompt> planFor(
    String childId, {
    int attempt = 0,
    Set<String> avoid = const {},
  }) {
    final rng = Random(_stableHash('$childId#$attempt'));
    final writing = [
      ..._pickLetters(PromptBank.urduLetters, urduLetterCount, rng, avoid),
      ..._pickLetters(
        PromptBank.englishLetters,
        englishLetterCount,
        rng,
        avoid,
      ),
    ];
    // Passages rotate by attempt from a child-specific start, so consecutive
    // attempts always differ; the English start is offset from the Urdu one.
    final base = _stableHash(childId);
    final urdu = _pickPassage(PromptBank.urduPassages, base + attempt, avoid);
    final english = _pickPassage(
      PromptBank.englishPassages,
      (base ~/ 7) + 3 + attempt,
      avoid,
    );
    return [...writing, urdu, english];
  }

  static List<ScreeningPrompt> _pickLetters(
    List<LetterGroup> groups,
    int count,
    Random rng,
    Set<String> avoid,
  ) {
    final order = List.of(groups)..shuffle(rng);
    // Prefer groups that still have a letter not used by the previous child.
    order.sort((a, b) {
      final aFresh = a.letters.any((l) => !avoid.contains(l.id)) ? 0 : 1;
      final bFresh = b.letters.any((l) => !avoid.contains(l.id)) ? 0 : 1;
      return aFresh - bFresh;
    });
    return [
      for (final group in order.take(count))
        _pickFrom(group.letters, rng, avoid),
    ];
  }

  static ScreeningPrompt _pickFrom(
    List<ScreeningPrompt> items,
    Random rng,
    Set<String> avoid,
  ) {
    final fresh = items.where((p) => !avoid.contains(p.id)).toList();
    final pool = fresh.isEmpty ? items : fresh;
    return pool[rng.nextInt(pool.length)];
  }

  static ScreeningPrompt _pickPassage(
    List<ScreeningPrompt> passages,
    int start,
    Set<String> avoid,
  ) {
    for (var i = 0; i < passages.length; i++) {
      final candidate = passages[(start + i) % passages.length];
      if (!avoid.contains(candidate.id)) return candidate;
    }
    return passages[start % passages.length];
  }

  /// 32-bit FNV-1a: the same number for the same text on every device and
  /// every run (String.hashCode does not promise that). The multiply by the
  /// FNV prime is written as shifts and adds so it is exact on the web too.
  static int _stableHash(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = (hash ^ unit) & 0xffffffff;
      hash =
          (hash +
              (hash << 1) +
              (hash << 4) +
              (hash << 7) +
              (hash << 8) +
              (hash << 24)) &
          0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
