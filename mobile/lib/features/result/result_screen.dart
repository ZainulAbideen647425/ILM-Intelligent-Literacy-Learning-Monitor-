import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/teacher_checklist.dart';
import '../../core/parents/parent_notice.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/result_widgets.dart';
import '../../shared/widgets/signal_chip.dart';
import '../../shared/widgets/truck_art.dart';
import '../checklist/teacher_checklist_screen.dart';
import '../register/register_controller.dart';
import 'notify_parent_screen.dart';

/// Screen 3 of the design: the result, for the teacher only. Reached from the
/// class register (behind the teacher PIN); never shown in child mode.
///
/// Shows a medallion with the signal, the screening disclaimer, spelling and
/// reading gauges in words, a separate handwriting note when the writing
/// was hard to read but the spelling was fine, up to three observations, and next steps.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.student,
    required this.classRoom,
    required this.result,
    required this.controller,
    this.embedded = false,
  });

  /// Shown in the tablet register's right-hand pane: no back button.
  final bool embedded;

  final Child student;
  final ClassRoom classRoom;
  final ScreeningResult result;
  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final note = switch (result.signal) {
      Signal.followUp => s.screeningNotDiagnosis,
      Signal.watch => s.watchNote,
      Signal.allClear || Signal.notYet => s.allClearNote,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(s.teacherOnly),
        automaticallyImplyLeading: !embedded,
        leading: embedded
            ? null
            : const BackButton(key: Key('result-back'), color: IlmColors.white),
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final onList = controller.referralOf(student.id) != null;
          final rescreen = controller.isRescreenPlanned(student.id);
          final teacherNote = controller.noteOf(student.id);
          final notice = controller.noticeOf(student.id);
          final checklist = controller.checklistOf(student.id);
          final cautions = checklist?.cautions ?? const <ChecklistCaution>[];
          return ListView(
            children: [
              Container(
                color: IlmColors.aubergine,
                padding: const EdgeInsets.all(IlmSpace.lg),
                child: Row(
                  children: [
                    MedallionBadge(signal: result.signal),
                    const SizedBox(width: IlmSpace.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.signal.label(s),
                            key: const Key('result-signal'),
                            style: theme.textTheme.headlineMedium!.copyWith(
                              color: IlmColors.white,
                            ),
                          ),
                          Text(
                            '${student.displayName} · ${s.isUrdu ? classRoom.nameUr : classRoom.name}',
                            style: theme.textTheme.bodyMedium!.copyWith(
                              color: IlmColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const TruckArtBand(),
              Padding(
                padding: const EdgeInsets.all(IlmSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(IlmSpace.md),
                      decoration: BoxDecoration(
                        color: IlmColors.white,
                        borderRadius: BorderRadius.circular(IlmRadius.md),
                        border: Border.all(
                          color: result.signal.color,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        note,
                        key: const Key('result-note'),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: IlmSpace.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        LevelGauge(
                          level: result.writingLevel,
                          caption: s.spelling,
                        ),
                        LevelGauge(
                          level: result.readingLevel,
                          caption: s.reading,
                        ),
                      ],
                    ),
                    const SizedBox(height: IlmSpace.md),
                    _TrendCard(result: result),
                    if (cautions.isNotEmpty) ...[
                      const SizedBox(height: IlmSpace.md),
                      _CautionCard(cautions: cautions),
                    ],
                    if (result.handwritingNote) ...[
                      const SizedBox(height: IlmSpace.lg),
                      Container(
                        key: const Key('handwriting-note'),
                        width: double.infinity,
                        padding: const EdgeInsets.all(IlmSpace.md),
                        decoration: BoxDecoration(
                          color: IlmColors.white,
                          borderRadius: BorderRadius.circular(IlmRadius.md),
                          border: Border.all(color: IlmColors.lavenderDeep),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.draw_rounded,
                              color: IlmColors.aubergine,
                            ),
                            const SizedBox(width: IlmSpace.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.handwritingNoteTitle,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: IlmSpace.xs),
                                  Text(
                                    s.handwritingNoteBody,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: IlmSpace.xl),
                    Text(s.whatWeNoticed, style: theme.textTheme.titleLarge),
                    const SizedBox(height: IlmSpace.sm),
                    if (result.observations.isEmpty)
                      Text(s.nothingNoticed, style: theme.textTheme.bodyMedium)
                    else
                      for (final o in result.observations)
                        ObservationRow(
                          text: o.text(urdu: s.isUrdu),
                          signal: o.signal,
                        ),
                    if (teacherNote != null) ...[
                      const SizedBox(height: IlmSpace.lg),
                      Text(s.teacherNote, style: theme.textTheme.titleMedium),
                      Text(
                        teacherNote,
                        key: const Key('teacher-note'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: IlmSpace.xl),
                    Text(s.nextSteps, style: theme.textTheme.titleLarge),
                    const SizedBox(height: IlmSpace.md),
                    IlmButton(
                      key: const Key('add-referral'),
                      label: onList ? s.onReferralList : s.addToReferralList,
                      icon: onList ? Icons.check : Icons.playlist_add,
                      onPressed: onList
                          ? null
                          : () => controller.addToReferralList(student.id),
                    ),
                    if (onList) ...[
                      const SizedBox(height: IlmSpace.md),
                      IlmButton(
                        key: const Key('notify-parent'),
                        label: s.notifyParent,
                        icon: Icons.family_restroom_rounded,
                        variant: IlmButtonVariant.secondary,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NotifyParentScreen(
                              student: student,
                              classRoom: classRoom,
                              controller: controller,
                            ),
                          ),
                        ),
                      ),
                      if (notice != null) ...[
                        const SizedBox(height: IlmSpace.xs),
                        Text(
                          s.parentNotified(
                            '${notice.at.day}/${notice.at.month}/${notice.at.year}',
                            notice.channel == NoticeChannel.whatsapp
                                ? s.channelWhatsApp
                                : s.channelEmail,
                          ),
                          key: const Key('parent-notified'),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: IlmColors.inkMuted,
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: IlmSpace.md),
                    IlmButton(
                      key: const Key('rescreen'),
                      label: rescreen ? s.rescreenPlanned : s.rescreenLater,
                      icon: rescreen
                          ? Icons.event_available
                          : Icons.event_repeat,
                      variant: IlmButtonVariant.secondary,
                      onPressed: () => controller.toggleRescreen(student.id),
                    ),
                    const SizedBox(height: IlmSpace.md),
                    IlmButton(
                      key: const Key('edit-checklist'),
                      label: checklist == null
                          ? s.checklistMissing
                          : s.checklistEdit,
                      icon: Icons.fact_check_outlined,
                      variant: IlmButtonVariant.secondary,
                      onPressed: () => _editChecklist(context, checklist),
                    ),
                    const SizedBox(height: IlmSpace.md),
                    IlmButton(
                      key: const Key('add-note'),
                      label: s.addNote,
                      icon: Icons.edit_note,
                      variant: IlmButtonVariant.secondary,
                      onPressed: () => _editNote(context, teacherNote),
                    ),
                    const SizedBox(height: IlmSpace.xl),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editChecklist(
    BuildContext context,
    TeacherChecklist? current,
  ) async {
    final answers = await Navigator.of(context).push<TeacherChecklist>(
      MaterialPageRoute(
        builder: (_) =>
            TeacherChecklistScreen(student: student, initial: current),
      ),
    );
    if (answers != null) controller.setChecklist(student.id, answers);
  }

  Future<void> _editNote(BuildContext context, String? current) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(initial: current ?? ''),
    );
    if (note != null) controller.setNote(student.id, note);
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});

  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AlertDialog(
      backgroundColor: IlmColors.cream,
      title: Text(s.teacherNote),
      content: TextField(
        key: const Key('note-field'),
        controller: _text,
        autofocus: true,
        maxLines: 4,
        maxLength: 500,
        decoration: InputDecoration(
          hintText: s.noteHint,
          filled: true,
          fillColor: IlmColors.white,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        TextButton(
          key: const Key('save-note'),
          onPressed: () => Navigator.of(context).pop(_text.text),
          child: Text(s.save),
        ),
      ],
    );
  }
}

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

String _level(AppStrings s, Level l) => switch (l) {
  Level.many => s.levelMany,
  Level.some => s.levelSome,
  Level.few => s.levelFew,
};

/// First screening, or how this one compares with the last: a sign that
/// lasts after teaching is the reason to refer.
class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.result});

  final ScreeningResult result;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final before = result.previous;
    final trend = result.trend;
    if (before == null &&
        result.signal != Signal.followUp &&
        result.signal != Signal.watch) {
      return const SizedBox.shrink();
    }
    final message = switch (trend) {
      ScreeningTrend.firstTime => s.trendFirstTime,
      ScreeningTrend.stillShowing => s.trendStill,
      ScreeningTrend.improving => s.trendImproving,
      ScreeningTrend.steady => s.trendSteady,
    };
    return Container(
      key: const Key('trend-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(IlmSpace.md),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.sand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (before != null) ...[
            Text(
              s.sinceLast(_date(before.screenedOn)),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: IlmSpace.xs),
            Text(
              '${s.spelling}: ${_level(s, before.writingLevel)} → ${_level(s, result.writingLevel)}',
              key: const Key('trend-spelling'),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              '${s.reading}: ${_level(s, before.readingLevel)} → ${_level(s, result.readingLevel)}',
              key: const Key('trend-reading'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: IlmSpace.sm),
          ],
          Text(
            message,
            key: Key('trend-${trend.name}'),
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

/// Cautions from the teacher's checklist (eyesight, hearing, schooling...).
class _CautionCard extends StatelessWidget {
  const _CautionCard({required this.cautions});

  final List<ChecklistCaution> cautions;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    String text(ChecklistCaution c) => switch (c) {
      ChecklistCaution.checkSenses => s.cautionSenses,
      ChecklistCaution.missedSchool => s.cautionMissedSchool,
      ChecklistCaution.newLanguage => s.cautionNewLanguage,
      ChecklistCaution.broaderLanguage => s.cautionBroader,
      ChecklistCaution.familyHistory => s.cautionFamily,
    };
    return Container(
      key: const Key('caution-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(IlmSpace.md),
      decoration: BoxDecoration(
        color: IlmColors.cream,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.marigoldText),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: IlmColors.aubergine),
              const SizedBox(width: IlmSpace.sm),
              Text(s.keepInMind, style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: IlmSpace.xs),
          for (final c in cautions)
            Padding(
              padding: const EdgeInsets.only(top: IlmSpace.xs),
              child: Text(
                '• ${text(c)}',
                key: Key('caution-${c.name}'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}
