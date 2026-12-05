/// Data models shared by the app. Field names follow docs/api-contract.yaml.
library;

/// Screening result signal. Each value has its own colour AND shape in the UI
/// so results are readable without colour vision.
enum Signal {
  followUp('follow_up'),
  watch('watch'),
  allClear('all_clear'),
  notYet('not_yet');

  const Signal(this.wire);

  /// Value used in the API contract.
  final String wire;

  static Signal fromWire(String value) => Signal.values.firstWhere(
    (s) => s.wire == value,
    orElse: () => throw FormatException('Unknown signal: $value'),
  );
}

/// How often a pattern was seen, shown to teachers as a word, never a number.
enum Level {
  many('many'),
  some('some'),
  few('few');

  const Level(this.wire);

  final String wire;

  static Level fromWire(String value) => Level.values.firstWhere(
    (l) => l.wire == value,
    orElse: () => throw FormatException('Unknown level: $value'),
  );
}

class Child {
  const Child({
    required this.id,
    required this.displayName,
    required this.signal,
    required this.hasConsent,
    this.isNextUp = false,
    this.hasPendingSession = false,
    this.sessionsCount = 0,
  });

  factory Child.fromJson(Map<String, Object?> json) => Child(
    id: json['id']! as String,
    displayName: json['display_name']! as String,
    signal: Signal.fromWire(json['signal']! as String),
    hasConsent: json['has_consent']! as bool,
    isNextUp: (json['is_next_up'] as bool?) ?? false,
    hasPendingSession: (json['has_pending_session'] as bool?) ?? false,
    sessionsCount: (json['sessions_count'] as int?) ?? 0,
  );

  final String id;
  final String displayName;
  final Signal signal;
  final bool hasConsent;
  final bool isNextUp;

  /// A session was recorded and is waiting to sync or be scored.
  final bool hasPendingSession;

  /// Screenings already completed for this child (0 = never screened).
  /// Used so a rescreen gets different prompts.
  final int sessionsCount;

  /// First name, used in prompts such as "Start with Noor".
  String get firstName => displayName.trim().split(RegExp(r'\s+')).first;

  /// Can be screened now: has consent and has not been screened yet.
  bool get canStart =>
      hasConsent && signal == Signal.notYet && !hasPendingSession;

  Child copyWith({
    Signal? signal,
    bool? hasConsent,
    bool? isNextUp,
    bool? hasPendingSession,
  }) => Child(
    id: id,
    displayName: displayName,
    signal: signal ?? this.signal,
    hasConsent: hasConsent ?? this.hasConsent,
    isNextUp: isNextUp ?? this.isNextUp,
    hasPendingSession: hasPendingSession ?? this.hasPendingSession,
    sessionsCount: sessionsCount,
  );

  /// Up to two initials from the display name, e.g. "Areeba Khan" -> "AK".
  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return (first + last).toUpperCase();
  }
}

class ClassRoom {
  const ClassRoom({
    required this.id,
    required this.name,
    required this.nameUr,
    required this.children,
    this.savedOfflineCount = 0,
    this.grade,
  });

  factory ClassRoom.fromJson(Map<String, Object?> json) => ClassRoom(
    id: json['id']! as String,
    name: json['name']! as String,
    nameUr: json['name_ur']! as String,
    savedOfflineCount: (json['saved_offline_count'] as int?) ?? 0,
    grade: json['grade'] as int?,
    children: (json['children']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(Child.fromJson)
        .toList(),
  );

  final String id;
  final String name;
  final String nameUr;
  final List<Child> children;
  final int savedOfflineCount;

  /// 1–5; sets how long the screening is (Grade 1 reads no passages).
  final int? grade;

  int get total => children.length;

  int get screenedCount =>
      children.where((c) => c.signal != Signal.notYet).length;

  int countOf(Signal signal) =>
      children.where((c) => c.signal == signal).length;

  /// The child to screen next: the one marked next-up, else the first child
  /// who can start. Null when everyone with consent has been screened.
  Child? get nextChild {
    for (final c in children) {
      if (c.isNextUp && c.canStart) return c;
    }
    for (final c in children) {
      if (c.canStart) return c;
    }
    return null;
  }

  ClassRoom copyWith({List<Child>? children, int? savedOfflineCount}) =>
      ClassRoom(
        id: id,
        name: name,
        nameUr: nameUr,
        grade: grade,
        children: children ?? this.children,
        savedOfflineCount: savedOfflineCount ?? this.savedOfflineCount,
      );
}

extension on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}

/// One plain-language observation, in both languages.
class Observation {
  const Observation({
    required this.textEn,
    required this.textUr,
    required this.signal,
  });

  factory Observation.fromJson(Map<String, Object?> json) => Observation(
    textEn: json['text_en']! as String,
    textUr: json['text_ur']! as String,
    signal: Signal.fromWire(json['signal']! as String),
  );

  final String textEn;
  final String textUr;
  final Signal signal;

  String text({required bool urdu}) => urdu ? textUr : textEn;
}

/// Screening result for one child (teacher only). Levels are words, never
/// numbers; at most three observations are shown.
class ScreeningResult {
  const ScreeningResult({
    required this.childId,
    required this.signal,
    required this.writingLevel,
    required this.readingLevel,
    required this.observations,
    this.handwritingNote = false,
    this.previous,
  });

  factory ScreeningResult.fromJson(Map<String, Object?> json) =>
      ScreeningResult(
        childId: json['child_id']! as String,
        signal: Signal.fromWire(json['signal']! as String),
        writingLevel: Level.fromWire(json['writing_level']! as String),
        readingLevel: Level.fromWire(json['reading_level']! as String),
        observations: (json['observations']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .map(Observation.fromJson)
            .take(3)
            .toList(),
        handwritingNote: json['handwriting_note'] as bool? ?? false,
        previous: switch (json['previous']) {
          final Map<String, Object?> p => PreviousScreening.fromJson(p),
          _ => null,
        },
      );

  final String childId;
  final Signal signal;
  final Level writingLevel;
  final Level readingLevel;
  final List<Observation> observations;

  /// Handwriting was slow or hard to read while spelling was fine: a
  /// hand-control (motor) sign, reported apart from the reading signal so a
  /// messy writer is not flagged for reading.
  final bool handwritingNote;

  /// The child's last screening, if there was one.
  final PreviousScreening? previous;

  /// How this screening compares with the last one.
  ScreeningTrend get trend {
    final before = previous;
    if (before == null) return ScreeningTrend.firstTime;
    if (before.signal == Signal.followUp && signal == Signal.followUp) {
      return ScreeningTrend.stillShowing;
    }
    if (_concern(signal) < _concern(before.signal)) {
      return ScreeningTrend.improving;
    }
    return ScreeningTrend.steady;
  }

  static int _concern(Signal s) => switch (s) {
    Signal.followUp => 2,
    Signal.watch => 1,
    Signal.allClear || Signal.notYet => 0,
  };
}

/// A sign that lasts after teaching, not a single screening, is the reason
/// to refer (DSM-5-TR asks for at least six months despite help).
enum ScreeningTrend { firstTime, stillShowing, improving, steady }

/// Summary of a child's previous screening (API contract `Result.previous`).
class PreviousScreening {
  const PreviousScreening({
    required this.signal,
    required this.writingLevel,
    required this.readingLevel,
    required this.screenedOn,
  });

  factory PreviousScreening.fromJson(Map<String, Object?> json) =>
      PreviousScreening(
        signal: Signal.fromWire(json['signal']! as String),
        writingLevel: Level.fromWire(json['writing_level']! as String),
        readingLevel: Level.fromWire(json['reading_level']! as String),
        screenedOn: DateTime.parse(json['screened_on']! as String),
      );

  final Signal signal;
  final Level writingLevel;
  final Level readingLevel;
  final DateTime screenedOn;
}

/// Referral workflow status (API contract `Referral.status`).
enum ReferralStatus {
  meetParents('meet_parents'),
  sendReferral('send_referral'),
  chaseClinic('chase_clinic'),
  gettingHelp('getting_help'),
  closed('closed');

  const ReferralStatus(this.wire);

  final String wire;
}
