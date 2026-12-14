import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../register/register_controller.dart';
import 'class_overview_screen.dart';
import 'phone_check_screen.dart';
import 'sync_status_screen.dart';
import 'tour_screen.dart';
import '../help/help_chat_screen.dart';
import 'voice_recording_screen.dart';

/// Teacher tools from the register: phone check, recorded voices, class
/// overview, uploads and the tour.
Future<void> showToolsSheet(
  BuildContext context,
  RegisterController controller, {
  VoidCallback? onTour,
}) {
  final s = AppStrings.of(context);
  void open(Widget screen) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: IlmColors.cream,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          key: const Key('tools-sheet'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (key, icon, title, subtitle, screen) in [
              (
                'tool-phone-check',
                Icons.phonelink_setup_rounded,
                s.toolPhoneCheck,
                s.toolPhoneCheckSub,
                const PhoneCheckScreen() as Widget,
              ),
              (
                'tool-overview',
                Icons.groups_rounded,
                s.toolOverview,
                s.toolOverviewSub,
                ClassOverviewScreen(controller: controller),
              ),
              (
                'tool-sync',
                Icons.cloud_queue_rounded,
                s.toolSync,
                s.toolSyncSub,
                SyncStatusScreen(controller: controller),
              ),
              (
                'tool-tour',
                Icons.school_rounded,
                s.toolTour,
                s.toolTourSub,
                const TourScreen(),
              ),
              (
                'tool-voices',
                Icons.record_voice_over_rounded,
                s.toolVoices,
                s.toolVoicesSub,
                const VoiceRecordingScreen(),
              ),
              (
                'tool-help',
                Icons.help_outline_rounded,
                s.askJugnu,
                s.toolHelpSub,
                const HelpChatScreen(),
              ),
            ])
              ListTile(
                key: Key(key),
                minTileHeight: 56,
                leading: Icon(icon, color: IlmColors.aubergine),
                title: Text(title),
                subtitle: Text(subtitle),
                onTap: key == 'tool-tour' && onTour != null
                    ? () {
                        Navigator.of(context).pop();
                        onTour();
                      }
                    : () => open(screen),
              ),
            const SizedBox(height: IlmSpace.md),
          ],
        ),
      ),
    ),
  );
}
