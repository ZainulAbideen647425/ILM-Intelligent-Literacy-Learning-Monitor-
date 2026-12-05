// Notify parent: message wording, number checks, consent, WhatsApp/email.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/core/models/models.dart';
import 'package:ilm_mobile/core/parents/parent_notice.dart';
import 'package:ilm_mobile/core/security/pin_service.dart';
import 'package:ilm_mobile/core/session/app_session.dart';
import 'package:ilm_mobile/data/auth_repository.dart';
import 'package:ilm_mobile/data/screening_repository.dart';
import 'package:ilm_mobile/features/register/register_controller.dart';
import 'package:ilm_mobile/features/result/notify_parent_screen.dart';
import 'package:ilm_mobile/features/result/result_screen.dart';

import '../helpers.dart';

/// Shared with `backend/tests/test_parent_notify.py`: both must produce
/// exactly this text so app and dashboard say the same thing.
const sharedEnglish =
    'Assalam-o-Alaikum Mrs Khan. This is Saima Rehman (Class 3-B). '
    "We would like to meet you briefly about Ayesha's reading. "
    'Please visit the school this week, or reply to this message to choose '
    'a time. There is nothing to worry about. Thank you.';

void main() {
  group('message and checks', () {
    test('PARENT-01 English wording matches the dashboard', () {
      expect(
        ParentMessage.body(
          language: 'en',
          parent: 'Mrs Khan',
          child: 'Ayesha',
          teacher: 'Saima Rehman',
          className: 'Class 3-B',
        ),
        sharedEnglish,
      );
    });

    test('PARENT-02 Urdu wording, day and no-name greeting', () {
      final ur = ParentMessage.body(
        language: 'ur',
        parent: '',
        child: 'عائشہ',
        teacher: 'صائمہ',
        className: 'Class 3-B',
        day: 'جمعرات کو',
      );
      expect(ur, startsWith('السلام علیکم۔'));
      expect(ur, contains('جمعرات کو'));
      expect(ur, contains('پریشانی کی کوئی بات نہیں'));
    });

    test('PARENT-03 never shares results, scores or labels', () {
      for (final lang in ['en', 'ur']) {
        final text = ParentMessage.body(
          language: lang,
          parent: 'P',
          child: 'C',
          teacher: 'T',
          className: 'K',
        ).toLowerCase();
        for (final word in [
          'dyslexia',
          'score',
          'risk',
          'diagnos',
          'follow-up',
          'result',
          'ڈسلیکسیا',
          'نتیجہ',
        ]) {
          expect(text, isNot(contains(word)), reason: '$lang: $word');
        }
      }
    });

    test('PARENT-04 Pakistani mobile numbers', () {
      expect(ParentMessage.normaliseMobile('0300 1234567'), '923001234567');
      expect(ParentMessage.normaliseMobile('+92 321-7654321'), '923217654321');
      expect(ParentMessage.normaliseMobile('0092 3001234567'), '923001234567');
      expect(ParentMessage.normaliseMobile('3001234567'), '923001234567');
      expect(ParentMessage.normaliseMobile('042 35761234'), isNull);
      expect(ParentMessage.normaliseMobile('12345'), isNull);
    });

    test('PARENT-05 WhatsApp and email links', () {
      final wa = ParentMessage.whatsapp('923001234567', 'Hi & bye');
      expect(wa.host, 'wa.me');
      expect(wa.path, '/923001234567');
      expect(wa.queryParameters['text'], 'Hi & bye');
      final mail = ParentMessage.email('p@x.pk', "About Ayesha's reading", 'B');
      expect(mail.scheme, 'mailto');
      expect(mail.path, 'p@x.pk');
      expect(mail.toString(), contains('subject=About%20Ayesha'));
      expect(ParentMessage.isEmail('p@x.pk'), isTrue);
      expect(ParentMessage.isEmail('nope'), isFalse);
    });

    test('PARENT-06 contacts are saved and read back', () async {
      final store = ParentContacts(InMemoryPinStore());
      expect(await store.read('c01'), isNull);
      await store.write(
        'c01',
        const ParentContact(
          name: 'Mrs Khan',
          phone: '03001234567',
          language: 'en',
          mayContact: true,
        ),
      );
      final back = await store.read('c01');
      expect(back!.name, 'Mrs Khan');
      expect(back.mayContact, isTrue);
      expect(back.language, 'en');
    });
  });

  group('screens', () {
    final room = MockScreeningRepository.parseClass(
      File('assets/mock/class_3b.json').readAsStringSync(),
    );
    final results = MockScreeningRepository.parseResults(
      File('assets/mock/results_class_3b.json').readAsStringSync(),
    );
    late RegisterController controller;
    late AppSession session;
    late List<Uri> opened;
    var canOpen = true;

    setUp(() async {
      opened = [];
      canOpen = true;
      controller = RegisterController(
        repository: InMemoryScreeningRepository([room], results: results),
        classId: room.id,
      );
      await controller.load();
      session = AppSession(
        auth: const MockAuthRepository(),
        pins: PinService(InMemoryPinStore()),
        screening: MockScreeningRepository(),
        openExternal: (uri) async {
          opened.add(uri);
          return canOpen;
        },
      );
      await session.signUp('Saima Rehman', 'saima@school.pk', 'classroom1');
    });

    Child child(String id) => room.children.firstWhere((c) => c.id == id);

    Future<void> pumpResult(WidgetTester tester, {String id = 'c01'}) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await pumpIlmScreen(
        tester,
        ResultScreen(
          student: child(id),
          classRoom: room,
          result: results[id]!,
          controller: controller,
        ),
        session: session,
      );
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      // Close the keyboard first (as a teacher would) so the focused field
      // does not scroll the page again after we scroll to the button.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('PARENT-07 only children on the referral list get the button', (
      tester,
    ) async {
      await pumpResult(tester);
      expect(find.byKey(const Key('notify-parent')), findsNothing);
      await tapKey(tester, 'add-referral');
      expect(find.byKey(const Key('notify-parent')), findsOneWidget);
    });

    testWidgets('PARENT-08 nothing is sent without consent', (tester) async {
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      expect(find.byType(NotifyParentScreen), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('parent-mobile')),
        '0300 1234567',
      );
      await tapKey(tester, 'send-whatsapp');
      expect(
        find.text('Tick consent first. Without it, do not contact the parent.'),
        findsOneWidget,
      );
      expect(opened, isEmpty);
    });

    testWidgets('PARENT-09 WhatsApp opens with the number and message', (
      tester,
    ) async {
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      await tester.ensureVisible(find.byKey(const Key('message-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('parent-name')), 'Mrs Khan');
      await tester.enterText(
        find.byKey(const Key('parent-mobile')),
        '0300-1234567',
      );
      await tapKey(tester, 'may-contact');
      final message = tester
          .widget<TextField>(find.byKey(const Key('parent-message')))
          .controller!
          .text;
      expect(message, startsWith('Assalam-o-Alaikum Mrs Khan.'));
      expect(message, contains('This is Saima Rehman (${room.name}).'));

      await tapKey(tester, 'send-whatsapp');
      expect(opened, hasLength(1));
      expect(opened.single.host, 'wa.me');
      expect(opened.single.path, '/923001234567');
      expect(opened.single.queryParameters['text'], message);
      // Back on the result screen, with a record of the notice.
      expect(find.byType(NotifyParentScreen), findsNothing);
      expect(find.byKey(const Key('parent-notified')), findsOneWidget);
      expect(find.textContaining('via WhatsApp'), findsOneWidget);
      expect(controller.noticeOf('c01')!.channel, NoticeChannel.whatsapp);
      expect((await session.parents.read('c01'))!.mayContact, isTrue);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('PARENT-10 email checks the address; bad number is caught', (
      tester,
    ) async {
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      await tapKey(tester, 'may-contact');
      await tester.enterText(find.byKey(const Key('parent-mobile')), '12345');
      await tapKey(tester, 'send-whatsapp');
      expect(
        find.text('Enter a Pakistani mobile number, like 0300 1234567.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('parent-email')), 'nope');
      await tapKey(tester, 'send-email');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('parent-email')),
        'parent@mail.pk',
      );
      await tapKey(tester, 'send-email');
      expect(opened.single.scheme, 'mailto');
      expect(controller.noticeOf('c01')!.channel, NoticeChannel.email);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('PARENT-11 tells the teacher when WhatsApp is missing', (
      tester,
    ) async {
      canOpen = false;
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      await tapKey(tester, 'may-contact');
      await tester.enterText(
        find.byKey(const Key('parent-mobile')),
        '03001234567',
      );
      await tapKey(tester, 'send-whatsapp');
      expect(
        find.text('Could not open the app. Is it installed on this phone?'),
        findsOneWidget,
      );
      expect(controller.noticeOf('c01'), isNull);
    });

    testWidgets('PARENT-12 teacher edits stay; Reset rebuilds the message', (
      tester,
    ) async {
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      await tester.enterText(
        find.byKey(const Key('parent-message')),
        'My own words',
      );
      await tester.enterText(find.byKey(const Key('parent-name')), 'Ammi');
      TextEditingController msg() => tester
          .widget<TextField>(find.byKey(const Key('parent-message')))
          .controller!;
      expect(msg().text, 'My own words');
      await tapKey(tester, 'reset-message');
      expect(msg().text, startsWith('السلام علیکم Ammi۔'));
    });

    testWidgets('PARENT-13 notify screen meets accessibility guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpResult(tester);
      await tapKey(tester, 'add-referral');
      await tapKey(tester, 'notify-parent');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
