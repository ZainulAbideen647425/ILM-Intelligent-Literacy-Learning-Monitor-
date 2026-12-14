// SYNC-01..09: school server connection, saved sessions, uploads.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/app.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ilm_mobile/core/models/session_capture.dart';
import 'package:ilm_mobile/core/models/teacher_checklist.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/core/session/teacher_profile.dart';
import 'package:ilm_mobile/core/storage/local_files.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/roster.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/data/server/api_client.dart';
import 'package:ilm_mobile/data/server/sync_service.dart';
import 'package:ilm_mobile/data/session_store.dart';

SessionCapture capture(String childId, {String clientId = ''}) =>
    SessionCapture(
      childId: childId,
      clientId: clientId,
      startedAt: DateTime.utc(2026, 12, 6, 9),
      writing: const [
        WritingSample(
          promptId: 'w-ur-ghar',
          canvasWidth: 320,
          canvasHeight: 240,
          strokes: [
            [
              StrokePoint(x: 1, y: 2, t: 0),
              StrokePoint(x: 3, y: 4, t: 16, p: 0.5),
            ],
          ],
        ),
      ],
      readings: const [
        ReadingSample(promptId: 'pa-ur-1', audioPath: '/tmp/a1.wav', item: 1),
        ReadingSample(promptId: 'ran-1', audioPath: '/tmp/ran.wav'),
      ],
      checklist: const TeacherChecklist({
        ChecklistQuestion.vision: ChecklistAnswer.no,
      }),
      roomNoiseDb: -48.24,
    );

/// A tiny school server: one class with two children.
class FakeServer {
  FakeServer({this.sessionStatus = 202});

  int sessionStatus;
  bool down = false;

  /// A new teacher the admin has not given a class yet.
  bool noClasses = false;

  /// The hosting answers for the server while it starts: this status
  /// (e.g. 503) with a web page, not JSON. Null: the server answers.
  int? hostingStatus;

  /// A sleeping free server answers its first request late.
  Duration loginDelay = Duration.zero;
  final uploads = <http.Request>[];
  final children = <Map<String, Object?>>[
    {
      'id': 'chd_1',
      'display_name': 'Noor Fatima',
      'signal': 'not_yet',
      'has_consent': true,
      'has_pending_session': false,
      'sessions_count': 0,
      'writing_hand': 'right',
      'parent_consent': true,
      'child_assent': true,
      'consent_record': null,
    },
  ];
  final posted = <Map<String, Object?>>[];

  late final client = MockClient((request) async {
    if (down) throw http.ClientException('no route to host');
    if (hostingStatus case final status?) {
      return http.Response('<html>Service waking up</html>', status);
    }
    final path = request.url.path.replaceFirst('/api/v1/', '');
    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
    if (path == 'auth/login') {
      if (loginDelay > Duration.zero) await Future<void>.delayed(loginDelay);
      final body = jsonDecode(request.body) as Map;
      return body['password'] == 'classroom1'
          ? json({'token': 'tok123', 'name': 'Saima Rehman', 'role': 'teacher'})
          : json({'detail': 'Email or password is not right.'}, 400);
    }
    if (request.headers['Authorization'] != 'Token tok123') {
      return json({'detail': 'Not signed in'}, 401);
    }
    if (path == 'classes') {
      if (noClasses) return json(<Object>[]);
      return json([
        {'id': 'cls_a', 'name': 'Class 2-A', 'grade': 2, 'children_count': 1},
      ]);
    }
    if (path == 'classes/cls_a') {
      return json({
        'id': 'cls_a',
        'name': 'Class 2-A',
        'name_ur': 'جماعت دوم الف',
        'grade': 2,
        'saved_offline_count': 0,
        'children': children,
      });
    }
    if (path == 'classes/cls_a/children') {
      final body = (jsonDecode(request.body) as Map).cast<String, Object?>();
      posted.add(body);
      children.add({
        ...children.first,
        'id': 'chd_${children.length + 1}',
        'display_name': body['display_name'],
      });
      return json(children.last, 201);
    }
    if (path == 'sessions') {
      uploads.add(request);
      return sessionStatus == 409
          ? json({
              'detail':
                  'Parent consent and the child\'s agreement are needed first.',
            }, 409)
          : json({'session_id': 'u-1'}, sessionStatus);
    }
    return json({'detail': 'Not found'}, 404);
  });
}

AppSession sessionFor(FakeServer server, {InMemoryPinStore? secure}) =>
    AppSession(
      auth: const MockAuthRepository(),
      pins: PinService(InMemoryPinStore()),
      screening: InMemoryScreeningRepository(const []),
      secureStore: secure ?? InMemoryPinStore(),
      httpClient: server.client,
      roster: Roster(InMemoryPinStore()),
    );

void main() {
  test(
    'SYNC-00 built-in school server: used until the teacher changes it',
    () async {
      final settings = ServerSettings(
        InMemoryPinStore(),
        builtIn: 'https://ilm-dashboard.onrender.com',
      );
      expect(await settings.url(), 'https://ilm-dashboard.onrender.com');
      await settings.setUrl('http://192.168.1.5:8000');
      expect(await settings.url(), 'http://192.168.1.5:8000');
      // Clearing means "no server" (practice mode), not the built-in one.
      await settings.setUrl(null);
      expect(await settings.url(), isNull);
      // Tests and local builds have no built-in server.
      expect(await ServerSettings(InMemoryPinStore()).url(), isNull);
    },
  );

  test('SYNC-01 server addresses: LAN http, internet https only', () {
    expect(
      ServerSettings.normalise('192.168.1.5:8000'),
      'http://192.168.1.5:8000',
    );
    expect(
      ServerSettings.normalise(' http://10.0.0.7:8000/ '),
      'http://10.0.0.7:8000',
    );
    expect(
      ServerSettings.normalise('https://ilm.school.pk'),
      'https://ilm.school.pk',
    );
    expect(
      ServerSettings.normalise('ilm.school.pk'),
      isNull,
      reason: 'http on the internet',
    );
    expect(ServerSettings.normalise('http://8.8.8.8'), isNull);
    expect(ServerSettings.normalise(''), isNull);
    expect(ServerSettings.isLocalHost('172.20.1.1'), isTrue);
    expect(ServerSettings.isLocalHost('172.40.1.1'), isFalse);
  });

  test(
    'SYNC-02 sign in to the server: token, name, classes, first class',
    () async {
      final server = FakeServer();
      final session = sessionFor(server);
      expect(await session.setServer('192.168.1.5:8000'), isNull);
      expect(
        await session.signIn('Saima@School.pk', 'wrong'),
        'serverWrongLogin',
      );
      expect(session.connected, isFalse);
      expect(await session.signIn('saima@school.pk', 'classroom1'), isNull);
      expect(session.connected, isTrue);
      expect(session.teacher!.name, 'Saima Rehman');
      expect(session.classId, 'cls_a');
      expect(session.roster.classes.single.name, 'Class 2-A');
      expect(session.roster.classes.single.nameUr, 'جماعت دوم الف');
      final room = await session.screening.getClass('cls_a');
      expect(room.children.single.displayName, 'Noor Fatima');
      expect(
        await session.signUp('X', 'x@school.pk', 'classroom1'),
        'serverNoSignUp',
      );
      session.dispose();
    },
  );

  test(
    'SYNC-03 without Wi-Fi the last teacher can carry on from the copy',
    () async {
      final server = FakeServer();
      final secure = InMemoryPinStore();
      final first = sessionFor(server, secure: secure);
      await first.setServer('192.168.1.5:8000');
      await first.signIn('saima@school.pk', 'classroom1');
      first.dispose();

      server.down = true;
      final later = sessionFor(server, secure: secure);
      expect(
        await later.signIn('other@school.pk', 'classroom1'),
        'serverOffline',
      );
      expect(await later.signIn('saima@school.pk', 'anything'), isNull);
      expect(later.connected, isTrue);
      expect(later.roster.classes.single.id, 'cls_a', reason: 'cached classes');
      final room = await later.screening.getClass('cls_a');
      expect(room.children, hasLength(1), reason: 'cached register');
      later.dispose();
    },
  );

  for (final status in [503, 200]) {
    test(
      'SYNC-12 hosting page ($status, not JSON): class opens from the copy',
      () async {
        final server = FakeServer();
        final session = sessionFor(server);
        await session.setServer('192.168.1.5:8000');
        await session.signIn('saima@school.pk', 'classroom1');
        server.hostingStatus = status;
        final room = await session.screening.getClass('cls_a');
        expect(room.children, isNotEmpty, reason: 'cached register');
        // Like no connection: uploads wait, nobody is signed out.
        expect(await session.sync.syncNow(), isNot(SyncOutcome.signInNeeded));
        session.dispose();
      },
    );
  }

  test('SYNC-04 saved and paused sessions survive closing the app', () async {
    final files = MemoryFiles();
    final store = SessionStore(files);
    final kept = await store.add('cls_a', capture('chd_1'));
    expect(kept.clientId, hasLength(32));
    await store.pause(
      SessionProgress(
        childId: 'chd_2',
        promptIds: const ['w-ur-ghar', 'pa-ur-1'],
        step: 1,
        startedAt: DateTime.utc(2026, 12, 6),
        writing: const [],
        readings: const [],
      ),
    );
    final reopened = SessionStore(files);
    await reopened.load();
    expect(reopened.waiting.single.capture.clientId, kept.clientId);
    expect(reopened.waiting.single.capture.readings.first.item, 1);
    expect(reopened.waiting.single.capture.roomNoiseDb, closeTo(-48.2, 0.01));
    expect(
      reopened.waiting.single.capture.checklist![ChecklistQuestion.vision],
      ChecklistAnswer.no,
    );
    expect(reopened.paused['chd_2']!.step, 1);
  });

  test(
    'SYNC-05 upload: sent sessions leave the phone with their audio',
    () async {
      final server = FakeServer();
      final files = MemoryFiles();
      final store = SessionStore(files);
      await store.add('cls_a', capture('chd_1'));
      final sync = SyncService(
        store,
        () => ApiClient(
          'http://192.168.1.5:8000',
          token: 'tok123',
          client: server.client,
        ),
      );
      expect(await sync.syncNow(), SyncOutcome.done);
      expect(sync.lastUploaded, 1);
      expect(store.saved, isEmpty);
      expect(files.removed, ['/tmp/a1.wav', '/tmp/ran.wav']);
      final body = utf8.decode(server.uploads.single.bodyBytes);
      expect(body, contains('name="session"'));
      expect(body, contains('"client_id"'));
      expect(body, contains('"w-ur-ghar"'));
    },
  );

  test(
    'SYNC-06 no Wi-Fi: sessions wait; refused ones are kept with the reason',
    () async {
      final server = FakeServer()..down = true;
      final store = SessionStore(MemoryFiles());
      await store.add('cls_a', capture('chd_1'));
      final sync = SyncService(
        store,
        () => ApiClient(
          'http://192.168.1.5:8000',
          token: 'tok123',
          client: server.client,
        ),
      );
      expect(await sync.syncNow(), SyncOutcome.offline);
      expect(store.waiting, hasLength(1));

      server
        ..down = false
        ..sessionStatus = 409;
      expect(await sync.syncNow(), SyncOutcome.done);
      expect(store.waiting, isEmpty);
      expect(store.saved.single.state, UploadState.refused);
      expect(store.saved.single.message, contains('consent'));
    },
  );

  test('SYNC-07 a retried upload is sent with the same client id', () async {
    final server = FakeServer(sessionStatus: 200);
    final store = SessionStore(MemoryFiles());
    await store.add('cls_a', capture('chd_1', clientId: 'abc'));
    final sync = SyncService(
      store,
      () => ApiClient(
        'http://192.168.1.5:8000',
        token: 'tok123',
        client: server.client,
      ),
    );
    await sync.syncNow();
    expect(
      utf8.decode(server.uploads.single.bodyBytes),
      contains('"client_id":"abc"'),
    );
    expect(store.saved, isEmpty, reason: '200 = the server already had it');
  });

  test('SYNC-08 an expired sign-in stops uploading', () async {
    final server = FakeServer();
    final store = SessionStore(MemoryFiles());
    await store.add('cls_a', capture('chd_1'));
    final sync = SyncService(
      store,
      () => ApiClient(
        'http://192.168.1.5:8000',
        token: 'old',
        client: server.client,
      ),
    );
    expect(await sync.syncNow(), SyncOutcome.signInNeeded);
    expect(store.waiting, hasLength(1));
  });

  test('SYNC-09 adding a child in the app adds it on the server', () async {
    final server = FakeServer();
    final session = sessionFor(server);
    await session.setServer('192.168.1.5:8000');
    await session.signIn('saima@school.pk', 'classroom1');
    await session.roster.addStudent(
      'cls_a',
      name: '  Ali   Raza ',
      hand: WritingHand.left,
      parentConsent: true,
      childAssent: true,
    );
    expect(server.posted.single, {
      'display_name': 'Ali Raza',
      'writing_hand': 'left',
      'parent_consent': true,
      'child_assent': true,
    });
    expect(session.roster.classById('cls_a')!.students.map((s) => s.name), [
      'Noor Fatima',
      'Ali Raza',
    ]);
    session.dispose();
  });

  testWidgets(
    'SYNC-10 a new teacher without a class sees why, and Try again opens it',
    (tester) async {
      final server = FakeServer()..noClasses = true;
      final session = sessionFor(server);
      await session.setServer('192.168.1.5:8000');
      await session.signIn('saima@school.pk', 'classroom1');
      await session.createPin('1234');
      await tester.pumpWidget(IlmApp(session: session));
      await tester.pumpAndSettle();

      // No endless spinner: the teacher is told what to ask the admin.
      expect(find.byKey(const Key('register-load-problem')), findsOneWidget);
      expect(find.text('No class yet'), findsOneWidget);

      // The admin assigns the class on the dashboard; Try again opens it.
      server.noClasses = false;
      await tester.tap(find.byKey(const Key('register-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('register-load-problem')), findsNothing);
      expect(session.classId, 'cls_a');
      expect(find.text('Noor Fatima'), findsOneWidget);
      session.dispose();
    },
  );

  testWidgets(
    'SYNC-11 a sleeping server: sign-in waits and says it is waking up',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final server = FakeServer()..loginDelay = const Duration(seconds: 45);
      final session = sessionFor(server);
      await session.setServer('192.168.1.5:8000');
      await tester.pumpWidget(IlmApp(session: session));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('go-log-in')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('email-field')),
        'saima@school.pk',
      );
      await tester.enterText(
        find.byKey(const Key('password-field')),
        'classroom1',
      );
      await tester.ensureVisible(find.byKey(const Key('sign-in-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sign-in-button')));
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const Key('server-waking')), findsOneWidget);
      // Longer than the normal 20 s limit, still signs in.
      await tester.pump(const Duration(seconds: 41));
      await tester.pumpAndSettle();
      expect(session.connected, isTrue);
      expect(find.byKey(const Key('server-waking')), findsNothing);
      session.dispose();
    },
  );

  group('REMEMBER', () {
    // One phone: the stores outlive the app (a new AppSession = app restart).
    late InMemoryPinStore secure, pinStore, profileStore;
    late FakeServer server;

    setUp(() {
      secure = InMemoryPinStore();
      pinStore = InMemoryPinStore();
      profileStore = InMemoryPinStore();
      server = FakeServer();
    });

    AppSession phone() => AppSession(
      auth: const MockAuthRepository(),
      pins: PinService(pinStore),
      profiles: TeacherProfiles(profileStore),
      screening: InMemoryScreeningRepository(const []),
      secureStore: secure,
      httpClient: server.client,
      roster: Roster(InMemoryPinStore()),
    );

    Future<void> firstSignIn({bool remember = true}) async {
      final session = phone();
      await session.setServer('192.168.1.5:8000');
      await session.signIn('saima@school.pk', 'classroom1', remember: remember);
      await session.createPin('1234');
      session.dispose();
    }

    test(
      'REMEMBER-01 next start opens at the PIN, signed in, offline too',
      () async {
        await firstSignIn();
        server.down = true; // no internet at the next start
        final session = phone();
        await session.restore();
        expect(session.stage, SessionStage.locked);
        expect(session.teacher!.email, 'saima@school.pk');
        expect(session.connected, isTrue);
        expect(session.classId, 'cls_a');
        expect(session.roster.classes.single.name, 'Class 2-A');
        session.dispose();
      },
    );

    test(
      'REMEMBER-02 unticked: next start asks for email and password',
      () async {
        await firstSignIn(remember: false);
        final session = phone();
        await session.restore();
        expect(session.stage, SessionStage.signedOut);
        session.dispose();
      },
    );

    test('REMEMBER-03 signing out forgets the phone', () async {
      await firstSignIn();
      final first = phone();
      await first.restore();
      first.signOut();
      await Future<void>.delayed(Duration.zero);
      first.dispose();
      final next = phone();
      await next.restore();
      expect(next.stage, SessionStage.signedOut);
      next.dispose();
    });
  });
}
