import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.g.dart';
import '../../../shared/widgets/ilm_button.dart';
import '../../../shared/widgets/jugnu.dart';
import '../item_task_controller.dart';
import '../prompts.dart';
import '../reading_controller.dart';

/// White card with the instruction and the task content in the right
/// script: Gulzar for Urdu, Baloo 2 / Atkinson Hyperlegible for English.
///
/// * Dictation: the phone says the word (Hear the word); it is never shown
///   to the child. If the phone has no voice, the teacher holds a button to
///   see it and says it.
/// * Sound games and repeat after me: the phone asks one item at a time
///   ([ItemTaskPanel]); the card only explains what to do.
/// * Letter sounds and word lists: the items in large type, made-up words
///   under their own label.
/// * Rapid naming: a 5 x 4 grid of coloured circles.
/// * Passage: the paragraph.
class PromptCard extends StatelessWidget {
  const PromptCard({super.key, required this.prompt, this.onHear});

  final ScreeningPrompt prompt;

  /// Dictation: say the word again (the phone's voice).
  final VoidCallback? onHear;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final heading = switch (prompt.task) {
      PromptTask.dictation => s.listenAndWrite,
      PromptTask.phonological => s.soundGames,
      PromptTask.nonWordRepetition => s.repeatAfterMe,
      PromptTask.letterSounds => s.sayLetterSounds,
      PromptTask.rapidNaming => s.nameColours,
      PromptTask.wordList => s.readTheseWords,
      PromptTask.passage => s.readThisAloud,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(IlmSpace.lg),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.sand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(color: IlmColors.inkMuted),
          ),
          const SizedBox(height: IlmSpace.sm),
          KeyedSubtree(
            key: Key('prompt-${prompt.id}'),
            child: switch (prompt.task) {
              PromptTask.dictation => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onHear != null) ...[
                    Center(child: _HearButton(onPressed: onHear!)),
                    const SizedBox(height: IlmSpace.sm),
                  ],
                  _HiddenWords(
                    prompt: prompt,
                    words: [prompt.text],
                    hint: s.teacherSayWord,
                    buttonLabel: s.holdToSeeWord,
                  ),
                ],
              ),
              PromptTask.phonological => _ListenNote(text: s.listenAndAnswer),
              PromptTask.nonWordRepetition => _ListenNote(
                text: s.listenAndRepeat,
              ),
              PromptTask.letterSounds => _ItemWrap(
                prompt: prompt,
                items: prompt.items,
                fontSize: 48,
              ),
              PromptTask.rapidNaming => _RanGrid(prompt: prompt),
              PromptTask.wordList => _WordList(prompt: prompt),
              PromptTask.passage => Center(
                child: Text(
                  prompt.text,
                  textAlign: TextAlign.center,
                  textDirection: _direction(prompt),
                  style: _scriptStyle(prompt, 24, bold: false),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

TextDirection _direction(ScreeningPrompt p) =>
    p.isUrdu ? TextDirection.rtl : TextDirection.ltr;

/// Urdu in Gulzar; English single items in bold Baloo 2, passages in
/// Atkinson Hyperlegible (designed for readers who find text hard).
TextStyle _scriptStyle(ScreeningPrompt p, double size, {required bool bold}) =>
    TextStyle(
      fontFamily: p.isUrdu
          ? IlmFonts.urdu
          : bold
          ? IlmFonts.heading
          : IlmFonts.body,
      fontVariations: p.isUrdu || !bold ? null : AppTheme.headingBold,
      fontSize: size,
      height: p.isUrdu ? 2.0 : 1.3,
      color: IlmColors.aubergine,
    );

/// Words the teacher says, visible only while the teacher holds the button.
class _HiddenWords extends StatefulWidget {
  const _HiddenWords({
    required this.prompt,
    required this.words,
    required this.hint,
    required this.buttonLabel,
  });

  final ScreeningPrompt prompt;
  final List<String> words;
  final String hint;
  final String buttonLabel;

  @override
  State<_HiddenWords> createState() => _HiddenWordsState();
}

class _HiddenWordsState extends State<_HiddenWords> {
  bool _showing = false;

  void _set(bool value) {
    if (_showing != value) setState(() => _showing = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final prompt = widget.prompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.record_voice_over_rounded,
              color: IlmColors.peacock,
            ),
            const SizedBox(width: IlmSpace.sm),
            Expanded(
              child: Text(widget.hint, style: theme.textTheme.bodyMedium),
            ),
          ],
        ),
        const SizedBox(height: IlmSpace.sm),
        Wrap(
          spacing: IlmSpace.sm,
          runSpacing: IlmSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              button: true,
              toggled: _showing,
              label: widget.buttonLabel,
              onTap: () => _set(!_showing),
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('teacher-word'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _set(true),
                onTapUp: (_) => _set(false),
                onTapCancel: () => _set(false),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: IlmSpace.md,
                    vertical: IlmSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    color: _showing
                        ? IlmColors.lavenderDeep
                        : IlmColors.lavender,
                    borderRadius: BorderRadius.circular(IlmRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _showing
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        size: 20,
                        color: IlmColors.aubergine,
                      ),
                      const SizedBox(width: IlmSpace.xs),
                      Flexible(
                        child: Text(
                          widget.buttonLabel,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (prompt.isMadeUp)
              Container(
                key: const Key('made-up-badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: IlmSpace.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: IlmColors.cream,
                  borderRadius: BorderRadius.circular(IlmRadius.pill),
                  border: Border.all(color: IlmColors.sand),
                ),
                child: Text(s.madeUpWord, style: theme.textTheme.labelMedium),
              ),
          ],
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Center(
            child: _showing
                ? widget.words.length == 1
                      ? Text(
                          widget.words.single,
                          key: const Key('dictation-word'),
                          textDirection: _direction(prompt),
                          style: _scriptStyle(prompt, 40, bold: true),
                        )
                      : Directionality(
                          key: const Key('repeat-words'),
                          textDirection: _direction(prompt),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: IlmSpace.md,
                            children: [
                              for (final w in widget.words)
                                Text(
                                  w,
                                  style: _scriptStyle(prompt, 26, bold: true),
                                ),
                            ],
                          ),
                        )
                : const ExcludeSemantics(
                    child: Icon(
                      Icons.hearing_rounded,
                      size: 44,
                      color: IlmColors.lavenderDeep,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// "Hear the word" for dictation.
class _HearButton extends StatelessWidget {
  const _HearButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Semantics(
      button: true,
      label: s.hearWord,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: IlmColors.marigold,
        borderRadius: BorderRadius.circular(IlmRadius.pill),
        child: InkWell(
          key: const Key('hear-word'),
          borderRadius: BorderRadius.circular(IlmRadius.pill),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: IlmSpace.lg,
              vertical: IlmSpace.md,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.volume_up_rounded,
                  size: 32,
                  color: IlmColors.aubergine,
                ),
                const SizedBox(width: IlmSpace.sm),
                Flexible(
                  child: Text(
                    s.hearWord,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListenNote extends StatelessWidget {
  const _ListenNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(
        Icons.hearing_rounded,
        size: 40,
        color: IlmColors.lavenderDeep,
      ),
      const SizedBox(width: IlmSpace.sm),
      Expanded(
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      ),
    ],
  );
}

class _ItemWrap extends StatelessWidget {
  const _ItemWrap({
    required this.prompt,
    required this.items,
    required this.fontSize,
  });

  final ScreeningPrompt prompt;
  final List<String> items;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _direction(prompt),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: IlmSpace.lg,
      runSpacing: IlmSpace.xs,
      children: [
        for (final item in items)
          Text(item, style: _scriptStyle(prompt, fontSize, bold: true)),
      ],
    ),
  );
}

class _WordList extends StatelessWidget {
  const _WordList({required this.prompt});

  final ScreeningPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      children: [
        _ItemWrap(prompt: prompt, items: prompt.realItems, fontSize: 30),
        const SizedBox(height: IlmSpace.sm),
        Row(
          children: [
            const Expanded(child: Divider(color: IlmColors.sand)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: IlmSpace.sm),
              child: Text(
                s.madeUpWords,
                key: const Key('made-up-words'),
                style: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(color: IlmColors.inkMuted),
              ),
            ),
            const Expanded(child: Divider(color: IlmColors.sand)),
          ],
        ),
        _ItemWrap(prompt: prompt, items: prompt.madeUpItems, fontSize: 30),
      ],
    );
  }
}

/// Fill colours for the rapid-naming circles. Yellow gets a dark ring so it
/// stands out on white.
const Map<String, Color> ranColours = {
  'red': Color(0xFFD7263D),
  'blue': Color(0xFF1E6FD9),
  'green': Color(0xFF2E9E4F),
  'yellow': Color(0xFFF2C12E),
  'black': Color(0xFF222222),
};

class _RanGrid extends StatelessWidget {
  const _RanGrid({required this.prompt});

  final ScreeningPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    String name(String c) => switch (c) {
      'red' => s.colourRed,
      'blue' => s.colourBlue,
      'green' => s.colourGreen,
      'yellow' => s.colourYellow,
      _ => s.colourBlack,
    };
    const perRow = 5;
    final rows = [
      for (var i = 0; i < prompt.items.length; i += perRow)
        prompt.items.sublist(i, i + perRow),
    ];
    return Semantics(
      label: prompt.items.map(name).join(', '),
      excludeSemantics: true,
      // Always read left to right, like a standard RAN card.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          key: const Key('ran-grid'),
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: IlmSpace.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final c in row)
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ranColours[c],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: IlmColors.aubergine.withValues(alpha: 0.4),
                            width: 2,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Recorder controls and level meter for the reading step.
class ReadingPanel extends StatelessWidget {
  const ReadingPanel({
    super.key,
    required this.controller,
    required this.onRecord,
    required this.onStop,
  });

  final ReadingController controller;
  final VoidCallback onRecord;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final recording = state == ReadingState.recording;
        final (String message, Color colour) = switch (state) {
          ReadingState.idle => (s.tapToRecord, IlmColors.inkMuted),
          ReadingState.recording => (s.listening, IlmColors.peacock),
          ReadingState.recorded => (s.recorded, IlmColors.peacock),
          ReadingState.tooQuiet => (s.tooQuiet, IlmColors.rose),
          ReadingState.permissionDenied => (s.micDenied, IlmColors.rose),
        };
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(IlmSpace.md),
          decoration: BoxDecoration(
            color: IlmColors.white,
            borderRadius: BorderRadius.circular(IlmRadius.md),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state == ReadingState.permissionDenied) ...[
                Jugnu(
                  key: const Key('mic-off-jugnu'),
                  pose: JugnuPose.ear,
                  size: 88,
                  glow: 0.3,
                  semanticLabel: s.mascotEar,
                ),
                const SizedBox(height: IlmSpace.sm),
              ],
              Semantics(
                button: true,
                label: recording ? s.stop : s.record,
                onTap: recording ? onStop : onRecord,
                excludeSemantics: true,
                child: Material(
                  color: recording ? IlmColors.rose : IlmColors.marigold,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: Key(recording ? 'stop-recording' : 'start-recording'),
                    customBorder: const CircleBorder(),
                    onTap: recording ? onStop : onRecord,
                    child: SizedBox.square(
                      dimension: 88,
                      child: Icon(
                        recording ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 44,
                        color: recording
                            ? IlmColors.white
                            : IlmColors.aubergine,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: IlmSpace.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const Key('reading-status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium!.copyWith(color: colour),
                ),
              ),
              const SizedBox(height: IlmSpace.sm),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(IlmRadius.pill),
                  child: LinearProgressIndicator(
                    key: const Key('level-meter'),
                    value: recording ? controller.meter : 0,
                    minHeight: 10,
                    backgroundColor: IlmColors.sand,
                    color: IlmColors.peacock,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One-at-a-time "listen and answer": Start, then for each item the phone
/// speaks (microphone off) and the child answers (microphone on), with
/// Hear again and Next.
class ItemTaskPanel extends StatelessWidget {
  const ItemTaskPanel({super.key, required this.controller});

  final ItemTaskController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final asking =
            state == ItemTaskState.speaking || state == ItemTaskState.listening;
        final (IconData icon, Color colour, String message) = switch (state) {
          ItemTaskState.ready => (
            Icons.play_arrow_rounded,
            IlmColors.marigold,
            s.itemsStart,
          ),
          ItemTaskState.speaking => (
            Icons.volume_up_rounded,
            IlmColors.peacock,
            s.itemsListen,
          ),
          ItemTaskState.listening => (
            Icons.mic_rounded,
            IlmColors.rose,
            s.itemsYourTurn,
          ),
          ItemTaskState.finished => (
            Icons.check_rounded,
            IlmColors.peacock,
            s.itemsDone,
          ),
          ItemTaskState.permissionDenied => (
            Icons.mic_off_rounded,
            IlmColors.rose,
            s.micDenied,
          ),
        };
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(IlmSpace.md),
          decoration: BoxDecoration(
            color: IlmColors.white,
            borderRadius: BorderRadius.circular(IlmRadius.md),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state == ItemTaskState.permissionDenied)
                Jugnu(
                  key: const Key('mic-off-jugnu'),
                  pose: JugnuPose.ear,
                  size: 88,
                  glow: 0.3,
                  semanticLabel: s.mascotEar,
                )
              else if (state == ItemTaskState.ready)
                Semantics(
                  button: true,
                  label: s.begin,
                  onTap: controller.start,
                  excludeSemantics: true,
                  child: Material(
                    color: colour,
                    shape: const CircleBorder(),
                    child: InkWell(
                      key: const Key('items-start'),
                      customBorder: const CircleBorder(),
                      onTap: controller.start,
                      child: SizedBox.square(
                        dimension: 80,
                        child: Icon(icon, size: 44, color: IlmColors.aubergine),
                      ),
                    ),
                  ),
                )
              else
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: colour,
                    child: Icon(icon, size: 40, color: IlmColors.white),
                  ),
                ),
              const SizedBox(height: IlmSpace.sm),
              if (asking)
                Text(
                  s.itemOf(controller.index + 1, controller.count),
                  key: const Key('items-progress'),
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const Key('items-status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium!.copyWith(color: colour),
                ),
              ),
              if (state == ItemTaskState.listening) ...[
                const SizedBox(height: IlmSpace.sm),
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(IlmRadius.pill),
                    child: LinearProgressIndicator(
                      value: controller.meter,
                      minHeight: 8,
                      backgroundColor: IlmColors.sand,
                      color: IlmColors.peacock,
                    ),
                  ),
                ),
                const SizedBox(height: IlmSpace.sm),
                Row(
                  children: [
                    Expanded(
                      child: IlmButton(
                        key: const Key('items-again'),
                        label: s.hearAgain,
                        icon: Icons.replay_rounded,
                        variant: IlmButtonVariant.secondary,
                        onPressed: controller.hearAgain,
                      ),
                    ),
                    const SizedBox(width: IlmSpace.sm),
                    Expanded(
                      child: IlmButton(
                        key: const Key('items-next'),
                        label: s.next,
                        icon: Icons.arrow_forward_rounded,
                        onPressed: controller.next,
                      ),
                    ),
                  ],
                ),
              ],
              if (asking)
                _TeacherPeek(
                  prompt: controller.prompt,
                  index: controller.index,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Fallback when the phone cannot speak: the teacher holds to see the
/// current item and says it.
class _TeacherPeek extends StatefulWidget {
  const _TeacherPeek({required this.prompt, required this.index});

  final ScreeningPrompt prompt;
  final int index;

  @override
  State<_TeacherPeek> createState() => _TeacherPeekState();
}

class _TeacherPeekState extends State<_TeacherPeek> {
  bool _showing = false;

  void _set(bool v) {
    if (_showing != v) setState(() => _showing = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final item = widget.prompt.items[widget.index];
    return Padding(
      padding: const EdgeInsets.only(top: IlmSpace.sm),
      child: Semantics(
        button: true,
        toggled: _showing,
        label: s.teacherSeeItem,
        onTap: () => _set(!_showing),
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('teacher-item'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: _showing
                  ? Text(
                      item,
                      key: const Key('teacher-item-text'),
                      textAlign: TextAlign.center,
                      textDirection: _direction(widget.prompt),
                      style: _scriptStyle(widget.prompt, 20, bold: true),
                    )
                  : Text(
                      s.teacherSeeItem,
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: IlmColors.inkMuted,
                        decoration: TextDecoration.underline,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
