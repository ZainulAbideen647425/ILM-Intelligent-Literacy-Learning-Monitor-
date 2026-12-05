import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.g.dart';
import '../../../shared/widgets/jugnu.dart';
import '../prompts.dart';
import '../reading_controller.dart';

/// White card with the instruction ("Write this" / "Read this aloud") and the
/// prompt text in the right script: Gulzar for Urdu, Baloo 2 for English.
class PromptCard extends StatelessWidget {
  const PromptCard({super.key, required this.prompt});

  final ScreeningPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isWriting = prompt.kind == PromptKind.writing;
    final style = TextStyle(
      // English passages use Atkinson Hyperlegible (designed for readers who
      // find text hard); single letters use the bold Baloo 2 headings.
      fontFamily: prompt.isUrdu
          ? IlmFonts.urdu
          : isWriting
          ? IlmFonts.heading
          : IlmFonts.body,
      fontVariations: prompt.isUrdu || !isWriting ? null : AppTheme.headingBold,
      fontSize: isWriting ? 64 : 24,
      height: prompt.isUrdu ? 2.0 : 1.3,
      color: IlmColors.aubergine,
    );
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
            isWriting ? s.writeThis : s.readThisAloud,
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(color: IlmColors.inkMuted),
          ),
          const SizedBox(height: IlmSpace.sm),
          Center(
            child: Text(
              prompt.text,
              key: Key('prompt-${prompt.id}'),
              textAlign: TextAlign.center,
              textDirection: prompt.isUrdu
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: style,
            ),
          ),
        ],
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
          padding: const EdgeInsets.all(IlmSpace.lg),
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
