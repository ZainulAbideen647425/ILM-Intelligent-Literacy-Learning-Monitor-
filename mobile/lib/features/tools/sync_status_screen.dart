import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import '../../core/session/app_session.dart';
import '../../data/server/sync_service.dart';
import '../../data/session_store.dart';
import '../../shared/widgets/ilm_button.dart';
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
        listenable: Listenable.merge([
          controller,
          controller.store,
          SessionScope.of(context).sync,
        ]),
        builder: (context, _) {
          final session = SessionScope.of(context);
          final sync = session.sync;
          final room = controller.classRoom!;
          final queue = controller.pendingUploads;
          final refused = {
            for (final saved in controller.store.saved)
              if (saved.state == UploadState.refused)
                saved.capture.clientId: saved.message ?? '',
          };
          final status = !session.connected
              ? s.syncNotConnected
              : sync.busy
              ? s.syncUploading
              : switch (sync.lastOutcome) {
                  SyncOutcome.offline => s.syncOfflineNow,
                  SyncOutcome.signInNeeded => s.syncSignInAgain,
                  SyncOutcome.done when sync.lastUploaded > 0 => s.syncUploaded(
                    sync.lastUploaded,
                  ),
                  _ => s.syncServerNote,
                };
          final earlier = room.savedOfflineCount - queue.length;
          String nameOf(String id) => room.children
              .firstWhere((c) => c.id == id, orElse: () => room.children.first)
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
              Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  key: const Key('sync-status-text'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (session.connected && queue.isNotEmpty) ...[
                const SizedBox(height: IlmSpace.md),
                IlmButton(
                  key: const Key('sync-now'),
                  label: s.syncNow,
                  icon: Icons.cloud_upload_rounded,
                  onPressed: sync.busy ? null : sync.syncNow,
                ),
              ],
              const SizedBox(height: IlmSpace.lg),
              for (final c in queue.reversed)
                Card(
                  key: Key('sync-${c.childId}'),
                  margin: const EdgeInsets.only(bottom: IlmSpace.sm),
                  child: ListTile(
                    leading: Icon(
                      refused.containsKey(c.clientId)
                          ? Icons.error_outline_rounded
                          : Icons.cloud_queue_rounded,
                      color: refused.containsKey(c.clientId)
                          ? IlmColors.rose
                          : IlmColors.peacock,
                    ),
                    title: Text(nameOf(c.childId)),
                    subtitle: Text(
                      [
                        '${c.startedAt.day}/${c.startedAt.month}/${c.startedAt.year}',
                        s.syncCounts(c.writing.length, c.readings.length),
                        if (c.roomNoiseDb case final db?)
                          s.roomLevel(db.round()),
                        if (refused[c.clientId] case final why?)
                          s.syncRefused(why),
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
