import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../../data/auth_repository.dart';
import '../audio/audio_capture.dart';
import '../audio/prompt_speaker.dart';
import '../audio/voice_library.dart';
import '../../data/screening_repository.dart';
import '../security/pin_service.dart';
import '../parents/parent_notice.dart';
import '../platform/external_links.dart';
import '../../data/roster.dart';
import '../../data/server/api_client.dart';
import '../../data/server/api_repository.dart';
import '../../data/server/sync_service.dart';
import '../../data/session_store.dart';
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
    VoiceLibrary? voices,
    String classId = sampleClassId,
    TeacherProfiles? profiles,
    ParentContacts? parents,
    Roster? roster,
    this.openExternal = openInOtherApp,
    SessionStore? store,
    PinStore? secureStore,
    http.Client? httpClient,
  }) : profiles = profiles ?? TeacherProfiles(InMemoryPinStore()),
       parents = parents ?? ParentContacts(InMemoryPinStore()),
       _localRoster = roster ?? Roster(InMemoryPinStore()),
       store = store ?? SessionStore.memory(),
       _secure = secureStore ?? InMemoryPinStore(),
       _httpClient = httpClient,
       _baseScreening = screening,
       _speaker = speaker,
       _voices = voices,
       _classId = classId {
    server = ServerSettings(_secure);
    sync = SyncService(this.store, () => _api);
    // A newly saved session uploads straight away when there is Wi-Fi.
    this.store.addListener(_onStoreChanged);
  }

  final PinStore _secure;
  final http.Client? _httpClient;

  /// School server address and sign-in token (encrypted).
  late final ServerSettings server;

  /// Finished and paused sessions kept on the phone until they upload.
  final SessionStore store;

  /// Sends saved sessions to the school server.
  late final SyncService sync;

  ApiClient? _api;
  ServerRoster? _serverRoster;
  ApiScreeningRepository? _apiScreening;

  /// Signed in to a school server (classes, uploads and results from it).
  bool get connected => _api != null;

  /// The server address in use, when connected.
  String? get serverUrl => _api?.baseUrl;

  int _waitingCount = 0;
  Timer? _syncSoon;

  void _onStoreChanged() {
    final waiting = store.waiting.length;
    if (connected && waiting > _waitingCount) {
      _syncSoon?.cancel();
      _syncSoon = Timer(const Duration(seconds: 2), () => sync.syncNow());
    }
    _waitingCount = waiting;
  }

  @override
  void dispose() {
    _syncSoon?.cancel();
    store.removeListener(_onStoreChanged);
    super.dispose();
  }

  final Roster _localRoster;

  /// The sample class that ships with the demo build.
  static const sampleClassId = 'class-3b';

  /// The teacher's classes and children: from the school server when
  /// connected, otherwise those added on this phone.
  Roster get roster => _serverRoster ?? _localRoster;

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
  late final ScreeningRepository _offlineScreening = RosterAwareRepository(
    _baseScreening,
    _localRoster,
  );

  /// Registers and results: the school server, or the phone's own data.
  ScreeningRepository get screening => _apiScreening ?? _offlineScreening;

  /// Creates a microphone recorder for the reading step (faked in tests).
  final AudioCapture Function() audioCaptureFactory;

  /// Says the dictation words, sound-game questions and repeat-after-me
  /// words.
  late final PromptSpeaker speaker = _speaker ?? DeviceSpeaker(voices: voices);
  final PromptSpeaker? _speaker;

  /// Voices recorded on this phone (Tools -> Record voices).
  late final VoiceLibrary voices = _voices ?? DeviceVoiceLibrary();
  final VoiceLibrary? _voices;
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

  /// Returns null on success or an AppStrings error key. With a school
  /// server set, the server checks the password (or, without Wi-Fi, the
  /// last sign-in of the same teacher on this phone is used).
  ///
  /// With [remember] (the default, "Remember me" on the log-in screen) the
  /// next app start opens at the PIN screen for this teacher, with no email
  /// or password. Signing out forgets it.
  Future<String?> signIn(
    String email,
    String password, {
    bool remember = true,
  }) async {
    final error = await _signIn(email, password);
    if (error == null) {
      if (remember) {
        await _secure.write(_rememberKey, '1');
      } else {
        await _secure.delete(_rememberKey);
      }
    }
    return error;
  }

  static const _rememberKey = 'ilm_remember_me';

  bool _restoring = false;

  /// True while a remembered teacher is being brought back at start.
  bool get restoring => _restoring;

  /// At app start: if the last teacher chose "Remember me", go straight to
  /// the PIN screen for them (classes from this phone's copy first, then
  /// refreshed from the server). Does nothing otherwise.
  Future<void> restore() async {
    if (_stage != SessionStage.signedOut || _teacher != null) return;
    if (await _secure.read(_rememberKey) != '1') return;
    final profile = await profiles.read();
    if (profile == null || !await pins.hasPin()) return;
    _restoring = true;
    notifyListeners();
    try {
      final url = await server.url();
      if (url != null) {
        final token = await server.token();
        final email = await server.tokenEmail();
        if (token == null ||
            email?.toLowerCase() != profile.email.toLowerCase()) {
          return;
        }
        await _connect(url, token, cachedFirst: true);
      }
      _teacher = profile;
      _stage = SessionStage.locked;
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<String?> _signIn(String email, String password) async {
    final url = await server.url();
    if (url == null) return _enter(email, () => auth.signIn(email, password));
    String? serverName;
    final error = await _serverSignIn(
      url,
      email.trim().toLowerCase(),
      password,
      (name) {
        serverName = name;
      },
    );
    if (error != null) return error;
    return _enter(email, () async => null, name: serverName);
  }

  Future<String?> _serverSignIn(
    String url,
    String email,
    String password,
    void Function(String name) onName,
  ) async {
    try {
      final json =
          (await ApiClient(url, client: _httpClient).post('auth/login', {
                'email': email,
                'password': password,
              }, ApiClient.wakeTimeout))!
              as Map;
      await server.saveToken(json['token']! as String, email);
      onName(json['name'] as String? ?? '');
      await _connect(url, json['token']! as String);
      return null;
    } on ApiException catch (e) {
      if (!e.offline) {
        return e.status == 400 ? 'serverWrongLogin' : 'serverProblem';
      }
      // No Wi-Fi: the same teacher who last signed in here may carry on;
      // the PIN protects the phone, and uploads wait for the connection.
      final token = await server.token();
      if (token != null && await server.tokenEmail() == email) {
        await _connect(url, token);
        return null;
      }
      return 'serverOffline';
    }
  }

  /// [cachedFirst]: open with this phone's copy of the classes and refresh
  /// from the server in the background (the server may be asleep).
  Future<void> _connect(
    String url,
    String token, {
    bool cachedFirst = false,
  }) async {
    final api = ApiClient(url, token: token, client: _httpClient);
    _api = api;
    _apiScreening = ApiScreeningRepository(api, _secure);
    final roster = ServerRoster(api, _secure);
    _serverRoster = roster;
    void pickClass() {
      if (roster.classes.isNotEmpty && roster.classById(_classId) == null) {
        _classId = roster.classes.first.id;
        notifyListeners();
      }
    }

    if (cachedFirst && await roster.loadCached()) {
      pickClass();
      unawaited(roster.load().then((_) => pickClass()));
    } else {
      await roster.load();
      pickClass();
    }
    unawaited(sync.syncNow());
  }

  /// Saves (or clears, with null) the school server address. Null on
  /// success, or an AppStrings error key.
  Future<String?> setServer(String? input) async {
    if (input == null || input.trim().isEmpty) {
      await server.setUrl(null);
      return null;
    }
    final url = ServerSettings.normalise(input);
    if (url == null) return 'serverBadAddress';
    if (url != await server.url()) await server.forgetToken();
    await server.setUrl(url);
    return null;
  }

  /// Creates the account, then continues like [signIn] (PIN set-up next).
  /// With a school server, accounts come from the school admin instead.
  Future<String?> signUp(String name, String email, String password) async {
    if (await server.url() != null) return 'serverNoSignUp';
    return _enter(email, () => auth.signUp(name, email, password), name: name);
  }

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
    if (connected) unawaited(sync.syncNow());
  }

  void lock() {
    if (_stage == SessionStage.unlocked) _go(SessionStage.locked);
  }

  void signOut() {
    _teacher = null;
    // Signing out means "not me next time" too.
    unawaited(_secure.delete(_rememberKey));
    // Saved sessions stay on the phone; they upload after the next sign-in.
    _api = null;
    _apiScreening = null;
    _serverRoster = null;
    _classId = sampleClassId;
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
