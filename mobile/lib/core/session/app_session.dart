import 'package:flutter/widgets.dart';

import '../../data/auth_repository.dart';
import '../audio/audio_capture.dart';
import '../audio/prompt_speaker.dart';
import '../../data/screening_repository.dart';
import '../security/pin_service.dart';
import '../parents/parent_notice.dart';
import '../platform/external_links.dart';
import '../../data/roster.dart';
import 'teacher_profile.dart';

/// Where the teacher is in the sign-in flow.
enum SessionStage { signedOut, createPin, locked, unlocked }

/// App-wide session state (ChangeNotifier from the Flutter SDK, so no extra
/// state-management dependency is needed).
///
/// Transitions: signedOut -> createPin (first sign-in) or locked (PIN exists)
/// -> unlocked; unlocked -> locked (lock) or signedOut (sign out).
class AppSession extends ChangeNotifier {
  AppSession({
    required this.auth,
    required this.pins,
    required ScreeningRepository screening,
    this.audioCaptureFactory = RecordAudioCapture.new,
    PromptSpeaker? speaker,
    String classId = sampleClassId,
    TeacherProfiles? profiles,
    ParentContacts? parents,
    Roster? roster,
    this.openExternal = openInOtherApp,
  }) : profiles = profiles ?? TeacherProfiles(InMemoryPinStore()),
       parents = parents ?? ParentContacts(InMemoryPinStore()),
       roster = roster ?? Roster(InMemoryPinStore()),
       _baseScreening = screening,
       _speaker = speaker,
       _classId = classId;

  /// The sample class that ships with the demo build.
  static const sampleClassId = 'class-3b';

  /// Classes and students the teacher added on this phone.
  final Roster roster;

  /// Parent contacts, encrypted on the phone, kept only with consent.
  final ParentContacts parents;

  /// Opens WhatsApp or email (a fake in tests).
  final OpenExternal openExternal;

  /// The last teacher on this phone (name + email).
  final TeacherProfiles profiles;

  final AuthRepository auth;
  final PinService pins;
  final ScreeningRepository _baseScreening;

  /// Sample data plus the teacher's own classes from [roster].
  late final ScreeningRepository screening = RosterAwareRepository(
    _baseScreening,
    roster,
  );

  /// Creates a microphone recorder for the reading step (faked in tests).
  final AudioCapture Function() audioCaptureFactory;

  /// Says the dictation words, sound-game questions and repeat-after-me
  /// words.
  late final PromptSpeaker speaker = _speaker ?? DeviceSpeaker();
  final PromptSpeaker? _speaker;
  String _classId;

  /// The class shown in the register.
  String get classId => _classId;

  /// Switch the register to another class (sample or the teacher's own).
  void selectClass(String classId) {
    if (classId == _classId) return;
    _classId = classId;
    notifyListeners();
  }

  SessionStage _stage = SessionStage.signedOut;
  SessionStage get stage => _stage;

  TeacherProfile? _teacher;

  /// The signed-in teacher, or null when signed out.
  TeacherProfile? get teacher => _teacher;
  String? get teacherEmail => _teacher?.email;

  /// Returns null on success or an AppStrings error key.
  Future<String?> signIn(String email, String password) =>
      _enter(email, () => auth.signIn(email, password));

  /// Creates the account, then continues like [signIn] (PIN set-up next).
  Future<String?> signUp(String name, String email, String password) =>
      _enter(email, () => auth.signUp(name, email, password), name: name);

  Future<String?> _enter(
    String email,
    Future<String?> Function() call, {
    String? name,
  }) async {
    final error = await call();
    if (error != null) return error;
    final clean = email.trim();
    final saved = await profiles.read();
    final teacherName = name != null && name.trim().isNotEmpty
        ? name.trim()
        : saved != null && saved.email == clean
        ? saved.name
        : TeacherProfile.nameFromEmail(clean);
    _teacher = TeacherProfile(name: teacherName, email: clean);
    await profiles.write(_teacher!);
    _stage = await pins.hasPin() ? SessionStage.locked : SessionStage.createPin;
    notifyListeners();
    return null;
  }

  Future<void> createPin(String pin) async {
    assert(_stage == SessionStage.createPin);
    await pins.setPin(pin);
    _go(SessionStage.unlocked);
  }

  void unlock() {
    assert(_stage == SessionStage.locked);
    _go(SessionStage.unlocked);
  }

  void lock() {
    if (_stage == SessionStage.unlocked) _go(SessionStage.locked);
  }

  void signOut() {
    _teacher = null;
    _go(SessionStage.signedOut);
  }

  void _go(SessionStage next) {
    _stage = next;
    notifyListeners();
  }
}

/// Makes the [AppSession] available to the widget tree.
class SessionScope extends InheritedNotifier<AppSession> {
  const SessionScope({
    super.key,
    required AppSession session,
    required super.child,
  }) : super(notifier: session);

  static AppSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'No SessionScope above this widget.');
    return scope!.notifier!;
  }

  /// Reads the session without rebuilding when it changes.
  static AppSession read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<SessionScope>();
    assert(element != null, 'No SessionScope above this widget.');
    return (element!.widget as SessionScope).notifier!;
  }
}
