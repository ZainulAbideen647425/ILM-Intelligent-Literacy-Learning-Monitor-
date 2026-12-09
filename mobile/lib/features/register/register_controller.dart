import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/models/session_capture.dart';
import '../../core/models/teacher_checklist.dart';
import '../../core/parents/parent_notice.dart';
import '../../data/screening_repository.dart';
import '../../data/session_store.dart';

enum RegisterFilter { everyone, followUp, notYet }

/// State for the class register: the class, the active filter and
/// recording finished sessions while offline.
class RegisterController extends ChangeNotifier {
  RegisterController({
    required this.repository,
    required this.classId,
    SessionStore? store,
  }) : store = store ?? SessionStore.memory();

  final ScreeningRepository repository;
  final String classId;

  /// Finished and paused sessions, kept on the phone until they upload.
  final SessionStore store;

  ClassRoom? _classRoom;
  ClassRoom? get classRoom => _classRoom;

  Object? _error;
  Object? get error => _error;

  /// Prompts used in the last session on this phone. The next child's plan
  /// avoids them, so children screened one after another never get the same
  /// letters or passages.
  Set<String> _lastPromptIds = const {};
  Set<String> get lastPromptIds => _lastPromptIds;

  /// 0 for a child's first screening, 1 for the first rescreen, and so on.
  int attemptFor(Child child) =>
      child.sessionsCount +
      pendingUploads.where((c) => c.childId == child.id).length;

  /// This class's sessions saved on the phone and not yet uploaded.
  List<SessionCapture> get pendingUploads => store.capturesFor(classId);

  /// Teacher actions from the result screen (kept offline until sync).
  final Map<String, ReferralStatus> _referrals = {};
  final Set<String> _rescreen = {};
  final Map<String, String> _notes = {};
  final Map<String, ParentNotice> _notices = {};
  final Map<String, TeacherChecklist> _checklists = {};
  final Map<String, double> _roomNoise = {};

  /// Room level from the check before this child's session (dBFS).
  void setRoomNoise(String childId, double? db) {
    if (db == null) {
      _roomNoise.remove(childId);
    } else {
      _roomNoise[childId] = db;
    }
  }

  /// A session the teacher paused, to continue later.
  SessionProgress? pausedOf(String childId) => store.paused[childId];
  Map<String, SessionProgress> get paused => store.paused;

  void pause(SessionProgress progress) {
    store.pause(progress);
    notifyListeners();
  }

  /// The teacher's checklist for a child, once answered.
  TeacherChecklist? checklistOf(String childId) => _checklists[childId];

  void setChecklist(String childId, TeacherChecklist checklist) {
    _checklists[childId] = checklist;
    notifyListeners();
  }

  /// Last time the parent was told (WhatsApp or email), if ever.
  ParentNotice? noticeOf(String childId) => _notices[childId];

  void recordParentNotice(String childId, NoticeChannel channel, DateTime at) {
    _notices[childId] = ParentNotice(channel: channel, at: at);
    notifyListeners();
  }

  ReferralStatus? referralOf(String childId) => _referrals[childId];
  bool isRescreenPlanned(String childId) => _rescreen.contains(childId);
  String? noteOf(String childId) => _notes[childId];
  Map<String, ReferralStatus> get referrals => Map.unmodifiable(_referrals);

  void addToReferralList(String childId) {
    _referrals.putIfAbsent(childId, () => ReferralStatus.meetParents);
    notifyListeners();
  }

  void toggleRescreen(String childId) {
    if (!_rescreen.remove(childId)) _rescreen.add(childId);
    notifyListeners();
  }

  void setNote(String childId, String note) {
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      _notes.remove(childId);
    } else {
      _notes[childId] = trimmed;
    }
    notifyListeners();
  }

  RegisterFilter _filter = RegisterFilter.everyone;
  RegisterFilter get filter => _filter;

  Future<void> load() async {
    try {
      final room = await repository.getClass(classId);
      // Sessions still on this phone count as saved offline, after a
      // restart too.
      final waiting = {for (final c in pendingUploads) c.childId};
      _classRoom = waiting.isEmpty
          ? room
          : room.copyWith(
              savedOfflineCount: room.savedOfflineCount + pendingUploads.length,
              children: [
                for (final c in room.children)
                  waiting.contains(c.id)
                      ? c.copyWith(hasPendingSession: true)
                      : c,
              ],
            );
      _error = null;
    } catch (e) {
      _error = e;
    }
    notifyListeners();
  }

  /// Shows the spinner again and reloads (after a failed load).
  Future<void> retry() async {
    _error = null;
    notifyListeners();
    await load();
  }

  void setFilter(RegisterFilter value) {
    if (value == _filter) return;
    _filter = value;
    notifyListeners();
  }

  List<Child> get visibleChildren {
    final children = _classRoom?.children ?? const <Child>[];
    return switch (_filter) {
      RegisterFilter.everyone => children,
      RegisterFilter.followUp =>
        children.where((c) => c.signal == Signal.followUp).toList(),
      RegisterFilter.notYet =>
        children.where((c) => c.signal == Signal.notYet).toList(),
    };
  }

  /// Marks [childId]'s session as saved offline and moves "next up" to the
  /// following child who can start.
  void completeSession(String childId, {SessionCapture? capture}) {
    final room = _classRoom;
    if (room == null) return;
    if (capture != null) {
      store.add(
        classId,
        capture.copyWith(
          checklist: _checklists[childId],
          roomNoiseDb: _roomNoise[childId],
        ),
      );
      _lastPromptIds = capture.promptIds;
    }
    final updated = [
      for (final c in room.children)
        c.id == childId
            ? c.copyWith(hasPendingSession: true, isNextUp: false)
            : c.copyWith(isNextUp: false),
    ];
    var next = room.copyWith(
      children: updated,
      savedOfflineCount: room.savedOfflineCount + 1,
    );
    final nextChild = next.nextChild;
    if (nextChild != null) {
      next = next.copyWith(
        children: [
          for (final c in next.children)
            c.id == nextChild.id ? c.copyWith(isNextUp: true) : c,
        ],
      );
    }
    _classRoom = next;
    notifyListeners();
  }
}
