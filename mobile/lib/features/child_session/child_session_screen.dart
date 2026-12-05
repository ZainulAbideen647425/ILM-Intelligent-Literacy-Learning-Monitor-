import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/session_capture.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/bead_progress.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/jugnu.dart';
import '../../shared/widgets/pin_pad.dart';
import '../../shared/widgets/truck_art.dart';
import '../auth/pin_screen.dart';
import 'prompts.dart';
import 'reading_controller.dart';
import 'widgets/celebration_view.dart';
import 'widgets/prompt_card.dart';
import 'widgets/writing_canvas.dart';
import 'writing_controller.dart';

/// Child mode (screen 2 of the design). The system back button and gestures
/// cannot leave; only the teacher can, with the PIN (lock icon).
///
/// Flow: hand-over screen → one writing step per writing prompt (patterned
/// frame, plain white canvas, Again / Done, beads, no score) → one
/// reading-aloud step per passage (Urdu, then English) → the animated
/// "all done" celebration with Jugnu → Continue pops with a
/// [SessionCapture]. The prompts are this child's own plan from
/// [PromptPlanner].
class ChildSessionScreen extends StatefulWidget {
  const ChildSessionScreen({
    super.key,
    required this.student,
    required this.prompts,
  });

  final Child student;
  final List<ScreeningPrompt> prompts;

  @override
  State<ChildSessionScreen> createState() => _ChildSessionScreenState();
}

class _ChildSessionScreenState extends State<ChildSessionScreen> {
  final _writing = WritingController();
  final _samples = <WritingSample>[];
  final _canvasKey = GlobalKey();

  /// One recorder per reading passage, so each passage keeps its own audio.
  final _readers = <String, ReadingController>{};
  late final DateTime _startedAt = DateTime.now();

  bool _begun = false;
  bool _celebrating = false;
  int _step = 0;

  ScreeningPrompt get _prompt => widget.prompts[_step];

  /// Recorder for the current reading step (null on writing steps).
  ReadingController? get _reading => _readers[_prompt.id];

  @override
  void dispose() {
    _writing.dispose();
    for (final reader in _readers.values) {
      reader.dispose();
    }
    super.dispose();
  }

  void _begin() {
    setState(() => _begun = true);
    _enterStep();
  }

  void _enterStep() {
    if (_prompt.kind == PromptKind.writing) {
      _writing.clear();
    } else {
      _readers.putIfAbsent(
        _prompt.id,
        () =>
            ReadingController(SessionScope.read(context).audioCaptureFactory()),
      );
    }
  }

  void _doneWriting() {
    final size = _canvasKey.currentContext?.size ?? Size.zero;
    _samples.add(
      _writing.toSample(_prompt.id, width: size.width, height: size.height),
    );
    _advance();
  }

  void _advance() {
    if (_step < widget.prompts.length - 1) {
      setState(() => _step++);
      _enterStep();
      return;
    }
    setState(() => _celebrating = true);
  }

  /// Leaves the celebration and hands the finished session back.
  void _finish() {
    Navigator.of(context).pop(
      SessionCapture(
        childId: widget.student.id,
        startedAt: _startedAt,
        writing: List.of(_samples),
        readings: [
          for (final prompt in widget.prompts.where(
            (p) => p.kind == PromptKind.reading,
          ))
            if (_readers[prompt.id]?.audioPath case final path?)
              ReadingSample(promptId: prompt.id, audioPath: path),
        ],
      ),
    );
  }

  Future<void> _requestExit() async {
    await _reading?.stopRecording();
    if (!mounted) return;
    final exit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _TeacherExitDialog(),
    );
    if (exit == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // After the last task, back behaves like Continue: the work is saved.
        if (_celebrating) {
          _finish();
        } else {
          _requestExit();
        }
      },
      child: _celebrating
          ? Scaffold(
              backgroundColor: IlmColors.aubergine,
              body: CelebrationView(onContinue: _finish),
            )
          : Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(IlmSpace.lg),
                  child: _begun ? _stepView(context) : _handOver(context),
                ),
              ),
            ),
    );
  }

  Widget _topBar(BuildContext context, {bool beads = true}) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        if (beads) BeadProgress(current: _step, total: widget.prompts.length),
        const Spacer(),
        IconButton(
          key: const Key('teacher-exit'),
          tooltip: s.teacherExit,
          icon: const Icon(Icons.lock_outline, color: IlmColors.inkMuted),
          onPressed: _requestExit,
        ),
      ],
    );
  }

  Widget _handOver(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      children: [
        _topBar(context, beads: false),
        const Spacer(),
        Flexible(
          flex: 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Jugnu(
              key: const Key('handover-jugnu'),
              pose: JugnuPose.curious,
              size: 180,
              semanticLabel: s.mascotCurious,
            ),
          ),
        ),
        const SizedBox(height: IlmSpace.lg),
        Text(
          s.handTo(widget.student.firstName),
          key: const Key('hand-to'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: IlmSpace.xl),
        const TruckArtBand(),
        const Spacer(),
        IlmButton(
          key: const Key('begin'),
          label: s.begin,
          icon: Icons.play_arrow_rounded,
          onPressed: _begin,
        ),
      ],
    );
  }

  Widget _stepView(BuildContext context) {
    final s = AppStrings.of(context);
    final isWriting = _prompt.kind == PromptKind.writing;
    return Column(
      children: [
        _topBar(context),
        const SizedBox(height: IlmSpace.sm),
        PromptCard(key: ValueKey(_prompt.id), prompt: _prompt),
        const SizedBox(height: IlmSpace.md),
        Expanded(
          child: isWriting
              ? TruckArtFrame(
                  child: WritingCanvas(key: _canvasKey, controller: _writing),
                )
              : Center(
                  child: SingleChildScrollView(
                    child: ReadingPanel(
                      controller: _reading!,
                      onRecord: () => _reading!.startRecording(
                        'ilm_${widget.student.id}_${_prompt.id}.wav',
                      ),
                      onStop: _reading!.stopRecording,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: IlmSpace.lg),
        ListenableBuilder(
          listenable: isWriting ? _writing : _reading!,
          builder: (context, _) {
            final canFinish = isWriting
                ? _writing.hasInk
                : _reading!.hasUsableRecording;
            return Row(
              children: [
                Expanded(
                  child: IlmButton(
                    key: const Key('again'),
                    label: s.again,
                    variant: IlmButtonVariant.secondary,
                    onPressed: isWriting ? _writing.clear : _reading!.reset,
                  ),
                ),
                const SizedBox(width: IlmSpace.md),
                Expanded(
                  child: IlmButton(
                    key: const Key('done'),
                    label: s.done,
                    icon: Icons.check,
                    onPressed: canFinish
                        ? (isWriting ? _doneWriting : _advance)
                        : null,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TeacherExitDialog extends StatefulWidget {
  const _TeacherExitDialog();

  @override
  State<_TeacherExitDialog> createState() => _TeacherExitDialogState();
}

class _TeacherExitDialogState extends State<_TeacherExitDialog> {
  final _pad = GlobalKey<PinPadState>();
  String? _message;

  Future<void> _check(String pin) async {
    final ok = await verifyPinWithFeedback(
      context: context,
      pins: SessionScope.read(context).pins,
      pin: pin,
      onMessage: (m) => setState(() => _message = m),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      _pad.currentState?.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Dialog(
      backgroundColor: IlmColors.cream,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(IlmSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PinEntry(
              padKey: _pad,
              title: s.exitChildMode,
              message: _message,
              messageIsError: true,
              onCompleted: _check,
            ),
            const SizedBox(height: IlmSpace.md),
            TextButton(
              key: const Key('cancel-exit'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
