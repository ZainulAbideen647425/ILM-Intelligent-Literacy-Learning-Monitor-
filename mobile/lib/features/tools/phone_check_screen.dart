import 'package:material_ui/material_ui.dart';

import '../../core/audio/noise_meter.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/ilm_button.dart';

enum _Result { untested, works, fails }

/// Once per phone before screening: does it speak English, does it speak
/// Urdu, and does the microphone (or the plugged-in headset) hear a voice?
/// Catches a missing Urdu voice, a muted phone or a broken headset before
/// a child is waiting.
class PhoneCheckScreen extends StatefulWidget {
  const PhoneCheckScreen({super.key});

  @override
  State<PhoneCheckScreen> createState() => _PhoneCheckScreenState();
}

class _PhoneCheckScreenState extends State<PhoneCheckScreen> {
  static const _sampleEn = 'Hello! This is ILM.';
  static const _sampleUr = 'السلام علیکم! یہ علم ہے۔';

  final _voice = <bool, _Result>{
    true: _Result.untested,
    false: _Result.untested,
  };
  final _voiceMissing = <bool, bool>{true: false, false: false};
  final _asking = <bool>{};
  late final NoiseMeter _mic = NoiseMeter(
    SessionScope.read(context).audioCaptureFactory(),
  );
  _Result _micResult = _Result.untested;

  @override
  void dispose() {
    _mic.dispose();
    super.dispose();
  }

  Future<void> _testVoice(bool urdu) async {
    final speaker = SessionScope.read(context).speaker;
    final has = await speaker.hasVoice(urdu: urdu);
    if (!mounted) return;
    setState(() {
      _voiceMissing[urdu] = !has;
      _asking.add(urdu);
    });
    await speaker.speak(urdu ? _sampleUr : _sampleEn, urdu: urdu);
  }

  void _answer(bool urdu, bool heard) => setState(() {
    _asking.remove(urdu);
    _voice[urdu] = heard ? _Result.works : _Result.fails;
  });

  Future<void> _testMic() async {
    await _mic.measure();
    if (!mounted) return;
    setState(() {
      _micResult = (_mic.peakDb ?? -60) >= -35 ? _Result.works : _Result.fails;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.phoneCheckTitle),
        leading: const BackButton(
          key: Key('phone-check-back'),
          color: IlmColors.white,
        ),
      ),
      body: ListView(
        key: const Key('phone-check'),
        padding: const EdgeInsets.all(IlmSpace.lg),
        children: [
          Text(s.phoneCheckIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: IlmSpace.md),
          for (final urdu in [false, true])
            _CheckCard(
              key: Key('voice-${urdu ? 'ur' : 'en'}'),
              title: urdu ? s.voiceUrdu : s.voiceEnglish,
              result: _voice[urdu]!,
              help: _voiceMissing[urdu]! ? s.noVoiceHelp : null,
              children: [
                if (_asking.contains(urdu))
                  Row(
                    children: [
                      Expanded(
                        child: IlmButton(
                          key: Key('heard-${urdu ? 'ur' : 'en'}'),
                          label: s.heardIt,
                          onPressed: () => _answer(urdu, true),
                        ),
                      ),
                      const SizedBox(width: IlmSpace.sm),
                      Expanded(
                        child: IlmButton(
                          key: Key('not-heard-${urdu ? 'ur' : 'en'}'),
                          label: s.notHeard,
                          variant: IlmButtonVariant.secondary,
                          onPressed: () => _answer(urdu, false),
                        ),
                      ),
                    ],
                  )
                else
                  IlmButton(
                    key: Key('test-voice-${urdu ? 'ur' : 'en'}'),
                    label: s.testButton,
                    icon: Icons.volume_up_rounded,
                    variant: IlmButtonVariant.secondary,
                    onPressed: () => _testVoice(urdu),
                  ),
              ],
            ),
          ListenableBuilder(
            listenable: _mic,
            builder: (context, _) => _CheckCard(
              key: const Key('mic-check'),
              title: s.microphone,
              result: _micResult,
              help: switch (_micResult) {
                _Result.untested => s.micSay,
                _Result.works => s.micOk,
                _Result.fails =>
                  _mic.state == NoiseState.permissionDenied
                      ? s.micDenied
                      : s.micQuiet,
              },
              children: [
                if (_mic.state == NoiseState.measuring)
                  const LinearProgressIndicator(
                    minHeight: 8,
                    backgroundColor: IlmColors.sand,
                    color: IlmColors.peacock,
                  )
                else
                  IlmButton(
                    key: const Key('test-mic'),
                    label: s.testButton,
                    icon: Icons.mic_rounded,
                    variant: IlmButtonVariant.secondary,
                    onPressed: _testMic,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({
    super.key,
    required this.title,
    required this.result,
    required this.children,
    this.help,
  });

  final String title;
  final _Result result;
  final String? help;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final (IconData icon, Color colour, String label) = switch (result) {
      _Result.untested => (
        Icons.radio_button_unchecked,
        IlmColors.inkMuted,
        '',
      ),
      _Result.works => (Icons.check_circle, IlmColors.peacock, s.checkPassed),
      _Result.fails => (Icons.error, IlmColors.rose, s.checkFailed),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: IlmSpace.md),
      padding: const EdgeInsets.all(IlmSpace.md),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.sand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: colour),
              const SizedBox(width: IlmSpace.sm),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              if (label.isNotEmpty)
                Text(
                  label,
                  style: theme.textTheme.labelLarge!.copyWith(color: colour),
                ),
            ],
          ),
          if (help != null) ...[
            const SizedBox(height: IlmSpace.xs),
            Text(help!, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: IlmSpace.sm),
          ...children,
        ],
      ),
    );
  }
}
