import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';
import 'add_class_screen.dart';

/// Bottom sheet: pick the class for the register, or add a new one.
Future<void> showClassPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => const _ClassPicker(),
  );
}

class _ClassPicker extends StatelessWidget {
  const _ClassPicker();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final session = SessionScope.of(context);
    return ListenableBuilder(
      listenable: session.roster,
      builder: (context, _) {
        final classes = session.roster.classes;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              IlmSpace.lg,
              0,
              IlmSpace.lg,
              IlmSpace.lg,
            ),
            child: Column(
              key: const Key('class-picker'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.myClasses, style: theme.textTheme.titleLarge),
                const SizedBox(height: IlmSpace.sm),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in classes)
                        _ClassTile(
                          key: Key('pick-${c.id}'),
                          title: c.name,
                          subtitle: s.studentsCount(c.students.length),
                          selected: session.classId == c.id,
                          onTap: () => _pick(context, c.id),
                        ),
                      // The sample class is only for trying ILM without a
                      // school server.
                      if (!session.connected)
                        _ClassTile(
                          key: const Key('pick-${AppSession.sampleClassId}'),
                          title: 'Class 3-B',
                          subtitle: s.sampleClassTag,
                          selected: session.classId == AppSession.sampleClassId,
                          onTap: () => _pick(context, AppSession.sampleClassId),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: IlmSpace.md),
                IlmButton(
                  key: const Key('add-class'),
                  label: s.addClass,
                  icon: Icons.add_rounded,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AddClassScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _pick(BuildContext context, String classId) {
    SessionScope.read(context).selectClass(classId);
    Navigator.of(context).pop();
  }
}

class _ClassTile extends StatelessWidget {
  const _ClassTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      selected: selected,
      selectedColor: IlmColors.aubergine,
      selectedTileColor: IlmColors.lavender,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IlmRadius.md),
      ),
      leading: Icon(
        selected ? Icons.check_circle_rounded : Icons.class_outlined,
        color: IlmColors.aubergine,
      ),
      title: Text(title, textDirection: TextDirection.ltr),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }
}
