import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/session_capture.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../shared/widgets/child_tile.dart';
import '../../shared/widgets/filter_bar.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/jugnu.dart';
import '../../shared/widgets/progress_ring.dart';
import '../../shared/widgets/truck_art.dart';
import '../auth/sign_in_screen.dart';
import '../child_session/child_session_screen.dart';
import '../child_session/prompts.dart';
import '../result/result_screen.dart';
import 'register_controller.dart';

/// Screen 1 of the Direction B design: the class register.
class ClassRegisterScreen extends StatefulWidget {
  const ClassRegisterScreen({super.key, this.onToggleLanguage});

  final VoidCallback? onToggleLanguage;

  @override
  State<ClassRegisterScreen> createState() => _ClassRegisterScreenState();
}

class _ClassRegisterScreenState extends State<ClassRegisterScreen> {
  RegisterController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final session = SessionScope.read(context);
      _controller = RegisterController(
        repository: session.screening,
        classId: session.classId,
      )..load();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _start(Child child) async {
    final controller = _controller!;
    final prompts = const PromptPlanner().planFor(
      child.id,
      attempt: controller.attemptFor(child),
      avoid: controller.lastPromptIds,
    );
    final capture = await Navigator.of(context).push<SessionCapture>(
      MaterialPageRoute(
        builder: (_) => ChildSessionScreen(student: child, prompts: prompts),
      ),
    );
    if (!mounted || capture == null) return;
    _controller!.completeSession(child.id, capture: capture);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).sessionSaved)),
    );
  }

  Future<void> _openResult(Child child) async {
    final session = SessionScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final waiting = AppStrings.of(context).awaitingResult;
    final result = await session.screening.getResult(child.id);
    if (!mounted) return;
    if (result == null) {
      messenger.showSnackBar(SnackBar(content: Text(waiting)));
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          student: child,
          classRoom: _controller!.classRoom!,
          result: result,
          controller: _controller!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final room = controller.classRoom;
        if (room == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _Header(room: room, onToggleLanguage: widget.onToggleLanguage),
                Expanded(
                  child: _Body(
                    controller: controller,
                    onStart: _start,
                    onOpenResult: _openResult,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _StartBar(room: room, onStart: _start),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.room, this.onToggleLanguage});

  final ClassRoom room;
  final VoidCallback? onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final white = theme.textTheme.bodySmall!.copyWith(color: IlmColors.white);
    return Column(
      children: [
        Container(
          color: IlmColors.aubergine,
          padding: const EdgeInsetsDirectional.fromSTEB(
            IlmSpace.lg,
            IlmSpace.sm,
            IlmSpace.sm,
            IlmSpace.lg,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    s.appName,
                    style: theme.textTheme.titleLarge!.copyWith(
                      color: IlmColors.marigold,
                    ),
                  ),
                  const SizedBox(width: IlmSpace.sm),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('saved-offline-button'),
                        onPressed: () => _showOffline(context, room),
                        style: TextButton.styleFrom(
                          foregroundColor: IlmColors.white,
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(
                          '${room.savedOfflineCount} ${s.savedOffline}',
                          key: const Key('saved-offline'),
                          textAlign: TextAlign.end,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: white,
                        ),
                      ),
                    ),
                  ),
                  LanguageButton(onPressed: onToggleLanguage),
                  IconButton(
                    key: const Key('sign-out'),
                    tooltip: s.signOut,
                    color: IlmColors.white,
                    icon: const Icon(Icons.logout),
                    onPressed: () => SessionScope.read(context).signOut(),
                  ),
                ],
              ),
              const SizedBox(height: IlmSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (SessionScope.of(context).teacher
                            case final teacher?)
                          Text(
                            s.greetTeacher(teacher.firstName),
                            key: const Key('register-greeting'),
                            style: theme.textTheme.titleMedium!.copyWith(
                              color: IlmColors.marigold,
                            ),
                          ),
                        Text(
                          room.name,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.headlineMedium!.copyWith(
                            color: IlmColors.white,
                          ),
                        ),
                        Text(
                          room.nameUr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: IlmFonts.urdu,
                            fontSize: 16,
                            height: 1.8,
                            color: IlmColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  BouncyJugnu(
                    key: const Key('register-jugnu'),
                    size: 64,
                    glow: room.total == 0
                        ? 0
                        : room.screenedCount / room.total,
                    accessory: JugnuAccessory.forDate(DateTime.now()),
                    semanticLabel: s.mascotGlow,
                  ),
                  const SizedBox(width: IlmSpace.sm),
                  ProgressRing(done: room.screenedCount, total: room.total),
                ],
              ),
            ],
          ),
        ),
        const TruckArtBand(),
      ],
    );
  }
}

void _showOffline(BuildContext context, ClassRoom room) {
  final s = AppStrings.of(context);
  final theme = Theme.of(context);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: IlmColors.aubergine,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        key: const Key('offline-sheet'),
        padding: const EdgeInsets.fromLTRB(
          IlmSpace.xl,
          0,
          IlmSpace.xl,
          IlmSpace.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Jugnu(
              pose: JugnuPose.sleep,
              size: 140,
              glow: 0.3,
              semanticLabel: s.mascotNap,
            ),
            const SizedBox(height: IlmSpace.md),
            Text(
              s.offlineTitle(room.savedOfflineCount),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall!.copyWith(
                color: IlmColors.glow,
              ),
            ),
            const SizedBox(height: IlmSpace.sm),
            Text(
              s.offlineBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: IlmColors.cream,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body({
    required this.controller,
    required this.onStart,
    required this.onOpenResult,
  });

  final RegisterController controller;
  final ValueChanged<Child> onStart;
  final ValueChanged<Child> onOpenResult;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final room = controller.classRoom!;
    final children = controller.visibleChildren;
    final teacher = SessionScope.of(context).teacher;
    final next = room.nextChild;
    return CustomScrollView(
      slivers: [
        if (teacher != null && next != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              IlmSpace.lg,
              IlmSpace.lg,
              IlmSpace.lg,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: _JugnuTip(
                text: s.tipStartWith(
                  teacher.firstName,
                  room.total - room.screenedCount,
                  next.firstName,
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            IlmSpace.lg,
            IlmSpace.lg,
            IlmSpace.lg,
            IlmSpace.md,
          ),
          sliver: SliverToBoxAdapter(
            child: FilterBar<RegisterFilter>(
              selected: controller.filter,
              onChanged: controller.setFilter,
              options: [
                FilterOption(
                  value: RegisterFilter.everyone,
                  label: s.filterEveryone,
                ),
                FilterOption(
                  value: RegisterFilter.followUp,
                  label: s.signalFollowUp,
                  count: room.countOf(Signal.followUp),
                ),
                FilterOption(
                  value: RegisterFilter.notYet,
                  label: s.signalNotYet,
                  count: room.countOf(Signal.notYet),
                ),
              ],
            ),
          ),
        ),
        if (children.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(IlmSpace.xl),
              child: Text(s.noChildrenInFilter, textAlign: TextAlign.center),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              IlmSpace.lg,
              0,
              IlmSpace.lg,
              IlmSpace.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: TileRows(
                tiles: [
                  for (final child in children)
                    ChildTile(
                      key: ValueKey('tile-${child.id}'),
                      student: child,
                      onTap: child.canStart
                          ? () => onStart(child)
                          : child.hasConsent && child.signal != Signal.notYet
                          ? () => onOpenResult(child)
                          : null,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StartBar extends StatelessWidget {
  const _StartBar({required this.room, required this.onStart});

  final ClassRoom room;
  final ValueChanged<Child> onStart;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final next = room.nextChild;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          IlmSpace.lg,
          IlmSpace.sm,
          IlmSpace.lg,
          IlmSpace.lg,
        ),
        child: next == null
            ? _ClassDone(
                title: s.classDoneTitle(
                  SessionScope.of(context).teacher?.firstName ?? '',
                ),
                body: s.allScreened,
              )
            : IlmButton(
                key: const Key('start-next'),
                label: '${s.startWith} ${next.firstName}',
                icon: Directionality.of(context) == TextDirection.rtl
                    ? Icons.arrow_back
                    : Icons.arrow_forward,
                onPressed: () => onStart(next),
              ),
      ),
    );
  }
}

/// Jugnu's tip bubble at the top of the register.
class _JugnuTip extends StatelessWidget {
  const _JugnuTip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('jugnu-tip'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        IlmSpace.sm,
        IlmSpace.sm,
        IlmSpace.lg,
        IlmSpace.sm,
      ),
      decoration: BoxDecoration(
        color: IlmColors.white,
        borderRadius: BorderRadius.circular(IlmRadius.lg),
      ),
      child: Row(
        children: [
          const Jugnu(pose: JugnuPose.point, size: 56, glow: 0.7),
          const SizedBox(width: IlmSpace.sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Shown instead of "Start with …" once the whole class is screened.
class _ClassDone extends StatelessWidget {
  const _ClassDone({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = AppStrings.of(context);
    return Row(
      key: const Key('class-done'),
      children: [
        Jugnu(
          pose: JugnuPose.cheer,
          size: 72,
          glow: 1,
          semanticLabel: s.mascotCheer,
        ),
        const SizedBox(width: IlmSpace.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              Text(
                body,
                style: theme.textTheme.bodySmall!.copyWith(
                  color: IlmColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
