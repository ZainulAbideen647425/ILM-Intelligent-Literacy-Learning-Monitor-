import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/parents/parent_notice.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';
import '../register/register_controller.dart';

/// Teacher-only: invite a parent to talk, by WhatsApp or email.
///
/// The app only fills in the message and opens WhatsApp (or the email app);
/// the teacher reads it and presses send there. Nothing is sent without
/// consent, and the message never contains results, scores or labels.
class NotifyParentScreen extends StatefulWidget {
  const NotifyParentScreen({
    super.key,
    required this.student,
    required this.classRoom,
    required this.controller,
  });

  final Child student;
  final ClassRoom classRoom;
  final RegisterController controller;

  @override
  State<NotifyParentScreen> createState() => _NotifyParentScreenState();
}

class _NotifyParentScreenState extends State<NotifyParentScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _when = TextEditingController();
  final _message = TextEditingController();
  String _language = 'ur';
  bool _mayContact = false;

  /// True once the teacher has typed in the message box; then the app stops
  /// rewriting it when the other fields change.
  bool _edited = false;
  String? _error;
  bool _loaded = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _rebuildMessage();
    SessionScope.read(context).parents.read(widget.student.id).then((saved) {
      if (!mounted || saved == null) return;
      setState(() {
        _name.text = saved.name;
        _phone.text = saved.phone;
        _email.text = saved.email;
        _language = saved.language;
        _mayContact = saved.mayContact;
      });
      _rebuildMessage();
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _when, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  void _rebuildMessage({bool force = false}) {
    if (_edited && !force) return;
    final teacher = SessionScope.read(context).teacher;
    setState(() {
      _edited = false;
      _message.text = ParentMessage.body(
        language: _language,
        parent: _name.text,
        child: widget.student.firstName,
        teacher: teacher?.name ?? '',
        className: widget.classRoom.name,
        day: _when.text,
      );
    });
  }

  Future<void> _send(NoticeChannel channel) async {
    final s = AppStrings.of(context);
    final session = SessionScope.read(context);
    String? error;
    Uri? uri;
    if (!_mayContact) {
      error = s.mayContactNeeded;
    } else if (channel == NoticeChannel.whatsapp) {
      final mobile = ParentMessage.normaliseMobile(_phone.text);
      if (mobile == null) {
        error = s.invalidMobile;
      } else {
        uri = ParentMessage.whatsapp(mobile, _message.text);
      }
    } else if (!ParentMessage.isEmail(_email.text)) {
      error = s.invalidParentEmail;
    } else {
      uri = ParentMessage.email(
        _email.text,
        ParentMessage.subject(
          language: _language,
          child: widget.student.firstName,
        ),
        _message.text,
      );
    }
    if (error != null || uri == null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });
    await session.parents.write(
      widget.student.id,
      ParentContact(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        language: _language,
        mayContact: _mayContact,
      ),
    );
    final opened = await session.openExternal(uri);
    if (!mounted) return;
    if (!opened) {
      setState(() {
        _busy = false;
        _error = s.openFailed;
      });
      return;
    }
    widget.controller.recordParentNotice(
      widget.student.id,
      channel,
      DateTime.now(),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(s.openedPressSend)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    InputDecoration field(String label) =>
        InputDecoration(labelText: label, border: const OutlineInputBorder());

    return Scaffold(
      appBar: AppBar(
        title: Text(s.notifyParent),
        leading: const BackButton(
          key: Key('notify-back'),
          color: IlmColors.white,
        ),
      ),
      // A plain scrolling column (not a lazy list) so fields scrolled out of
      // view keep their text and stay reachable.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(IlmSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.student.displayName,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: IlmSpace.xs),
            Text(s.notifyParentIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: IlmSpace.lg),
            TextField(
              key: const Key('parent-name'),
              controller: _name,
              decoration: field(s.parentName),
              onChanged: (_) => _rebuildMessage(),
            ),
            const SizedBox(height: IlmSpace.md),
            TextField(
              key: const Key('parent-mobile'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: field(s.parentMobile),
            ),
            const SizedBox(height: IlmSpace.md),
            TextField(
              key: const Key('parent-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: field(s.parentEmail),
            ),
            const SizedBox(height: IlmSpace.md),
            Text(s.messageLanguage, style: theme.textTheme.titleSmall),
            const SizedBox(height: IlmSpace.xs),
            SegmentedButton<String>(
              key: const Key('message-language'),
              segments: const [
                ButtonSegment(value: 'ur', label: Text('اردو')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {_language},
              onSelectionChanged: (value) {
                _language = value.first;
                _rebuildMessage(force: true);
              },
            ),
            const SizedBox(height: IlmSpace.md),
            TextField(
              key: const Key('meeting-when'),
              controller: _when,
              decoration: field(s.meetingWhen),
              onChanged: (_) => _rebuildMessage(),
            ),
            const SizedBox(height: IlmSpace.sm),
            CheckboxListTile(
              key: const Key('may-contact'),
              value: _mayContact,
              onChanged: (v) => setState(() => _mayContact = v ?? false),
              title: Text(s.mayContact),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: IlmSpace.sm),
            TextField(
              key: const Key('parent-message'),
              controller: _message,
              minLines: 5,
              maxLines: 10,
              textDirection: _language == 'ur'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              decoration: field(s.messageLabel),
              onChanged: (_) => _edited = true,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('reset-message'),
                onPressed: () => _rebuildMessage(force: true),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(s.resetMessage),
              ),
            ),
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  key: const Key('notify-error'),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: IlmColors.rose,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: IlmSpace.sm),
            ],
            IlmButton(
              key: const Key('send-whatsapp'),
              label: s.sendWhatsApp,
              icon: Icons.chat_rounded,
              onPressed: _busy ? null : () => _send(NoticeChannel.whatsapp),
            ),
            const SizedBox(height: IlmSpace.md),
            IlmButton(
              key: const Key('send-email'),
              label: s.sendEmail,
              icon: Icons.mail_outline_rounded,
              variant: IlmButtonVariant.secondary,
              onPressed: _busy ? null : () => _send(NoticeChannel.email),
            ),
            const SizedBox(height: IlmSpace.xl),
          ],
        ),
      ),
    );
  }
}
