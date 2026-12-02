import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/jugnu.dart';
import '../register/register_controller.dart';

/// What is saved on this phone and waiting to upload. Uploading starts once
/// the school server is connected; until then sessions stay encrypted here.
class SyncStatusScreen extends StatelessWidget {
  const SyncStatusScreen({super.key, required this.controller});

  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.syncTitle),
        leading: const BackButton(
          key: Key('sync-back'),
          color: IlmColors.white,
        ),
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final room = controller.classRoom!;
          final queue = controller.pendingUploads;
          final earlier = room.savedOfflineCount - queue.length;
          String nameOf(String id) => room.children
              .firstWhere(
                (c) => c.id == id,
                orElse: () => room.children.first,
              )
              .displayName;
          return ListView(
            key: const Key('sync-status'),
            padding: const EdgeInsets.all(IlmSpace.lg),
            children: [
              Center(
                child: Jugnu(
                  pose: queue.isEmpty && earlier <= 0
                      ? JugnuPose.thumbs
                      : JugnuPose.sleep,
                  size: 110,
                  glow: 0.4,
                ),
              ),
              const SizedBox(height: IlmSpace.md),
              Text(
                room.savedOfflineCount == 0
                    ? s.syncNone
                    : s.syncWaiting(room.savedOfflineCount),
                key: const Key('sync-summary'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: IlmSpace.sm),
              Text(
                s.syncServerNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: IlmSpace.lg),
              for (final c in queue.reversed)
                Card(
                  key: Key('sync-${c.childId}'),
                  margin: const EdgeInsets.only(bottom: IlmSpace.sm),
                  child: ListTile(
                    leading: const Icon(
                      Icons.cloud_queue_rounded,
                      color: IlmColors.peacock,
                    ),
                    title: Text(nameOf(c.childId)),
                    subtitle: Text(
                      [
                        '${c.startedAt.day}/${c.startedAt.month}/${c.startedAt.year}',
                        s.syncCounts(c.writing.length, c.readings.length),
                        if (c.roomNoiseDb case final db?)
                          s.roomLevel(db.round()),
                      ].join(' · '),
                    ),
                  ),
                ),
              if (earlier > 0)
                Text(
                  s.syncEarlier(earlier),
                  key: const Key('sync-earlier'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: IlmColors.inkMuted,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
