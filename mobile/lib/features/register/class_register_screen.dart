import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/session_capture.dart';
import '../../core/models/teacher_checklist.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/tokens.g.dart';
import '../../data/roster.dart';
import '../../data/server/sync_service.dart';
import '../../shared/widgets/child_tile.dart';
import '../../shared/widgets/filter_bar.dart';
import '../../shared/widgets/ilm_button.dart';
import '../../shared/widgets/jugnu.dart';
import '../../shared/widgets/progress_ring.dart';
import '../../shared/widgets/truck_art.dart';
import '../auth/sign_in_screen.dart';
import '../checklist/teacher_checklist_screen.dart';
import '../help/help_chat_screen.dart';
import '../child_session/child_session_screen.dart';
import '../child_session/prompts.dart';
import '../result/result_screen.dart';
import '../roster/class_picker.dart';
import '../roster/manage_students_screen.dart';
import '../tools/room_check_screen.dart';
import '../tools/tools_sheet.dart';
import '../tools/tour_screen.dart';
import 'register_controller.dart';

/// Screen 1 of the Direction B design: the class register.
class ClassRegisterScreen extends StatefulWidget {
  const ClassRegisterScreen({super.key, this.onToggleLanguage});

  final VoidCallback? onToggleLanguage;

  @override
  State<ClassRegisterScreen> createState() => _ClassRegisterScreenState();
}

class _ClassRegisterScreenState extends State<ClassRegisterScreen> {
  /// One controller per class, kept while the screen lives, so switching
  /// classes never drops sessions waiting to sync.
  final Map<String, RegisterController> _controllers = {};
  RegisterController? _controller;
  Roster? _roster;
  SyncService? _sync;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Depends on the session, so this runs again when the class changes.
    final session = SessionScope.of(context);
    final classId = session.classId;
    _controller = _controllers.putIfAbsent(
      classId,
      () => RegisterController(
        repository: session.screening,
        classId: classId,
        store: session.store,
      )..load(),
    );
    _roster ??= session.roster..addListener(_rosterChanged);
    _sync ??= session.sync..addListener(_syncChanged);
    if (!_tourLoaded) {
      _tourLoaded = true;
      _loadTour();
    }
  }

  /// Students added, edited or removed: reload the class on screen.
  void _rosterChanged() {
    final id = _controller?.classId;
    if (id != null && _roster?.classById(id) != null) _controller!.load();
  }

  /// Sessions reached the school server: show the server's view (waiting
  /// for scoring, or results).
  void _syncChanged() {
    final sync = _sync!;
    if (!sync.busy && sync.lastUploaded > 0) {
      for (final c in _controllers.values) {
        c.load();
      }
    }
  }

  @override
  void dispose() {
    _roster?.removeListener(_rosterChanged);
    _sync?.removeListener(_syncChanged);
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _start(Child child) async {
    final controller = _controller!;
    // The teacher's checklist comes first, once per child (teacher only).
    if (controller.checklistOf(child.id) == null) {
      final answers = await Navigator.of(context).push<TeacherChecklist>(
        MaterialPageRoute(
          builder: (_) => TeacherChecklistScreen(student: child),
        ),
      );
      if (!mounted || answers == null) return;
      controller.setChecklist(child.id, answers);
    }
    // The room is checked before every sitting (and saved with it).
    final room = await Navigator.of(context).push<RoomCheck>(
      MaterialPageRoute(builder: (_) => RoomCheckScreen(student: child)),
    );
    if (!mounted || room == null) return;
    controller.setRoomNoise(child.id, room.averageDb);
    final paused = controller.pausedOf(child.id);
    final List<ScreeningPrompt> prompts;
    if (paused != null) {
      final byId = {for (final p in PromptBank.all) p.id: p};
      prompts = [for (final id in paused.promptIds) byId[id]!];
    } else {
      prompts = const PromptPlanner().planFor(
        child.id,
        attempt: controller.attemptFor(child),
        avoid: controller.lastPromptIds,
        grade: controller.classRoom?.grade,
      );
    }
    final outcome = await Navigator.of(context).push<Object>(
      MaterialPageRoute(
        builder: (_) => ChildSessionScreen(
          student: child,
          prompts: prompts,
          resume: paused,
        ),
      ),
    );
    if (!mounted) return;
    if (outcome is SessionProgress) {
      controller.pause(outcome);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).sessionPaused)),
      );
      return;
    }
    if (outcome is! SessionCapture) return;
    final capture = outcome;
    _controller!.completeSession(child.id, capture: capture);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).sessionSaved)),
    );
  }

  /// Null until read from the phone; false shows the tour banner.
  bool? _tourSeen;
  bool _tourLoaded = false;

  Future<void> _loadTour() async {
    final seen = await SessionScope.read(context).profiles.tourSeen();
    if (mounted) setState(() => _tourSeen = seen);
  }

  Future<void> _openTour() async {
    setState(() => _tourSeen = true);
    unawaited(SessionScope.read(context).profiles.markTourSeen());
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TourScreen()));
  }

  /// After a failed load: fetch the teacher's classes again (the admin may
  /// have just assigned one), then open it.
  Future<void> _retry() async {
    final session = SessionScope.read(context);
    final controller = _controller!;
    unawaited(controller.retry());
    if (!session.connected) return;
    await session.roster.load();
    final classes = session.roster.classes;
    if (classes.isNotEmpty &&
        session.roster.classById(session.classId) == null) {
      session.selectClass(classes.first.id);
    }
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
          if (controller.error != null) {
            final session = SessionScope.read(context);
            return _LoadProblem(
              noClass: session.connected && session.roster.classes.isEmpty,
              onRetry: _retry,
              onSignOut: session.signOut,
            );
          }
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(IlmSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: IlmSpace.lg),
                    Text(
                      AppStrings.of(context).registerOpening,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _Header(
                  room: room,
                  onToggleLanguage: widget.onToggleLanguage,
                  ownClass: _roster?.classById(room.id) != null,
                  onTools: () =>
                      showToolsSheet(context, controller, onTour: _openTour),
                  newTour: _tourSeen == false,
                ),
                Expanded(
                  child: room.total == 0
                      ? _EmptyClass(classId: room.id)
                      : _Body(
                          controller: controller,
                          onStart: _start,
                          onOpenResult: _openResult,
                        ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: room.total == 0
              ? null
              : _StartBar(
                  room: room,
                  onStart: _start,
                  paused: controller.paused.keys.toSet(),
                ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.room,
    this.onToggleLanguage,
    this.ownClass = false,
    this.onTools,
    this.newTour = false,
  });

  /// The tour was not taken yet: a dot on Tools.
  final bool newTour;

  final ClassRoom room;
  final VoidCallback? onToggleLanguage;
  final VoidCallback? onTools;

  /// A class the teacher added (students can be managed).
  final bool ownClass;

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
                        Wrap(
                          spacing: IlmSpace.xs,
                          children: [
                            _HeaderAction(
                              key: const Key('switch-class'),
                              icon: Icons.swap_horiz_rounded,
                              label: s.switchClass,
                              onPressed: () => showClassPicker(context),
                            ),
                            _HeaderAction(
                              key: const Key('tools'),
                              icon: Icons.handyman_rounded,
                              label: s.tools,
                              badge: newTour,
                              onPressed: onTools ?? () {},
                            ),
                            _HeaderAction(
                              key: const Key('ask-jugnu'),
                              icon: Icons.help_outline_rounded,
                              label: s.helpButton,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const HelpChatScreen(),
                                ),
                              ),
                            ),
                            if (ownClass)
                              _HeaderAction(
                                key: const Key('manage-students'),
                                icon: Icons.group_add_rounded,
                                label: s.manageStudents,
                                onPressed: () =>
                                    openManageStudents(context, room.id),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  BouncyJugnu(
                    key: const Key('register-jugnu'),
                    size: 64,
                    glow: room.total == 0 ? 0 : room.screenedCount / room.total,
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
  const _StartBar({
    required this.room,
    required this.onStart,
    this.paused = const {},
  });

  final ClassRoom room;
  final ValueChanged<Child> onStart;

  /// Children whose session is paused ("Continue with Noor").
  final Set<String> paused;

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
        child: next == null && room.screenedCount == 0
            // Nobody screened yet and nobody can start: consent is missing.
            ? Text(
                s.needsConsent,
                key: const Key('needs-consent'),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium!.copyWith(color: IlmColors.rose),
              )
            : next == null
            ? _ClassDone(
                title: s.classDoneTitle(
                  SessionScope.of(context).teacher?.firstName ?? '',
                ),
                body: s.allScreened,
              )
            : IlmButton(
                key: const Key('start-next'),
                label: paused.contains(next.id)
                    ? s.continueWith(next.firstName)
                    : '${s.startWith} ${next.firstName}',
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

void openManageStudents(BuildContext context, String classId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ManageStudentsScreen(classId: classId),
    ),
  );
}

/// Small white text button in the register header.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// A small marigold dot: something new to look at.
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: IlmColors.white,
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const EdgeInsets.symmetric(horizontal: IlmSpace.sm),
      ),
      icon: Badge(
        key: badge ? const Key('tools-badge') : null,
        isLabelVisible: badge,
        smallSize: 10,
        backgroundColor: IlmColors.marigold,
        child: Icon(icon, size: 20),
      ),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          color: IlmColors.white,
          decoration: TextDecoration.underline,
          decorationColor: IlmColors.white,
        ),
      ),
    );
  }
}

/// A new class with no students yet.
class _EmptyClass extends StatelessWidget {
  const _EmptyClass({required this.classId});

  final String classId;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(IlmSpace.xl),
      child: Column(
        key: const Key('empty-class'),
        children: [
          Jugnu(pose: JugnuPose.curious, size: 160, semanticLabel: s.mascotHmm),
          const SizedBox(height: IlmSpace.md),
          Text(
            s.emptyClassTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: IlmSpace.sm),
          Text(
            s.emptyClassBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: IlmSpace.lg),
          IlmButton(
            key: const Key('empty-add-students'),
            label: s.addStudent,
            icon: Icons.group_add_rounded,
            onPressed: () => openManageStudents(context, classId),
          ),
        ],
      ),
    );
  }
}

/// The class could not be opened: no class assigned yet, or no connection.
class _LoadProblem extends StatelessWidget {
  const _LoadProblem({
    required this.noClass,
    required this.onRetry,
    required this.onSignOut,
  });

  final bool noClass;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('register-load-problem'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(IlmSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  noClass ? Icons.class_outlined : Icons.wifi_off_rounded,
                  size: 56,
                  color: IlmColors.aubergine,
                ),
                const SizedBox(height: IlmSpace.lg),
                Text(
                  noClass ? s.registerNoClassTitle : s.registerLoadFailedTitle,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: IlmSpace.sm),
                Text(
                  noClass ? s.registerNoClassBody : s.registerLoadFailedBody,
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: IlmSpace.xl),
                FilledButton(
                  key: const Key('register-retry'),
                  onPressed: onRetry,
                  child: Text(s.tryAgain),
                ),
                const SizedBox(height: IlmSpace.sm),
                TextButton(
                  key: const Key('register-sign-out'),
                  onPressed: onSignOut,
                  child: Text(s.signOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
