/// Screening content: the five-task battery from the research brief
/// (docs/content/prompt-bank.md), and a planner that gives every
/// child their own set.
///
/// A session is 17 steps:
///
/// 1. **Dictation** (6 writing steps): the teacher says a word and the child
///    writes it. 2 Urdu words + 1 Urdu made-up word, then 2 English words +
///    1 English made-up word. Spelling and within-word pauses, not copying,
///    are what separate children who need follow-up.
/// 2. **Sound games** (phonological awareness; Urdu, then English): the
///    teacher asks 5 spoken questions (first sound, rhyme, take a part away,
///    blend sounds, last sound). No reading needed.
/// 3. **Repeat after me** (non-word repetition; Urdu, then English): the
///    teacher says 5 made-up words of growing length; the child repeats each.
/// 4. **Letter sounds** (Urdu, then English): say the sound of 6 letters.
/// 5. **Rapid naming (RAN)**: name 20 coloured circles as fast as possible.
/// 6. **Word reading** (Urdu, then English): 5 real words, then 5 made-up
///    words.
/// 7. **Passage reading** (Urdu, then English): a short paragraph.
///
/// Every prompt keeps a stable id, recorded with the child's strokes and
/// audio, so the model compares like with like. Id prefixes name the task:
/// `w-` dictation, `pa-` sound games, `nwr-` repeat after me, `ls-` letter
/// sounds, `ran-`, `wl-` word list, `r-` passage.
///
/// All content is original and a first draft: a teacher and the clinician
/// must review it for grade level, equal difficulty and (for made-up words)
/// that no item is a real word or a name, before the pilot.
library;

import 'dart:math';

/// What the child does: write on the canvas, or speak into the microphone.
enum PromptKind { writing, reading }

/// Which task of the battery a prompt belongs to.
enum PromptTask {
  dictation,
  phonological,
  nonWordRepetition,
  letterSounds,
  rapidNaming,
  wordList,
  passage,
}

enum Script { urdu, latin }

class ScreeningPrompt {
  const ScreeningPrompt({
    required this.id,
    required this.kind,
    required this.task,
    required this.text,
    required this.script,
    this.items = const [],
    this.madeUpCount = 0,
    this.isMadeUp = false,
    this.answers = const [],
  });

  final String id;
  final PromptKind kind;
  final PromptTask task;

  /// Dictation: the word the teacher says. Passage: the text to read.
  /// Lists: the items joined by spaces.
  final String text;
  final Script script;

  /// Letters, words or colour names, in the order shown (list tasks only).
  final List<String> items;

  /// Word lists: how many of the last [items] are made-up words.
  final int madeUpCount;

  /// Dictation: the word is made up (tests sound-to-letter mapping).
  final bool isMadeUp;

  /// Sound games: the expected answer to each question, for scoring only
  /// (never shown on screen).
  final List<String> answers;

  bool get isUrdu => script == Script.urdu;

  /// Real words of a word list (the made-up ones follow).
  List<String> get realItems => items.take(items.length - madeUpCount).toList();
  List<String> get madeUpItems =>
      items.skip(items.length - madeUpCount).toList();
}

ScreeningPrompt _dictUr(String id, String word, {bool madeUp = false}) =>
    ScreeningPrompt(
      id: 'w-ur-${madeUp ? 'x-' : ''}$id',
      kind: PromptKind.writing,
      task: PromptTask.dictation,
      text: word,
      script: Script.urdu,
      isMadeUp: madeUp,
    );

ScreeningPrompt _dictEn(String word, {bool madeUp = false}) => ScreeningPrompt(
  id: 'w-en-${madeUp ? 'x-' : ''}$word',
  kind: PromptKind.writing,
  task: PromptTask.dictation,
  text: word,
  script: Script.latin,
  isMadeUp: madeUp,
);

ScreeningPrompt _letters(String id, Script script, List<String> letters) =>
    ScreeningPrompt(
      id: 'ls-$id',
      kind: PromptKind.reading,
      task: PromptTask.letterSounds,
      text: letters.join(' '),
      script: script,
      items: letters,
    );

ScreeningPrompt _soundGames(
  String id,
  Script script,
  List<(String, String)> questions,
) => ScreeningPrompt(
  id: 'pa-$id',
  kind: PromptKind.reading,
  task: PromptTask.phonological,
  text: [for (final q in questions) q.$1].join(' '),
  script: script,
  items: [for (final q in questions) q.$1],
  answers: [for (final q in questions) q.$2],
);

ScreeningPrompt _repeat(String id, Script script, List<String> words) =>
    ScreeningPrompt(
      id: 'nwr-$id',
      kind: PromptKind.reading,
      task: PromptTask.nonWordRepetition,
      text: words.join(' '),
      script: script,
      items: words,
    );

ScreeningPrompt _ran(int n, String grid) {
  final items = grid.split(RegExp(r'\s+'));
  return ScreeningPrompt(
    id: 'ran-$n',
    kind: PromptKind.reading,
    task: PromptTask.rapidNaming,
    text: grid,
    script: Script.latin,
    items: items,
  );
}

ScreeningPrompt _words(
  String id,
  Script script,
  List<String> real,
  List<String> madeUp,
) => ScreeningPrompt(
  id: 'wl-$id',
  kind: PromptKind.reading,
  task: PromptTask.wordList,
  text: [...real, ...madeUp].join(' '),
  script: script,
  items: [...real, ...madeUp],
  madeUpCount: madeUp.length,
);

ScreeningPrompt _readUr(int n, String text) => ScreeningPrompt(
  id: 'r-ur-$n',
  kind: PromptKind.reading,
  task: PromptTask.passage,
  text: text,
  script: Script.urdu,
);

ScreeningPrompt _readEn(int n, String text) => ScreeningPrompt(
  id: 'r-en-$n',
  kind: PromptKind.reading,
  task: PromptTask.passage,
  text: text,
  script: Script.latin,
);

abstract final class PromptBank {
  // ── 1. Dictation ──────────────────────────────────────────────────────

  /// Short, phonically regular words for Grades 1–3.
  static final List<ScreeningPrompt> urduDictation = [
    _dictUr('ghar', 'گھر'),
    _dictUr('kitab', 'کتاب'),
    _dictUr('pani', 'پانی'),
    _dictUr('qalam', 'قلم'),
    _dictUr('saib', 'سیب'),
    _dictUr('machhli', 'مچھلی'),
    _dictUr('doodh', 'دودھ'),
    _dictUr('basta', 'بستہ'),
  ];

  /// Made-up Urdu words. Written with diacritics so there is one spelling.
  static final List<ScreeningPrompt> urduDictationMadeUp = [
    _dictUr('taloop', 'تَلُوپ', madeUp: true),
    _dictUr('kapood', 'کَپُود', madeUp: true),
    _dictUr('damook', 'دَمُوک', madeUp: true),
    _dictUr('rapaat', 'رَپَاٹ', madeUp: true),
    _dictUr('peeloos', 'پِیلُوس', madeUp: true),
    _dictUr('jaboon', 'جَبُون', madeUp: true),
  ];

  static final List<ScreeningPrompt> englishDictation = [
    for (final w in [
      'cat',
      'sun',
      'bed',
      'fish',
      'hand',
      'stop',
      'frog',
      'milk',
    ])
      _dictEn(w),
  ];

  static final List<ScreeningPrompt> englishDictationMadeUp = [
    for (final w in ['vop', 'nid', 'tep', 'gub', 'fim', 'lod'])
      _dictEn(w, madeUp: true),
  ];

  // ── 2. Sound games (phonological awareness) ───────────────────────────

  /// Same five question types in the same order in every set: first sound,
  /// rhyme, take a part away, blend sounds, last sound.
  static final List<ScreeningPrompt> urduSoundGames = [
    _soundGames('ur-1', Script.urdu, [
      ('مچھلی کی پہلی آواز کیا ہے؟', 'م'),
      ("کیا 'بال' اور 'گال' کا آخر ایک جیسا ہے؟", 'ہاں'),
      ("'کتاب' میں سے 'کِ' نکال دیں تو کیا بچے گا؟", 'تاب'),
      ('ب… ا… ل۔ یہ کون سا لفظ ہے؟', 'بال'),
      ("'سیب' کی آخری آواز کیا ہے؟", 'ب'),
    ]),
    _soundGames('ur-2', Script.urdu, [
      ('گھر کی پہلی آواز کیا ہے؟', 'گھ'),
      ("کیا 'رات' اور 'بات' کا آخر ایک جیسا ہے؟", 'ہاں'),
      ("'پانی' میں سے 'پا' نکال دیں تو کیا بچے گا؟", 'نی'),
      ('ن… ا… م۔ یہ کون سا لفظ ہے؟', 'نام'),
      ("'قلم' کی آخری آواز کیا ہے؟", 'م'),
    ]),
  ];

  static final List<ScreeningPrompt> englishSoundGames = [
    _soundGames('en-1', Script.latin, [
      ("What is the first sound in 'fish'?", 'f'),
      ("Do 'sun' and 'fun' rhyme?", 'yes'),
      ("Say 'cupcake' without 'cup'.", 'cake'),
      ('c... a... t. What word is that?', 'cat'),
      ("What is the last sound in 'dog'?", 'g'),
    ]),
    _soundGames('en-2', Script.latin, [
      ("What is the first sound in 'map'?", 'm'),
      ("Do 'hat' and 'pen' rhyme?", 'no'),
      ("Say 'sunset' without 'sun'.", 'set'),
      ('s... i... t. What word is that?', 'sit'),
      ("What is the last sound in 'bus'?", 's'),
    ]),
  ];

  // ── 3. Repeat after me (non-word repetition) ──────────────────────────

  /// Made-up words of growing length (2, 2, 3, 4, 5 syllables in Urdu;
  /// 1 to 4 in English). Written with diacritics so the teacher says them
  /// one way. Recorded audio should replace the teacher's voice before the
  /// pilot, so every child hears the same thing.
  static final List<ScreeningPrompt> urduRepeat = [
    _repeat('ur-1', Script.urdu, [
      'پَامُو',
      'لِیکَا',
      'تَمُوکَا',
      'سَبِیلَانُو',
      'کَمَارُوتِیلَا',
    ]),
    _repeat('ur-2', Script.urdu, [
      'دُوپِی',
      'نَاسُو',
      'رَبُوکَا',
      'جَمِیتَارُو',
      'پَلُوسَانِیکَا',
    ]),
  ];

  static final List<ScreeningPrompt> englishRepeat = [
    _repeat('en-1', Script.latin, [
      'bep',
      'tafo',
      'mupal',
      'dofisam',
      'kipotalun',
    ]),
    _repeat('en-2', Script.latin, [
      'gop',
      'lumo',
      'fenap',
      'darimol',
      'nopelaskin',
    ]),
  ];

  // ── 4. Letter sounds ──────────────────────────────────────────────────

  /// Each set mixes letters from different shape families (same body,
  /// different dots), so a dot mistake shows up as a wrong sound.
  static final List<ScreeningPrompt> urduLetterSets = [
    _letters('ur-1', Script.urdu, ['ب', 'ت', 'ج', 'د', 'س', 'ک']),
    _letters('ur-2', Script.urdu, ['پ', 'ٹ', 'چ', 'ر', 'ش', 'گ']),
    _letters('ur-3', Script.urdu, ['ث', 'ح', 'ڈ', 'ز', 'ف', 'ل']),
  ];

  /// Includes the mirror pairs (b/d, p/q) split across sets.
  static final List<ScreeningPrompt> englishLetterSets = [
    _letters('en-1', Script.latin, ['b', 'm', 's', 't', 'a', 'd']),
    _letters('en-2', Script.latin, ['p', 'n', 'f', 'g', 'e', 'q']),
    _letters('en-3', Script.latin, ['h', 'k', 'l', 'r', 'w', 'i']),
  ];

  // ── 5. Rapid naming ───────────────────────────────────────────────────

  /// 4 rows of 5; each colour 4 times; never the same colour twice in a row
  /// (also across row ends). Two fixed versions, as standard RAN uses.
  static final List<ScreeningPrompt> ranGrids = [
    _ran(
      1,
      'red blue green yellow black '
      'green black red blue yellow '
      'black red yellow green blue '
      'green yellow black red blue',
    ),
    _ran(
      2,
      'yellow green black blue red '
      'blue red yellow black green '
      'black yellow green red blue '
      'red black blue green yellow',
    ),
  ];

  // ── 6. Word reading ───────────────────────────────────────────────────

  /// 5 real words (some without diacritics, as in print), then 5 made-up
  /// words with diacritics.
  static final List<ScreeningPrompt> urduWordLists = [
    _words(
      'ur-1',
      Script.urdu,
      ['ماں', 'گھر', 'نام', 'پھول', 'کتاب'],
      ['مَلُوت', 'سَنِیپ', 'کُوبَار', 'تِیمُو', 'لَپَار'],
    ),
    _words(
      'ur-2',
      Script.urdu,
      ['آم', 'دن', 'رات', 'بلی', 'پانی'],
      ['دَپُول', 'نِیسَار', 'گَمُوت', 'رِیپَا', 'سُوبَک'],
    ),
    _words(
      'ur-3',
      Script.urdu,
      ['سیب', 'ہاتھ', 'دوست', 'چاند', 'مکان'],
      ['پَلُوم', 'جَمِیک', 'تُوسَار', 'ہَپُوت', 'بِیلَک'],
    ),
  ];

  static final List<ScreeningPrompt> englishWordLists = [
    _words(
      'en-1',
      Script.latin,
      ['dog', 'sit', 'red', 'cup', 'map'],
      ['dep', 'mub', 'tav', 'zim', 'yat'],
    ),
    _words(
      'en-2',
      Script.latin,
      ['hat', 'pen', 'bus', 'top', 'leg'],
      ['rop', 'fid', 'nup', 'kep', 'wim'],
    ),
    _words(
      'en-3',
      Script.latin,
      ['van', 'kid', 'mud', 'fox', 'web'],
      ['lup', 'ved', 'rin', 'jod', 'pab'],
    ),
  ];

  // ── 7. Passages ───────────────────────────────────────────────────────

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
    ...urduDictation,
    ...urduDictationMadeUp,
    ...englishDictation,
    ...englishDictationMadeUp,
    ...urduSoundGames,
    ...englishSoundGames,
    ...urduRepeat,
    ...englishRepeat,
    ...urduLetterSets,
    ...englishLetterSets,
    ...ranGrids,
    ...urduWordLists,
    ...englishWordLists,
    ...urduPassages,
    ...englishPassages,
  ];
}

/// Picks each child's prompts from the bank.
///
/// * **Different for every child:** dictation words are drawn with a seed
///   from the child's id, and every list starts at a child-specific place,
///   so classmates sitting together get different items.
/// * **Different on every rescreen:** [attempt] (0 for the first screening)
///   moves every list on by one and redraws the words, so a child never
///   repeats a list or passage in a row.
/// * **Different from the previous child on this phone:** prompts in `avoid`
///   (the last session's ids) are skipped whenever the bank allows it.
/// * **Repeatable:** the same child and attempt always get the same plan,
///   so a session can be audited or replayed.
class PromptPlanner {
  const PromptPlanner();

  static const int realWordsPerScript = 2;
  static const int madeUpWordsPerScript = 1;
  static const int dictationCount =
      2 * (realWordsPerScript + madeUpWordsPerScript);
  static const int stepCount = dictationCount + 11;

  /// Steps for a grade: Grade 1 writes one real and one made-up word per
  /// language (4) and reads no passages; Grades 2–5 get the full battery.
  static int stepsFor(int? grade) => grade == 1 ? 13 : stepCount;

  List<ScreeningPrompt> planFor(
    String childId, {
    int attempt = 0,
    Set<String> avoid = const {},
    int? grade,
  }) {
    final firstGrade = grade == 1;
    final real = firstGrade ? 1 : realWordsPerScript;
    final rng = Random(_stableHash('$childId#$attempt'));
    final dictation = [
      ..._draw(PromptBank.urduDictation, real, rng, avoid),
      ..._draw(
        PromptBank.urduDictationMadeUp,
        madeUpWordsPerScript,
        rng,
        avoid,
      ),
      ..._draw(PromptBank.englishDictation, real, rng, avoid),
      ..._draw(
        PromptBank.englishDictationMadeUp,
        madeUpWordsPerScript,
        rng,
        avoid,
      ),
    ];
    // Lists rotate by attempt from a child-specific start, so consecutive
    // attempts always differ; each task starts from a different offset.
    final base = _stableHash(childId);
    ScreeningPrompt next(List<ScreeningPrompt> bank, int offset) =>
        _rotate(bank, base + offset + attempt, avoid);
    return [
      ...dictation,
      next(PromptBank.urduSoundGames, 3),
      next(PromptBank.englishSoundGames, 4),
      next(PromptBank.urduRepeat, 6),
      next(PromptBank.englishRepeat, 9),
      next(PromptBank.urduLetterSets, 1),
      next(PromptBank.englishLetterSets, 2),
      next(PromptBank.ranGrids, 0),
      next(PromptBank.urduWordLists, 5),
      next(PromptBank.englishWordLists, 7),
      if (!firstGrade) ...[
        _rotate(PromptBank.urduPassages, base + attempt, avoid),
        _rotate(PromptBank.englishPassages, (base ~/ 7) + 3 + attempt, avoid),
      ],
    ];
  }

  /// [count] different items, preferring ones the previous child did not get.
  static List<ScreeningPrompt> _draw(
    List<ScreeningPrompt> items,
    int count,
    Random rng,
    Set<String> avoid,
  ) {
    final order = List.of(items)..shuffle(rng);
    return [
      ...order.where((p) => !avoid.contains(p.id)),
      ...order.where((p) => avoid.contains(p.id)),
    ].take(count).toList();
  }

  static ScreeningPrompt _rotate(
    List<ScreeningPrompt> bank,
    int start,
    Set<String> avoid,
  ) {
    for (var i = 0; i < bank.length; i++) {
      final candidate = bank[(start + i) % bank.length];
      if (!avoid.contains(candidate.id)) return candidate;
    }
    return bank[start % bank.length];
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
