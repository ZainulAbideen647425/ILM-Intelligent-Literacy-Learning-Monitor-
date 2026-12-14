import 'dart:math';

import 'help_topics.dart';

/// Jugnu Help: finds the manual topics that answer a teacher's question.
///
/// Runs on the phone with no internet and no AI service: each topic is
/// indexed by the words of its title, answer and keywords (English, Roman
/// Urdu and Urdu), and a question is scored against them, rarer words
/// counting more (TF-IDF style). It can only answer from [helpTopics];
/// it never sees children's data.
class HelpBot {
  HelpBot([List<HelpTopic> topics = helpTopics]) : _topics = topics {
    for (final t in _topics) {
      final weights = <String, double>{};
      void add(String text, double w) {
        for (final token in tokens(text)) {
          weights[token] = max(weights[token] ?? 0, w);
        }
      }

      add('${t.answer} ${t.answerUr}', 1);
      add('${t.title} ${t.titleUr}', 2);
      add(t.keywords.join(' '), 3);
      _index[t.id] = weights;
      for (final token in weights.keys) {
        _docFreq[token] = (_docFreq[token] ?? 0) + 1;
      }
    }
  }

  final List<HelpTopic> _topics;
  final _index = <String, Map<String, double>>{};
  final _docFreq = <String, int>{};

  /// Below this a match is a guess; the bot says it does not know.
  static const minScore = 2.5;

  HelpTopic topic(String id) => _topics.firstWhere((t) => t.id == id);

  /// Best topics first; empty when nothing fits well enough.
  List<HelpTopic> ask(String question, {int limit = 3}) {
    final query = tokens(question).toSet();
    if (query.isEmpty) return const [];
    final n = _topics.length;
    final scored = <(double, HelpTopic)>[];
    for (final t in _topics) {
      final weights = _index[t.id]!;
      var score = 0.0;
      for (final q in query) {
        final hit = _match(q, weights);
        if (hit == null) continue;
        final (token, weight, exact) = hit;
        final idf = log(1 + n / (_docFreq[token] ?? n));
        score += weight * idf * (exact ? 1 : 0.6);
      }
      if (score >= minScore) scored.add((score, t));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final s in scored.take(limit)) s.$2];
  }

  /// Exact word, or a shared start of 4+ letters ("upload" ~ "uploads").
  static (String, double, bool)? _match(String q, Map<String, double> w) {
    if (w[q] case final weight?) return (q, weight, true);
    if (q.length < 4) return null;
    (String, double, bool)? best;
    for (final MapEntry(key: token, value: weight) in w.entries) {
      if (token.length < 4) continue;
      if (token.startsWith(q) || q.startsWith(token)) {
        if (best == null || weight > best.$2) best = (token, weight, false);
      }
    }
    return best;
  }

  /// Lower-case words without punctuation, common filler removed, and Roman
  /// Urdu spellings folded to one form ("kaise", "kese" → "kaise").
  static List<String> tokens(String text) {
    final words = text
        .toLowerCase()
        .replaceAll(RegExp(r"[^\p{L}\p{N}']+", unicode: true), ' ')
        .split(' ')
        .map((w) => _fold[w] ?? w)
        .where((w) => w.length > 1 && !_stop.contains(w));
    return words.toList();
  }

  static const _fold = {
    'kese': 'kaise',
    'kaisay': 'kaise',
    'kesy': 'kaise',
    'kaisy': 'kaise',
    'krna': 'karna',
    'krein': 'karein',
    'kren': 'karein',
    'karen': 'karein',
    'nai': 'nahi',
    'nhi': 'nahi',
    'nahin': 'nahi',
    'bachon': 'bachay',
    'bacha': 'bachay',
    'bachy': 'bachay',
    'awaz': 'awaz',
    'aawaz': 'awaz',
    'awaaz': 'awaz',
    'logout': 'signout',
    'signin': 'login',
    'colors': 'colours',
    'color': 'colours',
  };

  static const _stop = {
    'the',
    'a',
    'an',
    'to',
    'of',
    'and',
    'or',
    'is',
    'it',
    'in',
    'on',
    'for',
    'my',
    'me',
    'do',
    'does',
    'how',
    'what',
    'can',
    'be',
    'with',
    'this',
    'that',
    'are',
    'you',
    'your',
    'from',
    'at',
    'as',
    'if',
    'then',
    'not',
    'ka',
    'ki',
    'ke',
    'ko',
    'se',
    'mein',
    'main',
    'hai',
    'hain',
    'ho',
    'kya',
    'kia',
    'ye',
    'yeh',
    'woh',
    'aur',
    'par',
    'pe',
    'karna',
    'karein',
    'kaise',
    'کا',
    'کی',
    'کے',
    'کو',
    'سے',
    'میں',
    'ہے',
    'ہیں',
    'اور',
    'پر',
    'کیا',
    'کیسے',
    'یہ',
    'وہ',
  };
}
