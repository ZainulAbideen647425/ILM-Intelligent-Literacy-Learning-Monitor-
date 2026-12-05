import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.g.dart';
import '../../../shared/widgets/jugnu.dart';
import '../prompts.dart';
import '../reading_controller.dart';

/// White card with the instruction and the task content in the right
/// script: Gulzar for Urdu, Baloo 2 / Atkinson Hyperlegible for English.
///
/// * Dictation and "repeat after me": the words are hidden from the child;
///   the teacher holds a button to see them, then says them aloud.
/// * Sound games: the teacher's spoken questions, numbered.
/// * Letter sounds and word lists: the items in large type, made-up words
///   under their own label.
/// * Rapid naming: a 5 x 4 grid of coloured circles.
/// * Passage: the paragraph.
class PromptCard extends StatelessWidget {
  const PromptCard({super.key, required this.prompt});

  final ScreeningPrompt prompt;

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
              PromptTask.dictation => _HiddenWords(
                prompt: prompt,
                words: [prompt.text],
                hint: s.teacherSayWord,
                buttonLabel: s.holdToSeeWord,
              ),
              PromptTask.nonWordRepetition => _HiddenWords(
                prompt: prompt,
                words: prompt.items,
                hint: s.teacherSayWords,
                buttonLabel: s.holdToSeeWords,
              ),
              PromptTask.phonological => _Questions(prompt: prompt),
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

/// The teacher's spoken questions, numbered. Answers are never shown.
class _Questions extends StatelessWidget {
  const _Questions({required this.prompt});

  final ScreeningPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final style = _scriptStyle(prompt, 18, bold: false);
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
              child: Text(
                s.teacherAskQuestions,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: IlmSpace.sm),
        Directionality(
          textDirection: _direction(prompt),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, q) in prompt.items.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}.  ', style: style),
                      Expanded(child: Text(q, style: style)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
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
