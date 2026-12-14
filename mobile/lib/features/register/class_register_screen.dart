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

  /// Tablet layout: the child whose result fills the right-hand pane.
  (Child, ScreeningResult)? _selected;

  static bool isTablet(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= 840 && size.shortestSide >= 600;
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
    if (isTablet(context)) {
      setState(() => _selected = (child, result));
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
        final ownClass = _roster?.classById(room.id) != null;
        final tools = toolEntries(
          AppStrings.of(context),
          controller,
          onTour: _openTour,
        );
        final body = room.total == 0
            ? _EmptyClass(classId: room.id)
            : _Body(
                controller: controller,
                onStart: _start,
                onOpenResult: _openResult,
              );
        final startBar = room.total == 0
            ? null
            : _StartBar(
                room: room,
                onStart: _start,
                paused: controller.paused.keys.toSet(),
              );
        const askJugnu = _AskJugnuButton();
        if (isTablet(context)) {
          final selected = _selected;
          return Scaffold(
            key: const Key('register-tablet'),
            floatingActionButton: askJugnu,
            body: Row(
              children: [
                _Rail(
                  ownClass: ownClass,
                  roomId: room.id,
                  newTour: _tourSeen == false,
                  onTools: () =>
                      showToolsSheet(context, controller, onTour: _openTour),
                  onToggleLanguage: widget.onToggleLanguage,
                ),
                SizedBox(
                  width: 420,
                  child: SafeArea(
                    left: false,
                    right: false,
                    child: Column(
                      children: [
                        _Header(room: room),
                        Expanded(child: body),
                        ?startBar,
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, color: IlmColors.lavender),
                Expanded(
                  child: selected == null
                      ? const _PickChildPane()
                      : ResultScreen(
                          key: ValueKey('pane-${selected.$1.id}'),
                          student: selected.$1,
                          classRoom: room,
                          result: selected.$2,
                          controller: controller,
                          embedded: true,
                        ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          drawer: _RegisterDrawer(
            room: room,
            ownClass: ownClass,
            tools: tools,
            hostContext: context,
            onToggleLanguage: widget.onToggleLanguage,
          ),
          floatingActionButton: askJugnu,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _Header(
                  room: room,
                  withMenu: true,
                  newTour: _tourSeen == false,
                ),
                Expanded(child: body),
              ],
            ),
          ),
          bottomNavigationBar: startBar,
        );
      },
    );
  }
}

/// The register's top: menu (phone), saved-offline count, greeting, the
/// class (tap to change it), Jugnu and the progress ring.
class _Header extends StatelessWidget {
  const _Header({
    required this.room,
    this.withMenu = false,
    this.newTour = false,
  });

  final ClassRoom room;

  /// Phone layout: a menu button that opens the side drawer.
  final bool withMenu;

  /// The tour was not taken yet: a dot on the menu button.
  final bool newTour;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final white = theme.textTheme.bodySmall!.copyWith(color: IlmColors.white);
    return Column(
      children: [
        Container(
          color: IlmColors.aubergine,
          padding: EdgeInsetsDirectional.fromSTEB(
            withMenu ? IlmSpace.xs : IlmSpace.lg,
            IlmSpace.xs,
            IlmSpace.sm,
            IlmSpace.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (withMenu)
                    Builder(
                      builder: (context) => IconButton(
                        key: const Key('menu'),
                        tooltip: s.menu,
                        color: IlmColors.white,
                        icon: Badge(
                          key: newTour ? const Key('tools-badge') : null,
                          isLabelVisible: newTour,
                          smallSize: 10,
                          backgroundColor: IlmColors.marigold,
                          child: const Icon(Icons.menu_rounded),
                        ),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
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
                ],
              ),
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: withMenu ? IlmSpace.md : 0,
                ),
                child: Row(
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
                          InkWell(
                            key: const Key('switch-class'),
                            borderRadius: BorderRadius.circular(IlmRadius.sm),
                            onTap: () => showClassPicker(context),
                            child: Semantics(
                              button: true,
                              hint: s.switchClass,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        room.name,
                                        textDirection: TextDirection.ltr,
                                        style: theme.textTheme.headlineMedium!
                                            .copyWith(color: IlmColors.white),
                                      ),
                                    ),
                                    const SizedBox(width: IlmSpace.xs),
                                    const Icon(
                                      Icons.expand_more_rounded,
                                      color: IlmColors.white,
                                    ),
                                  ],
                                ),
                              ),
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
                      size: 56,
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
              ),
            ],
          ),
        ),
        const TruckArtBand(),
      ],
    );
  }
}

/// Floating Jugnu button: Ask Jugnu pops up over the register.
class _AskJugnuButton extends StatelessWidget {
  const _AskJugnuButton();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return FloatingActionButton(
      key: const Key('ask-jugnu'),
      tooltip: s.askJugnu,
      backgroundColor: IlmColors.aubergine,
      foregroundColor: IlmColors.marigold,
      onPressed: () => showHelpPopup(context),
      child: const Icon(Icons.forum_rounded),
    );
  }
}

/// Phone layout: everything that used to crowd the header, in a side
/// drawer (design option E).
class _RegisterDrawer extends StatelessWidget {
  const _RegisterDrawer({
    required this.room,
    required this.ownClass,
    required this.tools,
    required this.hostContext,
    this.onToggleLanguage,
  });

  final ClassRoom room;
  final bool ownClass;
  final List<ToolEntry> tools;

  /// The register's context: tools open from it after the drawer closes.
  final BuildContext hostContext;
  final VoidCallback? onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final session = SessionScope.of(context);
    final teacher = session.teacher;
    final others = [
      for (final c in session.roster.classes)
        if (c.id != room.id) c,
    ];
    void run(void Function() action) {
      Navigator.of(context).pop();
      action();
    }

    Widget section(String text) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        IlmSpace.lg,
        IlmSpace.lg,
        IlmSpace.lg,
        IlmSpace.xs,
      ),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium!.copyWith(
          color: IlmColors.lavender,
          letterSpacing: 1.2,
        ),
      ),
    );

    Widget item({
      required String key,
      required IconData icon,
      required String title,
      String? trailing,
      bool selected = false,
      required VoidCallback onTap,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: IlmSpace.sm),
      child: ListTile(
        key: Key(key),
        minTileHeight: 52,
        selected: selected,
        selectedTileColor: IlmColors.marigold,
        selectedColor: IlmColors.aubergine,
        iconColor: IlmColors.marigold,
        textColor: IlmColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IlmRadius.md),
        ),
        leading: Icon(icon),
        title: Text(title),
        trailing: trailing == null ? null : Text(trailing),
        onTap: onTap,
      ),
    );

    return Drawer(
      key: const Key('register-drawer'),
      backgroundColor: IlmColors.aubergine,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: IlmSpace.lg),
                children: [
                  if (teacher != null)
                    ListTile(
                      key: const Key('drawer-teacher'),
                      leading: CircleAvatar(
                        backgroundColor: IlmColors.lavender,
                        foregroundColor: IlmColors.aubergine,
                        child: Text(
                          teacher.firstName.isEmpty
                              ? '?'
                              : teacher.firstName.substring(0, 1),
                        ),
                      ),
                      title: Text(
                        teacher.name,
                        style: theme.textTheme.titleMedium!.copyWith(
                          color: IlmColors.white,
                        ),
                      ),
                      subtitle: Text(
                        teacher.email,
                        style: const TextStyle(color: IlmColors.lavender),
                      ),
                    ),
                  section(s.myClasses),
                  item(
                    key: 'drawer-class-${room.id}',
                    icon: Icons.class_rounded,
                    title: room.name,
                    trailing: '${room.screenedCount}/${room.total}',
                    selected: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  for (final c in others)
                    item(
                      key: 'drawer-class-${c.id}',
                      icon: Icons.class_outlined,
                      title: c.name,
                      onTap: () => run(() => session.selectClass(c.id)),
                    ),
                  item(
                    key: 'drawer-change-class',
                    icon: Icons.swap_horiz_rounded,
                    title: s.switchClass,
                    onTap: () => run(() => showClassPicker(hostContext)),
                  ),
                  section(s.tools),
                  if (ownClass)
                    item(
                      key: 'manage-students',
                      icon: Icons.group_add_rounded,
                      title: s.manageStudents,
                      onTap: () =>
                          run(() => openManageStudents(hostContext, room.id)),
                    ),
                  for (final t in tools)
                    item(
                      key: t.key,
                      icon: t.icon,
                      title: t.title,
                      onTap: () => run(() => t.open(hostContext)),
                    ),
                ],
              ),
            ),
            const Divider(color: Color(0x33FFFFFF), height: 1),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(IlmSpace.md),
              // Wraps when the words are long (Urdu) instead of overflowing.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: IlmSpace.sm,
                runSpacing: IlmSpace.xs,
                children: [
                  LanguageButton(onPressed: onToggleLanguage),
                  TextButton.icon(
                    key: const Key('sign-out'),
                    style: TextButton.styleFrom(
                      foregroundColor: IlmColors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(s.signOut),
                    onPressed: () => run(session.signOut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tablet layout: a rail on the side (design option F).
class _Rail extends StatelessWidget {
  const _Rail({
    required this.ownClass,
    required this.roomId,
    required this.onTools,
    this.newTour = false,
    this.onToggleLanguage,
  });

  final bool ownClass;
  final String roomId;
  final VoidCallback onTools;
  final bool newTour;
  final VoidCallback? onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    Widget destination(
      String key,
      IconData icon,
      String label,
      VoidCallback? onTap, {
      bool selected = false,
      bool badge = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: IlmSpace.xs),
      child: Material(
        color: selected ? IlmColors.marigold : Colors.transparent,
        borderRadius: BorderRadius.circular(IlmRadius.md),
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(IlmRadius.md),
          onTap: onTap,
          child: SizedBox(
            width: 76,
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  key: badge ? const Key('tools-badge') : null,
                  isLabelVisible: badge,
                  smallSize: 10,
                  backgroundColor: IlmColors.marigold,
                  child: Icon(
                    icon,
                    color: selected ? IlmColors.aubergine : IlmColors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? IlmColors.aubergine : IlmColors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Container(
      key: const Key('register-rail'),
      width: 92,
      color: IlmColors.aubergine,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: IlmSpace.lg),
            Text(
              s.appName,
              style: Theme.of(
                context,
              ).textTheme.titleLarge!.copyWith(color: IlmColors.marigold),
            ),
            const SizedBox(height: IlmSpace.lg),
            destination(
              'rail-class',
              Icons.class_rounded,
              s.myClasses,
              () => showClassPicker(context),
              selected: true,
            ),
            if (ownClass)
              destination(
                'manage-students',
                Icons.group_add_rounded,
                s.manageStudents,
                () => openManageStudents(context, roomId),
              ),
            destination(
              'tools',
              Icons.handyman_rounded,
              s.tools,
              onTools,
              badge: newTour,
            ),
            destination(
              'rail-help',
              Icons.forum_rounded,
              s.helpButton,
              () => showHelpPopup(context),
            ),
            const Spacer(),
            LanguageButton(onPressed: onToggleLanguage),
            IconButton(
              key: const Key('sign-out'),
              tooltip: s.signOut,
              color: IlmColors.white,
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => SessionScope.read(context).signOut(),
            ),
            const SizedBox(height: IlmSpace.md),
          ],
        ),
      ),
    );
  }
}

/// Tablet layout, right-hand pane before a child is picked.
class _PickChildPane extends StatelessWidget {
  const _PickChildPane();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Center(
      key: const Key('pick-child-pane'),
      child: Padding(
        padding: const EdgeInsets.all(IlmSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.touch_app_rounded,
              size: 56,
              color: IlmColors.lavenderDeep,
            ),
            const SizedBox(height: IlmSpace.lg),
            Text(
              s.pickChildResult,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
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
