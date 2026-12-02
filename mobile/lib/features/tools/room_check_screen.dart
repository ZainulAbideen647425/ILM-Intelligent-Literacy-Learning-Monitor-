import 'package:material_ui/material_ui.dart';

import '../../core/audio/noise_meter.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/jugnu.dart';

/// What the room check found (null level: the microphone was not
/// available).
class RoomCheck {
  const RoomCheck(this.averageDb);

  final double? averageDb;
}

/// Teacher-only: the phone listens to the room for 3 seconds before each
/// child. Quiet enough, or too noisy (move, or use a headset). The level is
/// saved with the session so noisy recordings can be found later.
class RoomCheckScreen extends StatefulWidget {
  const RoomCheckScreen({super.key, required this.student});

  final Child student;

  @override
  State<RoomCheckScreen> createState() => _RoomCheckScreenState();
}

class _RoomCheckScreenState extends State<RoomCheckScreen> {
  late final NoiseMeter _meter = NoiseMeter(
    SessionScope.read(context).audioCaptureFactory(),
  );

  @override
  void dispose() {
    _meter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.roomCheckTitle),
        leading: const BackButton(
          key: Key('room-back'),
          color: IlmColors.white,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(IlmSpace.lg),
          child: ListenableBuilder(
            listenable: _meter,
            builder: (context, _) {
              final state = _meter.state;
              final checked =
                  state == NoiseState.quiet ||
                  state == NoiseState.noisy ||
                  state == NoiseState.permissionDenied;
              final (String message, Color colour, JugnuPose pose) =
                  switch (state) {
                    NoiseState.idle => (
                      s.roomCheckBody(widget.student.firstName),
                      IlmColors.aubergine,
                      JugnuPose.quiet,
                    ),
                    NoiseState.measuring => (
                      s.roomChecking,
                      IlmColors.peacock,
                      JugnuPose.ear,
                    ),
                    NoiseState.quiet => (
                      s.roomQuiet,
                      IlmColors.peacock,
                      JugnuPose.thumbs,
                    ),
                    NoiseState.noisy => (
                      s.roomNoisy,
                      IlmColors.rose,
                      JugnuPose.ear,
                    ),
                    NoiseState.permissionDenied => (
                      s.micDenied,
                      IlmColors.rose,
                      JugnuPose.ear,
                    ),
                  };
              return Column(
                key: const Key('room-check'),
                children: [
                  const Spacer(),
                  Jugnu(pose: pose, size: 150, glow: 0.5),
                  const SizedBox(height: IlmSpace.lg),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      key: const Key('room-status'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge!.copyWith(
                        color: colour,
                      ),
                    ),
                  ),
                  const SizedBox(height: IlmSpace.md),
                  if (state == NoiseState.measuring)
                    const ExcludeSemantics(
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        backgroundColor: IlmColors.sand,
                        color: IlmColors.peacock,
                      ),
                    ),
                  const Spacer(),
                  IlmButton(
                    key: const Key('room-check-button'),
                    label: checked ? s.roomCheckAgain : s.roomCheckButton,
                    icon: Icons.hearing_rounded,
                    variant: checked
                        ? IlmButtonVariant.secondary
                        : IlmButtonVariant.primary,
                    onPressed: state == NoiseState.measuring
                        ? null
                        : _meter.measure,
                  ),
                  const SizedBox(height: IlmSpace.md),
                  IlmButton(
                    key: const Key('room-continue'),
                    label: state == NoiseState.quiet
                        ? s.roomContinue
                        : s.roomContinueAnyway,
                    icon: Icons.arrow_forward,
                    variant: state == NoiseState.quiet
                        ? IlmButtonVariant.primary
                        : IlmButtonVariant.secondary,
                    onPressed: checked
                        ? () => Navigator.of(
                            context,
                          ).pop(RoomCheck(_meter.averageDb))
                        : null,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
