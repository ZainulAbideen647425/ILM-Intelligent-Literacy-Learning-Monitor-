import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';

/// Create a class on this phone: grade, section and medium.
class AddClassScreen extends StatefulWidget {
  const AddClassScreen({super.key});

  @override
  State<AddClassScreen> createState() => _AddClassScreenState();
}

class _AddClassScreenState extends State<AddClassScreen> {
  static const _sections = ['A', 'B', 'C', 'D', 'E', 'F'];

  int _grade = 1;
  String _section = 'A';
  String _medium = 'ur';
  String? _error;
  bool _busy = false;

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final session = SessionScope.read(context);
    if (session.roster.hasClass(_grade, _section)) {
      setState(() => _error = s.classExists);
      return;
    }
    setState(() => _busy = true);
    final created = await session.roster.addClass(
      grade: _grade,
      section: _section,
      medium: _medium,
    );
    if (!mounted) return;
    session.selectClass(created.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.addClass),
        leading: const BackButton(color: IlmColors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(IlmSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.grade, style: theme.textTheme.titleMedium),
            const SizedBox(height: IlmSpace.sm),
            Wrap(
              spacing: IlmSpace.sm,
              runSpacing: IlmSpace.sm,
              children: [
                for (var g = 1; g <= 5; g++)
                  ChoiceChip(
                    key: Key('grade-$g'),
                    label: Text('$g'),
                    selected: _grade == g,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() {
                      _grade = g;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: IlmSpace.lg),
            Text(s.section, style: theme.textTheme.titleMedium),
            const SizedBox(height: IlmSpace.sm),
            Wrap(
              spacing: IlmSpace.sm,
              runSpacing: IlmSpace.sm,
              children: [
                for (final sec in _sections)
                  ChoiceChip(
                    key: Key('section-$sec'),
                    label: Text(sec),
                    selected: _section == sec,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() {
                      _section = sec;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: IlmSpace.lg),
            Text(s.medium, style: theme.textTheme.titleMedium),
            const SizedBox(height: IlmSpace.sm),
            SegmentedButton<String>(
              key: const Key('medium'),
              segments: [
                ButtonSegment(value: 'ur', label: Text(s.mediumUrdu)),
                ButtonSegment(value: 'en', label: Text(s.mediumEnglish)),
              ],
              selected: {_medium},
              onSelectionChanged: (v) => setState(() => _medium = v.first),
            ),
            const SizedBox(height: IlmSpace.xl),
            Text(
              'Class $_grade-$_section',
              key: const Key('class-preview'),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.headlineMedium,
            ),
            if (_error != null) ...[
              const SizedBox(height: IlmSpace.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  key: const Key('class-error'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: IlmColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: IlmSpace.lg),
            IlmButton(
              key: const Key('save-class'),
              label: s.saveClass,
              icon: Icons.check_rounded,
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
