import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../data/roster.dart';
import '../../shared/widgets/ilm_button.dart';

/// Parent consent on the teacher's phone: the parent reads (or hears) a
/// short plain-language explanation in Urdu or English, gives their name
/// and relation, and agrees. Pops with a [ConsentRecord], or null.
class ConsentFormScreen extends StatefulWidget {
  const ConsentFormScreen({super.key, required this.childName});

  final String childName;

  @override
  State<ConsentFormScreen> createState() => _ConsentFormScreenState();
}

class _ConsentFormScreenState extends State<ConsentFormScreen> {
  final _name = TextEditingController();
  String _relation = 'mother';
  bool _agree = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final canSave = _agree && _name.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.consentTitle),
        leading: const BackButton(
          key: Key('consent-back'),
          color: IlmColors.white,
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: const Key('consent-form'),
          padding: const EdgeInsets.all(IlmSpace.lg),
          children: [
            Text(
              s.consentFor(widget.childName),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: IlmSpace.sm),
            Container(
              padding: const EdgeInsets.all(IlmSpace.md),
              decoration: BoxDecoration(
                color: IlmColors.white,
                borderRadius: BorderRadius.circular(IlmRadius.md),
                border: Border.all(color: IlmColors.sand),
              ),
              child: Text(
                s.consentText,
                key: const Key('consent-text'),
                style: theme.textTheme.bodyLarge!.copyWith(height: 1.5),
              ),
            ),
            const SizedBox(height: IlmSpace.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('consent-listen'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.volume_up_rounded),
                label: Text(s.consentListen),
                onPressed: () => SessionScope.read(
                  context,
                ).speaker.speak(s.consentText, urdu: s.isUrdu),
              ),
            ),
            const SizedBox(height: IlmSpace.md),
            TextField(
              key: const Key('consent-name'),
              controller: _name,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: s.consentParentName,
                filled: true,
                fillColor: IlmColors.white,
              ),
            ),
            const SizedBox(height: IlmSpace.md),
            DropdownButtonFormField<String>(
              key: const Key('consent-relation'),
              initialValue: _relation,
              decoration: InputDecoration(
                labelText: s.consentRelation,
                filled: true,
                fillColor: IlmColors.white,
              ),
              items: [
                DropdownMenuItem(value: 'mother', child: Text(s.relMother)),
                DropdownMenuItem(value: 'father', child: Text(s.relFather)),
                DropdownMenuItem(value: 'guardian', child: Text(s.relGuardian)),
              ],
              onChanged: (v) => setState(() => _relation = v ?? _relation),
            ),
            const SizedBox(height: IlmSpace.sm),
            CheckboxListTile(
              key: const Key('consent-agree'),
              value: _agree,
              onChanged: (v) => setState(() => _agree = v ?? false),
              title: Text(s.consentAgree),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: IlmSpace.md),
            IlmButton(
              key: const Key('consent-save'),
              label: s.consentSave,
              icon: Icons.check,
              onPressed: canSave
                  ? () => Navigator.of(context).pop(
                      ConsentRecord(
                        parentName: _name.text.trim(),
                        relation: _relation,
                        language: s.isUrdu ? 'ur' : 'en',
                        at: DateTime.now(),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
