import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_capture.dart';
import '../../core/audio/voice_library.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';

/// A teacher who speaks clearly records every word the phone says to
/// children (dictation words, sound-game questions, repeat-after-me words).
/// Sessions then play these recordings instead of text-to-speech, which
/// young children find hard to follow in Urdu.
class VoiceRecordingScreen extends StatefulWidget {
  const VoiceRecordingScreen({super.key});

  @override
  State<VoiceRecordingScreen> createState() => _VoiceRecordingScreenState();
}

class _VoiceRecordingScreenState extends State<VoiceRecordingScreen> {
  final _clips = allVoiceClips();
  Set<String> _recorded = {};
  bool _urdu = true;
  String? _recordingId;
  AudioCapture? _capture;

  late final AppSession _session = SessionScope.read(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _capture?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final recorded = await _session.voices.recorded();
    if (mounted) setState(() => _recorded = recorded);
  }

  Future<void> _toggle(VoiceClip clip) async {
    if (_recordingId != null) {
      final wasThis = _recordingId == clip.id;
      await _stop();
      if (wasThis) return;
    }
    await _session.speaker.stop();
    final capture = _session.audioCaptureFactory();
    if (!await capture.hasPermission()) {
      await capture.dispose();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).voicesNoMic)),
      );
      return;
    }
    await capture.start('ilm_voice_${clip.id}.wav');
    if (!mounted) {
      await capture.stop();
      await capture.dispose();
      return;
    }
    setState(() {
      _capture = capture;
      _recordingId = clip.id;
    });
  }

  Future<void> _stop() async {
    final capture = _capture;
    final id = _recordingId;
    if (capture == null || id == null) return;
    setState(() {
      _capture = null;
      _recordingId = null;
    });
    final path = await capture.stop();
    await capture.dispose();
    if (path != null) await _session.voices.save(id, path);
    await _refresh();
  }

  Future<void> _delete(VoiceClip clip) async {
    await _session.voices.remove(clip.id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final shown = _clips.where((c) => c.urdu == _urdu).toList();
    final done = shown.where((c) => _recorded.contains(c.id)).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.voicesTitle),
        leading: const BackButton(
          key: Key('voices-back'),
          color: IlmColors.white,
        ),
      ),
      body: ListView(
        key: const Key('voices-list'),
        padding: const EdgeInsets.all(IlmSpace.lg),
        children: [
          Text(s.voicesIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: IlmSpace.md),
          SegmentedButton<bool>(
            key: const Key('voices-language'),
            segments: [
              ButtonSegment(value: true, label: Text(s.voicesUrdu)),
              ButtonSegment(value: false, label: Text(s.voicesEnglish)),
            ],
            selected: {_urdu},
            onSelectionChanged: (v) async {
              await _stop();
              setState(() => _urdu = v.first);
            },
          ),
          const SizedBox(height: IlmSpace.md),
          Text(
            s.voicesProgress(done, shown.length),
            key: const Key('voices-progress'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: IlmSpace.sm),
          for (final clip in shown)
            _ClipRow(
              clip: clip,
              recorded: _recorded.contains(clip.id),
              recording: _recordingId == clip.id,
              onRecord: () => _toggle(clip),
              onPlay: () => _session.speaker.speak(
                clip.text,
                urdu: clip.urdu,
                clip: clip.id,
              ),
              onDelete: () => _delete(clip),
            ),
        ],
      ),
    );
  }
}

class _ClipRow extends StatelessWidget {
  const _ClipRow({
    required this.clip,
    required this.recorded,
    required this.recording,
    required this.onRecord,
    required this.onPlay,
    required this.onDelete,
  });

  final VoiceClip clip;
  final bool recorded;
  final bool recording;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      key: Key('voice-${clip.id}'),
      color: recording ? IlmColors.lavender : IlmColors.white,
      margin: const EdgeInsets.only(bottom: IlmSpace.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: IlmSpace.md,
          vertical: IlmSpace.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    clip.text,
                    textDirection: clip.urdu
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: theme.textTheme.titleLarge,
                  ),
                  if (recorded)
                    Text(
                      s.voicesRecorded,
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: IlmColors.peacock,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              key: Key('voice-record-${clip.id}'),
              tooltip: recording ? s.voicesStop : s.voicesRecord,
              iconSize: 32,
              color: recording ? IlmColors.rose : IlmColors.aubergine,
              icon: Icon(
                recording ? Icons.stop_circle_rounded : Icons.mic_rounded,
              ),
              onPressed: onRecord,
            ),
            IconButton(
              key: Key('voice-play-${clip.id}'),
              tooltip: s.voicesPlay,
              color: IlmColors.aubergine,
              icon: const Icon(Icons.volume_up_rounded),
              onPressed: recording ? null : onPlay,
            ),
            if (recorded && !recording)
              IconButton(
                key: Key('voice-delete-${clip.id}'),
                tooltip: s.voicesDelete,
                color: IlmColors.inkMuted,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
