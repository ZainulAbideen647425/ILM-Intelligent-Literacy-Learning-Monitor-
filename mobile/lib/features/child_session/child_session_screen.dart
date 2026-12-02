import 'dart:math' as math;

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
import 'item_task_controller.dart';
import 'reading_controller.dart';
import 'widgets/celebration_view.dart';
import 'widgets/prompt_card.dart';
import 'widgets/writing_canvas.dart';
import 'writing_controller.dart';

/// Child mode (screen 2 of the design). The system back button and gestures
/// cannot leave; only the teacher can, with the PIN (lock icon).
///
/// Flow: hand-over screen → practice circle → one dictation step per
/// writing prompt (the teacher says the word; patterned frame, plain white
/// canvas, Again / Done, beads, no score) → "Story time" quiet reminder →
/// one recording per spoken task (sound games, repeat after me, letter
/// sounds, rapid naming, word lists, passages) → the animated "all done" celebration with Jugnu → Continue
/// pops with a [SessionCapture]. The prompts are this child's own plan from
/// [PromptPlanner].
class ChildSessionScreen extends StatefulWidget {
  const ChildSessionScreen({
    super.key,
    required this.student,
    required this.prompts,
    this.resume,
  });

  final Child student;
  final List<ScreeningPrompt> prompts;

  /// A paused session to continue: finished steps are kept and the child
  /// starts again at [SessionProgress.step] (no practice).
  final SessionProgress? resume;

  @override
  State<ChildSessionScreen> createState() => _ChildSessionScreenState();
}

class _ChildSessionScreenState extends State<ChildSessionScreen>
    with TickerProviderStateMixin {
  final _writing = WritingController();

  /// Practice canvas before the real tasks. Never saved.
  final _practice = WritingController();

  /// Jugnu's one-second "You're doing great!" peek halfway through.
  late final AnimationController _cheer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  /// 20-second stretch break before letter sounds (a visual countdown; the
  /// child continues whenever ready).
  late final AnimationController _breakClock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _onBreak = false;

  late final _samples = <WritingSample>[...?widget.resume?.writing];

  /// Recordings kept from before a pause.
  late final _restored = <ReadingSample>[...?widget.resume?.readings];
  late final int _resumedAt = widget.resume?.step ?? 0;
  final _canvasKey = GlobalKey();

  /// One recorder per reading passage, so each passage keeps its own audio.
  final _readers = <String, ReadingController>{};

  /// Sound games and repeat after me: the phone asks one item at a time.
  final _items = <String, ItemTaskController>{};
  late final DateTime _startedAt =
      widget.resume?.startedAt ?? DateTime.now();

  bool _begun = false;
  bool _practising = false;
  bool _quietReminder = false;
  bool _celebrating = false;
  late int _step = widget.resume?.step ?? 0;

  ScreeningPrompt get _prompt => widget.prompts[_step];

  /// Recorder for the current reading step (null on writing steps).
  ReadingController? get _reading => _readers[_prompt.id];

  ItemTaskController? get _itemTask => _items[_prompt.id];

  static bool _isItemTask(ScreeningPrompt p) =>
      p.task == PromptTask.phonological ||
      p.task == PromptTask.nonWordRepetition;

  /// Dictation: the phone says the word (microphone is not in use).
  void _sayWord() => SessionScope.read(
    context,
  ).speaker.speak(_prompt.text, urdu: _prompt.isUrdu, clip: _prompt.id);

  @override
  void dispose() {
    _cheer.dispose();
    _breakClock.dispose();
    _practice.dispose();
    _writing.dispose();
    for (final reader in _readers.values) {
      reader.dispose();
    }
    for (final task in _items.values) {
      task.dispose();
    }
    super.dispose();
  }

  /// Start → practice step ("Draw a circle with me!"). A resumed session
  /// skips the practice and goes back to the step where it paused.
  void _begin() {
    if (widget.resume != null) {
      setState(() {
        _begun = true;
        _quietReminder = _prompt.kind == PromptKind.reading;
      });
      if (!_quietReminder) _enterStep();
      return;
    }
    setState(() {
      _begun = true;
      _practising = true;
    });
  }

  /// The break comes before the letter sounds, after the four listening
  /// tasks.
  bool _isBreakPoint(int step) =>
      step > 0 &&
      widget.prompts[step].task == PromptTask.letterSounds &&
      widget.prompts[step - 1].task != PromptTask.letterSounds;

  void _endBreak() {
    _breakClock.stop();
    setState(() => _onBreak = false);
    _enterStep();
  }

  /// Practice done → the first real task.
  void _endPractice() {
    setState(() => _practising = false);
    _enterStep();
  }

  /// Before the first reading step: "Story time! Shhh…".
  void _endQuietReminder() {
    setState(() => _quietReminder = false);
    _enterStep();
  }

  void _enterStep() {
    // Jugnu's cheer when the writing is done and talking begins (after the
    // quiet reminder, so the child sees it).
    if (_step > 0 &&
        _prompt.kind == PromptKind.reading &&
        widget.prompts[_step - 1].kind == PromptKind.writing) {
      _cheer.forward(from: 0);
    }
    if (_prompt.kind == PromptKind.writing) {
      _writing.clear();
      _sayWord();
    } else if (_isItemTask(_prompt)) {
      final session = SessionScope.read(context);
      _items.putIfAbsent(
        _prompt.id,
        () => ItemTaskController(
          prompt: _prompt,
          childId: widget.student.id,
          speaker: session.speaker,
          capture: session.audioCaptureFactory(),
        ),
      );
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
      final wasWriting = _prompt.kind == PromptKind.writing;
      setState(() => _step++);
      if (wasWriting && _prompt.kind == PromptKind.reading) {
        setState(() => _quietReminder = true);
        return;
      }
      if (_isBreakPoint(_step)) {
        setState(() => _onBreak = true);
        _breakClock.forward(from: 0);
        return;
      }
      _enterStep();
      return;
    }
    setState(() => _celebrating = true);
  }

  /// "Again" on a spoken step: record this step from the start.
  void _again() {
    if (_itemTask case final task?) {
      task.restart();
    } else {
      _reading!.reset();
    }
  }

  /// Recordings of spoken steps finished in this sitting, before [end].
  List<ReadingSample> _readingsBefore(int end) => [
    ..._restored,
    for (final prompt in widget.prompts.sublist(_resumedAt, end).where(
      (p) => p.kind == PromptKind.reading,
    ))
      if (_items[prompt.id] case final task?) ...[
        if (task.isFinished)
          for (final MapEntry(key: i, value: path) in task.answers.entries)
            if (path != null)
              ReadingSample(promptId: prompt.id, audioPath: path, item: i + 1),
      ] else if (_readers[prompt.id]?.audioPath case final path?)
        ReadingSample(promptId: prompt.id, audioPath: path),
  ];

  /// Finished steps so far, for "Pause and continue later".
  SessionProgress _progress() => SessionProgress(
    childId: widget.student.id,
    promptIds: [for (final p in widget.prompts) p.id],
    step: _step,
    startedAt: _startedAt,
    writing: List.of(_samples),
    readings: _readingsBefore(_step),
  );

  /// Leaves the celebration and hands the finished session back.
  void _finish() {
    Navigator.of(context).pop(
      SessionCapture(
        childId: widget.student.id,
        startedAt: _startedAt,
        writing: List.of(_samples),
        readings: _readingsBefore(widget.prompts.length),
      ),
    );
  }

  Future<void> _requestExit() async {
    await _reading?.stopRecording();
    // A one-at-a-time task starts again from its first item.
    await _itemTask?.restart();
    if (!mounted) return;
    final exit = await showDialog<_ExitChoice>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TeacherExitDialog(canPause: _begun),
    );
    if (!mounted) return;
    switch (exit) {
      case _ExitChoice.pause:
        Navigator.of(context).pop(_progress());
      case _ExitChoice.discard:
        Navigator.of(context).pop();
      case null:
    }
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
                  child: !_begun
                      ? _handOver(context)
                      : _practising
                      ? _practiceView(context)
                      : _onBreak
                      ? _breakView(context)
                      : _quietReminder
                      ? _quietView(context)
                      : Stack(
                          children: [
                            _stepView(context),
                            _HalfwayCheer(animation: _cheer),
                          ],
                        ),
                ),
              ),
            ),
    );
  }

  Widget _topBar(BuildContext context, {bool beads = true}) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        // 13 steps: smaller fireflies, and never wider than the bar.
        Expanded(
          child: beads
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: BeadProgress(
                      current: _step,
                      total: widget.prompts.length,
                      beadSize: widget.prompts.length > 8 ? 14 : 20,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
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
        if (widget.resume != null) ...[
          const SizedBox(height: IlmSpace.sm),
          Text(
            s.resumeNote(widget.student.firstName),
            key: const Key('resume-note'),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge!.copyWith(color: IlmColors.peacock),
          ),
        ],
        if (SessionScope.of(context).teacher case final teacher?) ...[
          const SizedBox(height: IlmSpace.sm),
          Text(
            s.teacherWithYou(teacher.firstName),
            key: const Key('teacher-with-you'),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge!.copyWith(color: IlmColors.inkMuted),
          ),
        ],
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

  Widget _practiceView(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const Key('practice'),
      children: [
        _topBar(context, beads: false),
        Row(
          children: [
            Jugnu(
              pose: JugnuPose.point,
              size: 84,
              glow: 0.8,
              semanticLabel: s.mascotPoint,
            ),
            const SizedBox(width: IlmSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IlmSpace.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: IlmColors.lavender,
                      borderRadius: BorderRadius.circular(IlmRadius.pill),
                    ),
                    child: Text(
                      s.practiceBadge,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(height: IlmSpace.xs),
                  Text(s.practiceTitle, style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: IlmSpace.md),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: IlmColors.lavenderDeep, width: 3),
              borderRadius: BorderRadius.circular(IlmRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: WritingCanvas(
                      key: const Key('practice-canvas'),
                      controller: _practice,
                    ),
                  ),
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _DottedCirclePainter()),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: IlmSpace.sm),
        Text(
          s.practiceHint,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: IlmColors.inkMuted,
          ),
        ),
        const SizedBox(height: IlmSpace.md),
        Row(
          children: [
            Expanded(
              child: IlmButton(
                key: const Key('practice-again'),
                label: s.again,
                variant: IlmButtonVariant.secondary,
                onPressed: _practice.clear,
              ),
            ),
            const SizedBox(width: IlmSpace.md),
            Expanded(
              child: IlmButton(
                key: const Key('practice-done'),
                label: s.practiceReady,
                onPressed: _endPractice,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// "Stretch time!": Jugnu cheers, a 20-second ring runs down, and the
  /// child continues whenever ready.
  Widget _breakView(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const Key('break'),
      children: [
        _topBar(context),
        const Spacer(),
        SizedBox.square(
          dimension: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _breakClock,
                    builder: (context, _) => CircularProgressIndicator(
                      value: 1 - _breakClock.value,
                      strokeWidth: 8,
                      backgroundColor: IlmColors.sand,
                      color: IlmColors.marigold,
                    ),
                  ),
                ),
              ),
              Jugnu(
                pose: JugnuPose.cheer,
                size: 150,
                glow: 0.8,
                semanticLabel: s.mascotCheer,
              ),
            ],
          ),
        ),
        const SizedBox(height: IlmSpace.lg),
        Text(
          s.breakTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: IlmSpace.sm),
        Text(
          s.breakBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const Spacer(),
        IlmButton(
          key: const Key('break-done'),
          label: s.breakReady,
          onPressed: _endBreak,
        ),
      ],
    );
  }

  Widget _quietView(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const Key('quiet-reminder'),
      children: [
        _topBar(context),
        const Spacer(),
        Flexible(
          flex: 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Jugnu(
              pose: JugnuPose.quiet,
              size: 200,
              glow: 0.5,
              semanticLabel: s.mascotQuiet,
            ),
          ),
        ),
        const SizedBox(height: IlmSpace.lg),
        Text(
          s.quietTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: IlmSpace.sm),
        Text(
          s.quietBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const Spacer(),
        IlmButton(
          key: const Key('quiet-ready'),
          label: s.quietReady,
          onPressed: _endQuietReminder,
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
        if (isWriting) ...[
          PromptCard(
            key: ValueKey(_prompt.id),
            prompt: _prompt,
            onHear: _sayWord,
          ),
          const SizedBox(height: IlmSpace.md),
          Expanded(
            child: TruckArtFrame(
              child: WritingCanvas(key: _canvasKey, controller: _writing),
            ),
          ),
        ] else ...[
          // Lists and questions can be tall: the card scrolls, the
          // microphone stays in view.
          Expanded(
            child: SingleChildScrollView(
              child: PromptCard(key: ValueKey(_prompt.id), prompt: _prompt),
            ),
          ),
          const SizedBox(height: IlmSpace.md),
          if (_itemTask case final task?)
            ItemTaskPanel(controller: task)
          else
            ReadingPanel(
              controller: _reading!,
              onRecord: () => _reading!.startRecording(
                'ilm_${widget.student.id}_${_prompt.id}.wav',
              ),
              onStop: _reading!.stopRecording,
            ),
        ],
        const SizedBox(height: IlmSpace.lg),
        ListenableBuilder(
          listenable: isWriting ? _writing : (_itemTask ?? _reading!),
          builder: (context, _) {
            final canFinish = isWriting
                ? _writing.hasInk
                : _itemTask?.isFinished ?? _reading!.hasUsableRecording;
            return Row(
              children: [
                Expanded(
                  child: IlmButton(
                    key: const Key('again'),
                    label: s.again,
                    variant: IlmButtonVariant.secondary,
                    onPressed: isWriting ? _writing.clear : _again,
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

enum _ExitChoice { pause, discard }

class _TeacherExitDialog extends StatefulWidget {
  const _TeacherExitDialog({required this.canPause});

  /// Pausing makes sense once the child has started.
  final bool canPause;

  @override
  State<_TeacherExitDialog> createState() => _TeacherExitDialogState();
}

class _TeacherExitDialogState extends State<_TeacherExitDialog> {
  final _pad = GlobalKey<PinPadState>();
  String? _message;
  bool _verified = false;

  Future<void> _check(String pin) async {
    final ok = await verifyPinWithFeedback(
      context: context,
      pins: SessionScope.read(context).pins,
      pin: pin,
      onMessage: (m) => setState(() => _message = m),
    );
    if (!mounted) return;
    if (ok) {
      if (widget.canPause) {
        setState(() => _verified = true);
      } else {
        Navigator.of(context).pop(_ExitChoice.discard);
      }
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
            if (_verified) ...[
              Text(
                s.pauseOrStop,
                key: const Key('exit-choice'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: IlmSpace.md),
              IlmButton(
                key: const Key('exit-pause'),
                label: s.pauseLater,
                icon: Icons.pause_rounded,
                onPressed: () => Navigator.of(context).pop(_ExitChoice.pause),
              ),
              const SizedBox(height: IlmSpace.sm),
              IlmButton(
                key: const Key('exit-discard'),
                label: s.stopNoSave,
                variant: IlmButtonVariant.secondary,
                onPressed: () =>
                    Navigator.of(context).pop(_ExitChoice.discard),
              ),
            ] else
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
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Jugnu slides in from the edge with a thumbs-up, holds, and slides away.
/// Never blocks taps and never covers the canvas for long.
class _HalfwayCheer extends StatelessWidget {
  const _HalfwayCheer({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        if (t == 0 || t == 1) return const SizedBox.shrink();
        // In for the first 20 %, hold, out for the last 20 %.
        final shown = t < 0.2 ? t / 0.2 : (t > 0.8 ? (1 - t) / 0.2 : 1.0);
        final slide = Curves.easeOutBack.transform(shown.clamp(0.0, 1.0));
        return PositionedDirectional(
          end: -20 + (1 - slide) * -180,
          top: 120,
          child: IgnorePointer(
            child: Semantics(
              liveRegion: true,
              label: s.halfwayCheer,
              child: Row(
                key: const Key('halfway-cheer'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IlmSpace.md,
                      vertical: IlmSpace.sm,
                    ),
                    decoration: BoxDecoration(
                      color: IlmColors.white,
                      borderRadius: BorderRadius.circular(IlmRadius.lg),
                      boxShadow: const [
                        BoxShadow(color: Color(0x22000000), blurRadius: 12),
                      ],
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        s.halfwayCheer,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  const Jugnu(pose: JugnuPose.thumbs, size: 110, glow: 1),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Faint dotted circle to trace on the practice canvas.
class _DottedCirclePainter extends CustomPainter {
  const _DottedCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide * 0.32;
    final dot = Paint()..color = IlmColors.lavenderDeep.withValues(alpha: 0.5);
    for (var i = 0; i < 28; i++) {
      final a = i * 2 * math.pi / 28;
      canvas.drawCircle(
        centre + Offset(math.cos(a), math.sin(a)) * radius,
        5,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_DottedCirclePainter oldDelegate) => false;
}
