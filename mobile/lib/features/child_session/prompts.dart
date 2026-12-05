/// Screening prompts for one session. Content is a first draft for the
/// sprint and must be reviewed by a teacher and the clinician before the
/// pilot (see docs/testing/F3-test-cases.md).
library;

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

  /// The letter or word to copy, or the passage to read aloud.
  final String text;
  final Script script;

  bool get isUrdu => script == Script.urdu;
}

abstract final class ScreeningPrompts {
  /// Grades 1–5 starter set. Urdu letter pairs that differ only by dots
  /// (ب / پ / ت) are a known confusion point for early readers; English
  /// b / d tests reversal.
  static const List<ScreeningPrompt> standard = [
    ScreeningPrompt(
      id: 'w-ur-be',
      kind: PromptKind.writing,
      text: 'ب',
      script: Script.urdu,
    ),
    ScreeningPrompt(
      id: 'w-ur-pe',
      kind: PromptKind.writing,
      text: 'پ',
      script: Script.urdu,
    ),
    ScreeningPrompt(
      id: 'w-ur-te',
      kind: PromptKind.writing,
      text: 'ت',
      script: Script.urdu,
    ),
    ScreeningPrompt(
      id: 'w-en-b',
      kind: PromptKind.writing,
      text: 'b',
      script: Script.latin,
    ),
    ScreeningPrompt(
      id: 'w-en-d',
      kind: PromptKind.writing,
      text: 'd',
      script: Script.latin,
    ),
    ScreeningPrompt(
      id: 'r-ur-1',
      kind: PromptKind.reading,
      text:
          'میرا نام علی ہے۔ میں روز اسکول جاتا ہوں۔ مجھے کتابیں پڑھنا اچھا لگتا ہے۔',
      script: Script.urdu,
    ),
  ];
}
