import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../help/help_chat_screen.dart';
import '../register/register_controller.dart';
import 'class_overview_screen.dart';
import 'phone_check_screen.dart';
import 'sync_status_screen.dart';
import 'tour_screen.dart';
import 'voice_recording_screen.dart';

/// One teacher tool: shown in the phone's side drawer and the tablet's
/// Tools sheet.
class ToolEntry {
  const ToolEntry({
    required this.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.open,
  });

  final String key;
  final IconData icon;
  final String title;
  final String subtitle;

  /// Opens the tool from [context] (a screen that stays on, not the
  /// drawer or sheet, which closes first).
  final void Function(BuildContext context) open;
}

/// Phone check, class overview, uploads, the tour, recorded voices and
/// Ask Jugnu, in that order.
List<ToolEntry> toolEntries(
  AppStrings s,
  RegisterController controller, {
  VoidCallback? onTour,
}) {
  void push(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));
  return [
    ToolEntry(
      key: 'tool-phone-check',
      icon: Icons.phonelink_setup_rounded,
      title: s.toolPhoneCheck,
      subtitle: s.toolPhoneCheckSub,
      open: (c) => push(c, const PhoneCheckScreen()),
    ),
    ToolEntry(
      key: 'tool-overview',
      icon: Icons.groups_rounded,
      title: s.toolOverview,
      subtitle: s.toolOverviewSub,
      open: (c) => push(c, ClassOverviewScreen(controller: controller)),
    ),
    ToolEntry(
      key: 'tool-sync',
      icon: Icons.cloud_queue_rounded,
      title: s.toolSync,
      subtitle: s.toolSyncSub,
      open: (c) => push(c, SyncStatusScreen(controller: controller)),
    ),
    ToolEntry(
      key: 'tool-tour',
      icon: Icons.school_rounded,
      title: s.toolTour,
      subtitle: s.toolTourSub,
      open: (c) => onTour != null ? onTour() : push(c, const TourScreen()),
    ),
    ToolEntry(
      key: 'tool-voices',
      icon: Icons.record_voice_over_rounded,
      title: s.toolVoices,
      subtitle: s.toolVoicesSub,
      open: (c) => push(c, const VoiceRecordingScreen()),
    ),
    ToolEntry(
      key: 'tool-help',
      icon: Icons.forum_rounded,
      title: s.askJugnu,
      subtitle: s.toolHelpSub,
      open: showHelpPopup,
    ),
  ];
}

/// The tools as a bottom sheet (tablet layout's Tools button).
Future<void> showToolsSheet(
  BuildContext context,
  RegisterController controller, {
  VoidCallback? onTour,
}) {
  final tools = toolEntries(
    AppStrings.of(context),
    controller,
    onTour: onTour,
  );
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: IlmColors.cream,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          key: const Key('tools-sheet'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in tools)
              ListTile(
                key: Key(t.key),
                minTileHeight: 56,
                leading: Icon(t.icon, color: IlmColors.aubergine),
                title: Text(t.title),
                subtitle: Text(t.subtitle),
                onTap: () {
                  Navigator.of(sheet).pop();
                  t.open(context);
                },
              ),
            const SizedBox(height: IlmSpace.md),
          ],
        ),
      ),
    ),
  );
}
