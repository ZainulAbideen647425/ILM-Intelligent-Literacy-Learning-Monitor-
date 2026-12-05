import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/models/models.dart';
import '../core/security/pin_service.dart';
import 'screening_repository.dart';

/// Which hand a child writes with. Stored for the handwriting model's
/// fairness checks (left-handed writers), never shown to the child.
enum WritingHand {
  right('right'),
  left('left'),
  notSure('not_sure');

  const WritingHand(this.wire);
  final String wire;

  static WritingHand fromWire(String? wire) =>
      values.firstWhere((h) => h.wire == wire, orElse: () => notSure);
}

/// A student a teacher added on this phone. Only a name, an optional roll
/// number, writing hand and consent: no date of birth, ID number or photo.
@immutable
class RosterStudent {
  const RosterStudent({
    required this.id,
    required this.name,
    this.rollNumber = '',
    this.hand = WritingHand.notSure,
    this.parentConsent = false,
    this.childAssent = false,
    this.consent,
  });

  final String id;
  final String name;
  final String rollNumber;
  final WritingHand hand;

  /// The parent signed the consent form.
  final bool parentConsent;

  /// The child agreed to take part (asked in their own words).
  final bool childAssent;

  /// The in-app consent record, when the parent agreed on this phone.
  final ConsentRecord? consent;

  /// Screening needs both.
  bool get canScreen => parentConsent && childAssent;

  RosterStudent copyWith({
    String? name,
    String? rollNumber,
    WritingHand? hand,
    bool? parentConsent,
    bool? childAssent,
    ConsentRecord? consent,
  }) => RosterStudent(
    id: id,
    name: name ?? this.name,
    rollNumber: rollNumber ?? this.rollNumber,
    hand: hand ?? this.hand,
    parentConsent: parentConsent ?? this.parentConsent,
    childAssent: childAssent ?? this.childAssent,
    consent: consent ?? this.consent,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'roll_number': rollNumber,
    'hand': hand.wire,
    'parent_consent': parentConsent,
    'child_assent': childAssent,
    if (consent case final c?) 'consent': c.toJson(),
  };

  factory RosterStudent.fromJson(Map<String, Object?> json) => RosterStudent(
    id: json['id']! as String,
    name: json['name']! as String,
    rollNumber: json['roll_number'] as String? ?? '',
    hand: WritingHand.fromWire(json['hand'] as String?),
    parentConsent: json['parent_consent'] as bool? ?? false,
    childAssent: json['child_assent'] as bool? ?? false,
    consent: switch (json['consent']) {
      final Map<String, Object?> c => ConsentRecord.fromJson(c),
      _ => null,
    },
  );

  Child toChild() => Child(
    id: id,
    displayName: name,
    signal: Signal.notYet,
    hasConsent: canScreen,
  );
}

/// A parent's agreement given on the teacher's phone, after reading or
/// hearing the consent text in Urdu or English.
@immutable
class ConsentRecord {
  const ConsentRecord({
    required this.parentName,
    required this.relation,
    required this.language,
    required this.at,
  });

  final String parentName;

  /// 'mother', 'father' or 'guardian'.
  final String relation;

  /// 'ur' or 'en': the language the form was shown in.
  final String language;
  final DateTime at;

  Map<String, Object> toJson() => {
    'parent_name': parentName,
    'relation': relation,
    'language': language,
    'at': at.toUtc().toIso8601String(),
  };

  factory ConsentRecord.fromJson(Map<String, Object?> json) => ConsentRecord(
    parentName: json['parent_name']! as String,
    relation: json['relation']! as String,
    language: json['language']! as String,
    at: DateTime.parse(json['at']! as String),
  );
}

/// A class a teacher created on this phone ("Class 3-B").
@immutable
class RosterClass {
  const RosterClass({
    required this.id,
    required this.grade,
    required this.section,
    this.medium = 'ur',
    this.students = const [],
  });

  final String id;
  final int grade;
  final String section;

  /// 'ur' (Urdu-medium) or 'en' (English-medium).
  final String medium;
  final List<RosterStudent> students;

  String get name => 'Class $grade-$section';
  String get nameUr => 'جماعت $grade-$section';

  RosterClass copyWith({List<RosterStudent>? students}) => RosterClass(
    id: id,
    grade: grade,
    section: section,
    medium: medium,
    students: students ?? this.students,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'grade': grade,
    'section': section,
    'medium': medium,
    'students': [for (final s in students) s.toJson()],
  };

  factory RosterClass.fromJson(Map<String, Object?> json) => RosterClass(
    id: json['id']! as String,
    grade: json['grade']! as int,
    section: json['section']! as String,
    medium: json['medium'] as String? ?? 'ur',
    students: [
      for (final s in (json['students'] as List<Object?>? ?? const []))
        RosterStudent.fromJson((s! as Map).cast<String, Object?>()),
    ],
  );

  ClassRoom toClassRoom() => ClassRoom(
    id: id,
    name: name,
    nameUr: nameUr,
    grade: grade,
    children: [for (final s in students) s.toChild()],
  );
}

/// Classes and students the teacher added, kept encrypted on the phone (same
/// secure store as the PIN) until they sync to the school server.
class Roster extends ChangeNotifier {
  Roster(this._store);

  final PinStore _store;
  static const _key = 'ilm_roster';

  List<RosterClass> _classes = [];
  List<RosterClass> get classes => List.unmodifiable(_classes);
  bool _loaded = false;
  bool get isLoaded => _loaded;

  int _seq = 0;
  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_seq++}';

  RosterClass? classById(String id) {
    for (final c in _classes) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> load() async {
    final raw = await _store.read(_key);
    if (raw != null) {
      _classes = [
        for (final c in jsonDecode(raw) as List<Object?>)
          RosterClass.fromJson((c! as Map).cast<String, Object?>()),
      ];
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    await _store.write(
      _key,
      jsonEncode([for (final c in _classes) c.toJson()]),
    );
    notifyListeners();
  }

  /// True when this grade and section already exist on the phone.
  bool hasClass(int grade, String section) => _classes.any(
    (c) => c.grade == grade && c.section == section.trim().toUpperCase(),
  );

  Future<RosterClass> addClass({
    required int grade,
    required String section,
    String medium = 'ur',
  }) async {
    final created = RosterClass(
      id: _newId('tc'),
      grade: grade,
      section: section.trim().toUpperCase(),
      medium: medium,
    );
    _classes = [..._classes, created];
    await _save();
    return created;
  }

  Future<void> removeClass(String classId) async {
    _classes = [..._classes.where((c) => c.id != classId)];
    await _save();
  }

  Future<RosterStudent> addStudent(
    String classId, {
    required String name,
    String rollNumber = '',
    WritingHand hand = WritingHand.notSure,
    bool parentConsent = false,
    bool childAssent = false,
  }) async {
    final student = RosterStudent(
      id: _newId('ts'),
      name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
      rollNumber: rollNumber.trim(),
      hand: hand,
      parentConsent: parentConsent,
      childAssent: childAssent,
    );
    _update(classId, (c) => c.copyWith(students: [...c.students, student]));
    await _save();
    return student;
  }

  /// Quick add: one name per line (blank lines skipped). Returns how many.
  Future<int> addMany(
    String classId,
    String names, {
    bool parentConsent = false,
    bool childAssent = false,
  }) async {
    final list = splitNames(names);
    final added = [
      for (final n in list)
        RosterStudent(
          id: _newId('ts'),
          name: n,
          parentConsent: parentConsent,
          childAssent: childAssent,
        ),
    ];
    _update(classId, (c) => c.copyWith(students: [...c.students, ...added]));
    await _save();
    return added.length;
  }

  static List<String> splitNames(String names) => [
    for (final line in names.split(RegExp(r'[\n,،]')))
      if (line.trim().isNotEmpty) line.trim().replaceAll(RegExp(r'\s+'), ' '),
  ];

  Future<void> updateStudent(String classId, RosterStudent student) async {
    _update(
      classId,
      (c) => c.copyWith(
        students: [
          for (final s in c.students) s.id == student.id ? student : s,
        ],
      ),
    );
    await _save();
  }

  Future<void> removeStudent(String classId, String studentId) async {
    _update(
      classId,
      (c) =>
          c.copyWith(students: [...c.students.where((s) => s.id != studentId)]),
    );
    await _save();
  }

  void _update(String classId, RosterClass Function(RosterClass) change) {
    _classes = [for (final c in _classes) c.id == classId ? change(c) : c];
  }
}

/// Serves teacher-made classes from the [Roster] and everything else
/// (sample class, results) from [base].
class RosterAwareRepository implements ScreeningRepository {
  RosterAwareRepository(this.base, this.roster);

  final ScreeningRepository base;
  final Roster roster;

  @override
  Future<ClassRoom> getClass(String classId) async =>
      roster.classById(classId)?.toClassRoom() ?? base.getClass(classId);

  @override
  Future<ScreeningResult?> getResult(String childId) => base.getResult(childId);
}
