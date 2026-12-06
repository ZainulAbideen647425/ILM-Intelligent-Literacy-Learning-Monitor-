/// The teacher's short checklist about other explanations for slow reading.
///
/// A psychologist rules these out before diagnosing a reading difficulty:
/// eyesight or hearing, missed schooling, a language new to the child, and
/// whether spoken language is understood. Family history is asked because
/// reading difficulty often runs in families. The answers never change the
/// screening signal; they add cautions to the result screen and travel with
/// the session for the clinician.
library;

enum ChecklistQuestion {
  vision('vision'),
  hearing('hearing'),
  missedSchool('missed_school'),
  newLanguage('new_language'),
  understandsSpeech('understands_speech'),
  familyHistory('family_history');

  const ChecklistQuestion(this.wire);

  final String wire;
}

enum ChecklistAnswer {
  yes('yes'),
  no('no'),
  unsure('unsure');

  const ChecklistAnswer(this.wire);

  final String wire;
}

/// What the result screen asks the teacher to keep in mind.
enum ChecklistCaution {
  /// Eyesight or hearing concern (or not sure): check before any referral.
  checkSenses,

  /// Missed a lot of school: screen again after a term of teaching.
  missedSchool,

  /// The language is new at home: compare with the other language.
  newLanguage,

  /// Does not understand spoken language well: wider than reading.
  broaderLanguage,

  /// Reading difficulty in the family: follow up closely.
  familyHistory,
}

class TeacherChecklist {
  const TeacherChecklist(this.answers);

  final Map<ChecklistQuestion, ChecklistAnswer> answers;

  ChecklistAnswer? operator [](ChecklistQuestion q) => answers[q];

  bool get isComplete =>
      ChecklistQuestion.values.every((q) => answers.containsKey(q));

  TeacherChecklist withAnswer(ChecklistQuestion q, ChecklistAnswer a) =>
      TeacherChecklist({...answers, q: a});

  List<ChecklistCaution> get cautions {
    bool isYes(ChecklistQuestion q) => answers[q] == ChecklistAnswer.yes;
    bool notNo(ChecklistQuestion q) =>
        answers[q] != null && answers[q] != ChecklistAnswer.no;
    return [
      if (notNo(ChecklistQuestion.vision) || notNo(ChecklistQuestion.hearing))
        ChecklistCaution.checkSenses,
      if (isYes(ChecklistQuestion.missedSchool)) ChecklistCaution.missedSchool,
      if (isYes(ChecklistQuestion.newLanguage)) ChecklistCaution.newLanguage,
      if (answers[ChecklistQuestion.understandsSpeech] == ChecklistAnswer.no)
        ChecklistCaution.broaderLanguage,
      if (isYes(ChecklistQuestion.familyHistory))
        ChecklistCaution.familyHistory,
    ];
  }

  factory TeacherChecklist.fromJson(Map<String, Object?> json) =>
      TeacherChecklist({
        for (final q in ChecklistQuestion.values)
          if (ChecklistAnswer.values.where((a) => a.wire == json[q.wire])
              case final match when match.isNotEmpty)
            q: match.first,
      });

  Map<String, String> toJson() => {
    for (final e in answers.entries) e.key.wire: e.value.wire,
  };
}
