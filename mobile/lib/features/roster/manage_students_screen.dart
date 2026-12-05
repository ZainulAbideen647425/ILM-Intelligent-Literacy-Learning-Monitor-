import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../data/roster.dart';
import '../../shared/widgets/ilm_button.dart';
import 'consent_form_screen.dart';

/// Add, edit and remove the students of one of the teacher's own classes.
///
/// Only names, an optional roll number, writing hand and consent are kept
/// (no date of birth, ID numbers or photos). A child can be screened only
/// when both the parent's consent and the child's own agreement are ticked.
class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key, required this.classId});

  final String classId;

  @override
  State<ManageStudentsScreen> createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final _name = TextEditingController();
  final _roll = TextEditingController();
  final _many = TextEditingController();
  WritingHand _hand = WritingHand.notSure;
  bool _consent = false;
  bool _assent = false;
  bool _manyConsent = false;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _roll.dispose();
    _many.dispose();
    super.dispose();
  }

  Roster get _roster => SessionScope.read(context).roster;

  Future<void> _addOne() async {
    final s = AppStrings.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = s.studentNameRequired);
      return;
    }
    await _roster.addStudent(
      widget.classId,
      name: _name.text,
      rollNumber: _roll.text,
      hand: _hand,
      parentConsent: _consent,
      childAssent: _assent,
    );
    if (!mounted) return;
    setState(() {
      _nameError = null;
      _name.clear();
      _roll.clear();
      _hand = WritingHand.notSure;
      _consent = false;
      _assent = false;
    });
  }

  Future<void> _addMany() async {
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = await _roster.addMany(
      widget.classId,
      _many.text,
      parentConsent: _manyConsent,
      childAssent: _manyConsent,
    );
    if (!mounted) return;
    setState(() {
      _many.clear();
      _manyConsent = false;
    });
    messenger.showSnackBar(SnackBar(content: Text(s.addedCount(count))));
  }

  Future<void> _removeClass(RosterClass room) async {
    final s = AppStrings.of(context);
    final session = SessionScope.read(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(s.removeClassConfirm(room.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          TextButton(
            key: const Key('confirm-remove-class'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.remove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    session.selectClass(AppSession.sampleClassId);
    await session.roster.removeClass(room.id);
    navigator.pop();
  }

  String _handLabel(AppStrings s, WritingHand hand) => switch (hand) {
    WritingHand.right => s.handRight,
    WritingHand.left => s.handLeft,
    WritingHand.notSure => s.handNotSure,
  };

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final session = SessionScope.of(context);
    return ListenableBuilder(
      listenable: session.roster,
      builder: (context, _) {
        final room = session.roster.classById(widget.classId);
        if (room == null) return const Scaffold();
        return Scaffold(
          appBar: AppBar(
            title: Text(s.studentsTitle(room.name)),
            leading: const BackButton(
              key: Key('students-back'),
              color: IlmColors.white,
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(IlmSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.privacyNote,
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
                const SizedBox(height: IlmSpace.md),
                _Card(
                  title: s.addStudent,
                  children: [
                    TextField(
                      key: const Key('student-name'),
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.studentName,
                        errorText: _nameError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: IlmSpace.sm),
                    TextField(
                      key: const Key('student-roll'),
                      controller: _roll,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.rollNumber,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: IlmSpace.md),
                    Text(s.writingHand, style: theme.textTheme.titleSmall),
                    const SizedBox(height: IlmSpace.xs),
                    SegmentedButton<WritingHand>(
                      key: const Key('student-hand'),
                      showSelectedIcon: false,
                      segments: [
                        for (final h in WritingHand.values)
                          ButtonSegment(
                            value: h,
                            label: Text(_handLabel(s, h)),
                          ),
                      ],
                      selected: {_hand},
                      onSelectionChanged: (v) =>
                          setState(() => _hand = v.first),
                    ),
                    CheckboxListTile(
                      key: const Key('student-consent'),
                      value: _consent,
                      onChanged: (v) => setState(() => _consent = v ?? false),
                      title: Text(s.parentConsent),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    CheckboxListTile(
                      key: const Key('student-assent'),
                      value: _assent,
                      onChanged: (v) => setState(() => _assent = v ?? false),
                      title: Text(s.childAssent),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: IlmSpace.sm),
                    IlmButton(
                      key: const Key('add-student'),
                      label: s.addStudentButton,
                      icon: Icons.person_add_alt_1_rounded,
                      onPressed: _addOne,
                    ),
                  ],
                ),
                const SizedBox(height: IlmSpace.md),
                _Card(
                  title: s.addMany,
                  children: [
                    TextField(
                      key: const Key('many-names'),
                      controller: _many,
                      minLines: 4,
                      maxLines: 10,
                      decoration: InputDecoration(
                        labelText: s.addManyHint,
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    CheckboxListTile(
                      key: const Key('many-consent'),
                      value: _manyConsent,
                      onChanged: (v) =>
                          setState(() => _manyConsent = v ?? false),
                      title: Text(s.consentForAll),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    IlmButton(
                      key: const Key('add-many'),
                      label: s.addManyButton,
                      icon: Icons.group_add_rounded,
                      variant: IlmButtonVariant.secondary,
                      onPressed: _addMany,
                    ),
                  ],
                ),
                const SizedBox(height: IlmSpace.lg),
                Text(
                  s.inThisClass(room.students.length),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: IlmSpace.sm),
                for (final student in room.students)
                  _StudentRow(
                    key: Key('student-${student.id}'),
                    student: student,
                    handLabel: _handLabel(s, student.hand),
                    onEdit: () => _edit(room.id, student),
                  ),
                const SizedBox(height: IlmSpace.xl),
                Align(
                  child: TextButton.icon(
                    key: const Key('remove-class'),
                    onPressed: () => _removeClass(room),
                    style: TextButton.styleFrom(
                      foregroundColor: IlmColors.rose,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(s.removeClass),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _edit(String classId, RosterStudent student) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _EditStudentDialog(
        student: student,
        onSave: (updated) => _roster.updateStudent(classId, updated),
        onRemove: () => _roster.removeStudent(classId, student.id),
        handLabel: (h) => _handLabel(AppStrings.of(context), h),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Material (not a coloured Container) so the checkbox rows can show
    // their tap ripple.
    return Material(
      color: IlmColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IlmRadius.lg),
        side: const BorderSide(color: IlmColors.sand),
      ),
      child: Padding(
        padding: const EdgeInsets.all(IlmSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: IlmSpace.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({
    super.key,
    required this.student,
    required this.handLabel,
    required this.onEdit,
  });

  final RosterStudent student;
  final String handLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final details = [
      if (student.rollNumber.isNotEmpty) s.rollShort(student.rollNumber),
      handLabel,
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: IlmSpace.sm),
      child: ListTile(
        minTileHeight: 56,
        title: Text(student.name),
        subtitle: Text(
          '$details\n${student.canScreen ? s.readyToScreen : s.needsConsent}',
          style: theme.textTheme.bodySmall!.copyWith(
            color: student.canScreen ? IlmColors.inkMuted : IlmColors.rose,
          ),
        ),
        isThreeLine: true,
        trailing: IconButton(
          key: Key('edit-${student.id}'),
          tooltip: s.editStudent,
          icon: const Icon(Icons.edit_outlined),
          onPressed: onEdit,
        ),
      ),
    );
  }
}

class _EditStudentDialog extends StatefulWidget {
  const _EditStudentDialog({
    required this.student,
    required this.onSave,
    required this.onRemove,
    required this.handLabel,
  });

  final RosterStudent student;
  final Future<void> Function(RosterStudent) onSave;
  final Future<void> Function() onRemove;
  final String Function(WritingHand) handLabel;

  @override
  State<_EditStudentDialog> createState() => _EditStudentDialogState();
}

class _EditStudentDialogState extends State<_EditStudentDialog> {
  late final _name = TextEditingController(text: widget.student.name);
  late final _roll = TextEditingController(text: widget.student.rollNumber);
  late WritingHand _hand = widget.student.hand;
  late bool _consent = widget.student.parentConsent;
  late bool _assent = widget.student.childAssent;
  late ConsentRecord? _record = widget.student.consent;

  Future<void> _getConsent() async {
    final record = await Navigator.of(context).push<ConsentRecord>(
      MaterialPageRoute(
        builder: (_) => ConsentFormScreen(childName: _name.text.trim()),
      ),
    );
    if (record == null || !mounted) return;
    setState(() {
      _record = record;
      _consent = true;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final navigator = Navigator.of(context);
    return AlertDialog(
      title: Text(s.editStudent),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('edit-name'),
              controller: _name,
              decoration: InputDecoration(labelText: s.studentName),
            ),
            TextField(
              key: const Key('edit-roll'),
              controller: _roll,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.rollNumber),
            ),
            const SizedBox(height: IlmSpace.sm),
            DropdownButtonFormField<WritingHand>(
              key: const Key('edit-hand'),
              initialValue: _hand,
              decoration: InputDecoration(labelText: s.writingHand),
              items: [
                for (final h in WritingHand.values)
                  DropdownMenuItem(value: h, child: Text(widget.handLabel(h))),
              ],
              onChanged: (v) => setState(() => _hand = v ?? _hand),
            ),
            CheckboxListTile(
              key: const Key('edit-consent'),
              value: _consent,
              onChanged: (v) => setState(() => _consent = v ?? false),
              title: Text(s.parentConsent),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            if (_record case final r?)
              Text(
                s.consentGiven(
                  r.parentName,
                  '${r.at.day}/${r.at.month}/${r.at.year}',
                ),
                key: const Key('consent-given'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('consent-open'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: Text(s.consentOpen),
                  onPressed: _getConsent,
                ),
              ),
            CheckboxListTile(
              key: const Key('edit-assent'),
              value: _assent,
              onChanged: (v) => setState(() => _assent = v ?? false),
              title: Text(s.childAssent),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('remove-student'),
          style: TextButton.styleFrom(foregroundColor: IlmColors.rose),
          onPressed: () async {
            await widget.onRemove();
            navigator.pop();
          },
          child: Text(s.removeStudent),
        ),
        TextButton(onPressed: () => navigator.pop(), child: Text(s.cancel)),
        TextButton(
          key: const Key('save-student'),
          onPressed: () async {
            if (_name.text.trim().isEmpty) return;
            await widget.onSave(
              widget.student.copyWith(
                name: _name.text.trim(),
                rollNumber: _roll.text.trim(),
                hand: _hand,
                parentConsent: _consent,
                childAssent: _assent,
                consent: _record,
              ),
            );
            navigator.pop();
          },
          child: Text(s.save),
        ),
      ],
    );
  }
}
