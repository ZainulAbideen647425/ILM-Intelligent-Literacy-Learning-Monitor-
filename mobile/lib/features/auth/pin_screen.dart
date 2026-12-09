import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/security/pin_service.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';
import '../../shared/widgets/pin_pad.dart';

enum PinMode { create, unlock }

/// Full-screen PIN: create (enter + confirm) on first sign-in, unlock after.
class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.mode});

  final PinMode mode;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _pad = GlobalKey<PinPadState>();
  String? _firstEntry;
  String? _message;
  bool _messageIsError = false;

  /// Digits typed so far; Jugnu's antenna glows brighter with each one.
  int _typed = 0;

  /// Last unlock result, which decides Jugnu's pose.
  PinStatus? _status;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final title = widget.mode == PinMode.unlock
        ? s.enterPin
        : _firstEntry == null
        ? s.createPin
        : s.confirmPin;

    final teacher = SessionScope.of(context).teacher;
    final (JugnuPose pose, String label) = switch (_status) {
      PinStatus.locked => (JugnuPose.sleep, s.mascotNap),
      PinStatus.wrong => (JugnuPose.curious, s.mascotHmm),
      _ => (JugnuPose.cover, s.mascotCover),
    };
    final mood = switch (_status) {
      PinStatus.locked => s.pinNap,
      PinStatus.wrong => s.pinHmm,
      _ => s.pinNotLooking,
    };

    return Scaffold(
      backgroundColor: IlmColors.cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            IlmSpace.xl,
            IlmSpace.lg,
            IlmSpace.xl,
            IlmSpace.xl,
          ),
          // Full width so the chip, Jugnu and keypad sit in the middle.
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                if (teacher != null) ...[
                  _TeacherChip(
                    text: s.greetTeacher(teacher.firstName),
                    initial: teacher.firstName,
                  ),
                  const SizedBox(height: IlmSpace.md),
                ],
                Jugnu(
                  key: const Key('pin-jugnu'),
                  pose: pose,
                  size: 140,
                  glow: _status == PinStatus.locked
                      ? 0.1
                      : 0.15 + 0.85 * _typed / 4,
                  semanticLabel: label,
                ),
                const SizedBox(height: IlmSpace.sm),
                Text(
                  mood,
                  key: const Key('pin-mood'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
                const SizedBox(height: IlmSpace.md),
                PinEntry(
                  padKey: _pad,
                  title: title,
                  help: widget.mode == PinMode.create && _firstEntry == null
                      ? s.createPinHelp
                      : null,
                  message: _message,
                  messageIsError: _messageIsError,
                  onChanged: (n) => setState(() => _typed = n),
                  onCompleted: (pin) => widget.mode == PinMode.create
                      ? _onCreate(pin)
                      : _onUnlock(pin),
                ),
                // Remembered phones open here: another teacher can leave.
                if (widget.mode == PinMode.unlock && teacher != null)
                  TextButton(
                    key: const Key('pin-not-you'),
                    style: TextButton.styleFrom(
                      foregroundColor: IlmColors.aubergine,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: SessionScope.read(context).signOut,
                    child: Text(s.notYouSignOut(teacher.firstName)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onCreate(String pin) async {
    final s = AppStrings.of(context);
    if (_firstEntry == null) {
      setState(() {
        _firstEntry = pin;
        _message = null;
      });
      _pad.currentState?.clear();
      return;
    }
    if (pin != _firstEntry) {
      setState(() {
        _firstEntry = null;
        _message = s.pinMismatch;
        _messageIsError = true;
      });
      _pad.currentState?.clear();
      return;
    }
    await SessionScope.read(context).createPin(pin);
  }

  Future<void> _onUnlock(String pin) async {
    final session = SessionScope.read(context);
    final ok = await verifyPinWithFeedback(
      context: context,
      pins: session.pins,
      pin: pin,
      onMessage: (m) => setState(() {
        _message = m;
        _messageIsError = true;
      }),
      onStatus: (status) => setState(() => _status = status),
    );
    if (!mounted) return;
    if (ok) {
      session.unlock();
    } else {
      _pad.currentState?.clear();
    }
  }
}

/// Shared check used by the unlock screen and the child-mode exit dialog.
Future<bool> verifyPinWithFeedback({
  required BuildContext context,
  required PinService pins,
  required String pin,
  required ValueChanged<String> onMessage,
  ValueChanged<PinStatus>? onStatus,
}) async {
  final s = AppStrings.of(context);
  final result = await pins.verify(pin);
  onStatus?.call(result.status);
  switch (result.status) {
    case PinStatus.ok:
      return true;
    case PinStatus.wrong:
      onMessage(s.wrongPin(result.attemptsLeft));
    case PinStatus.locked:
      onMessage(s.pinLocked(result.lockRemaining.inSeconds.clamp(1, 999)));
  }
  return false;
}

/// Title, optional help line, feedback message and the pad.
class PinEntry extends StatelessWidget {
  const PinEntry({
    super.key,
    required this.padKey,
    required this.title,
    required this.onCompleted,
    this.help,
    this.message,
    this.messageIsError = false,
    this.onChanged,
  });

  final ValueChanged<int>? onChanged;

  final GlobalKey<PinPadState> padKey;
  final String title;
  final String? help;
  final String? message;
  final bool messageIsError;
  final ValueChanged<String> onCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          key: const Key('pin-title'),
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        if (help != null) ...[
          const SizedBox(height: IlmSpace.sm),
          Text(
            help!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: IlmColors.inkMuted,
            ),
          ),
        ],
        const SizedBox(height: IlmSpace.md),
        SizedBox(
          height: 52,
          child: message == null
              ? null
              : Semantics(
                  liveRegion: true,
                  child: Text(
                    message!,
                    key: const Key('pin-message'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: messageIsError
                          ? IlmColors.rose
                          : IlmColors.peacock,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
        PinPad(key: padKey, onCompleted: onCompleted, onChanged: onChanged),
      ],
    );
  }
}

/// "Salaam, Saima!" chip with the teacher's initial.
class _TeacherChip extends StatelessWidget {
  const _TeacherChip({required this.text, required this.initial});

  final String text;
  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('teacher-chip'),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 14, 4),
      decoration: BoxDecoration(
        color: IlmColors.lavender,
        borderRadius: BorderRadius.circular(IlmRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: CircleAvatar(
              radius: 15,
              backgroundColor: IlmColors.aubergine,
              child: Text(
                initial.isEmpty ? '' : initial.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: IlmColors.cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: IlmSpace.sm),
          Flexible(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.titleMedium!.copyWith(color: IlmColors.aubergine),
            ),
          ),
        ],
      ),
    );
  }
}
