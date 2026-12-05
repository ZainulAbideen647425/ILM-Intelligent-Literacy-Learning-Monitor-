import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/teacher_checklist.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';

/// Teacher-only questions about other explanations for slow reading
/// (eyesight, hearing, missed school, a new language, understanding speech,
/// family history). Asked once per child before the first screening, and
/// editable from the result screen. Pops with the answers, or null if the
/// teacher goes back.
class TeacherChecklistScreen extends StatefulWidget {
  const TeacherChecklistScreen({
    super.key,
    required this.student,
    this.initial,
  });

  final Child student;
  final TeacherChecklist? initial;

  @override
  State<TeacherChecklistScreen> createState() => _TeacherChecklistScreenState();
}

class _TeacherChecklistScreenState extends State<TeacherChecklistScreen> {
  late TeacherChecklist _answers = widget.initial ?? const TeacherChecklist({});

  String _question(AppStrings s, ChecklistQuestion q) {
    final name = widget.student.firstName;
    return switch (q) {
      ChecklistQuestion.vision => s.checkVision(name),
      ChecklistQuestion.hearing => s.checkHearing(name),
      ChecklistQuestion.missedSchool => s.checkMissedSchool(name),
      ChecklistQuestion.newLanguage => s.checkNewLanguage(name),
      ChecklistQuestion.understandsSpeech => s.checkUnderstands(name),
      ChecklistQuestion.familyHistory => s.checkFamily,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.checklistTitle),
        leading: const BackButton(
          key: Key('checklist-back'),
          color: IlmColors.white,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: const Key('checklist'),
                padding: const EdgeInsets.all(IlmSpace.lg),
                children: [
                  Text(
                    s.checklistIntro(widget.student.firstName),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: IlmSpace.md),
                  for (final q in ChecklistQuestion.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: IlmSpace.md),
                      child: _QuestionCard(
                        question: q,
                        text: _question(s, q),
                        answer: _answers[q],
                        onAnswer: (a) => setState(
                          () => _answers = _answers.withAnswer(q, a),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(IlmSpace.lg),
              child: IlmButton(
                key: const Key('checklist-continue'),
                label: s.checklistContinue,
                icon: Icons.check,
                onPressed: _answers.isComplete
                    ? () => Navigator.of(context).pop(_answers)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.text,
    required this.answer,
    required this.onAnswer,
  });

  final ChecklistQuestion question;
  final String text;
  final ChecklistAnswer? answer;
  final ValueChanged<ChecklistAnswer> onAnswer;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    String label(ChecklistAnswer a) => switch (a) {
      ChecklistAnswer.yes => s.answerYes,
      ChecklistAnswer.no => s.answerNo,
      ChecklistAnswer.unsure => s.answerUnsure,
    };
    return Container(
      padding: const EdgeInsets.all(IlmSpace.md),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.sand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text, style: theme.textTheme.titleMedium),
          const SizedBox(height: IlmSpace.sm),
          Row(
            children: [
              for (final a in ChecklistAnswer.values) ...[
                if (a != ChecklistAnswer.yes)
                  const SizedBox(width: IlmSpace.sm),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: answer == a,
                    inMutuallyExclusiveGroup: true,
                    label: label(a),
                    excludeSemantics: true,
                    child: Material(
                      color: answer == a
                          ? IlmColors.aubergine
                          : IlmColors.cream,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(IlmRadius.pill),
                        side: const BorderSide(color: IlmColors.lavenderDeep),
                      ),
                      child: InkWell(
                        key: Key('check-${question.wire}-${a.wire}'),
                        customBorder: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(IlmRadius.pill),
                        ),
                        onTap: () => onAnswer(a),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: IlmSpace.xs,
                              ),
                              child: Text(
                                label(a),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelLarge!.copyWith(
                                  color: answer == a
                                      ? IlmColors.white
                                      : IlmColors.aubergine,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
