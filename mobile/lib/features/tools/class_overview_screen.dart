import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/theme/tokens.g.dart';
import '../register/register_controller.dart';

/// The teacher's view of the whole class: who is screened, waiting for a
/// result, paused, not yet screened, needs consent, to follow up or watch,
/// and who has a rescreen planned.
class ClassOverviewScreen extends StatelessWidget {
  const ClassOverviewScreen({super.key, required this.controller});

  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.overviewTitle),
        leading: const BackButton(
          key: Key('overview-back'),
          color: IlmColors.white,
        ),
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final room = controller.classRoom!;
          final kids = room.children;
          final groups = <(String, String, List<Child>)>[
            (
              'screened',
              s.ovScreened,
              [
                for (final c in kids)
                  if (c.signal != Signal.notYet) c,
              ],
            ),
            (
              'waiting',
              s.ovWaiting,
              [
                for (final c in kids)
                  if (c.hasPendingSession) c,
              ],
            ),
            (
              'paused',
              s.ovPaused,
              [
                for (final c in kids)
                  if (controller.pausedOf(c.id) != null) c,
              ],
            ),
            (
              'not-yet',
              s.ovNotYet,
              [
                for (final c in kids)
                  if (c.canStart && controller.pausedOf(c.id) == null) c,
              ],
            ),
            (
              'consent',
              s.ovNeedsConsent,
              [
                for (final c in kids)
                  if (!c.hasConsent) c,
              ],
            ),
            (
              'follow-up',
              s.ovFollowUp,
              [
                for (final c in kids)
                  if (c.signal == Signal.followUp) c,
              ],
            ),
            (
              'watch',
              s.ovWatch,
              [
                for (final c in kids)
                  if (c.signal == Signal.watch) c,
              ],
            ),
            (
              'rescreen',
              s.ovRescreen,
              [
                for (final c in kids)
                  if (controller.isRescreenPlanned(c.id)) c,
              ],
            ),
          ];
          return ListView(
            key: const Key('class-overview'),
            padding: const EdgeInsets.all(IlmSpace.lg),
            children: [
              Text(
                s.isUrdu ? room.nameUr : room.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: IlmSpace.md),
              for (final (id, title, children) in groups)
                _Group(id: id, title: title, children: children),
            ],
          );
        },
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.id, required this.title, required this.children});

  final String id;
  final String title;
  final List<Child> children;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Container(
      key: Key('ov-$id'),
      margin: const EdgeInsets.only(bottom: IlmSpace.sm),
      padding: const EdgeInsets.all(IlmSpace.md),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        border: Border.all(color: IlmColors.sand),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Text(
                '${children.length}',
                key: Key('ov-$id-count'),
                style: theme.textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: IlmSpace.xs),
          Text(
            children.isEmpty
                ? s.ovNone
                : children.map((c) => c.displayName).join(', '),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: IlmColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
