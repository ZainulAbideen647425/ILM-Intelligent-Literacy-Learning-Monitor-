// HELP-01..06: Jugnu Help, answers from the user manual on the phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_mobile/features/help/help_bot.dart';
import 'package:ilm_mobile/features/help/help_chat_screen.dart';
import 'package:ilm_mobile/features/help/help_topics.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  final bot = HelpBot();

  String? best(String question) {
    final found = bot.ask(question);
    return found.isEmpty ? null : found.first.id;
  }

  test('HELP-01 every topic is complete, in English and Urdu', () {
    final ids = <String>{};
    for (final t in helpTopics) {
      expect(ids.add(t.id), isTrue, reason: 'duplicate id ${t.id}');
      for (final text in [t.title, t.titleUr, t.answer, t.answerUr]) {
        expect(text.trim(), isNotEmpty, reason: t.id);
      }
      expect(t.titleUr, matches(RegExp(r'[؀-ۿ]')), reason: t.id);
      expect(t.answerUr, matches(RegExp(r'[؀-ۿ]')), reason: t.id);
    }
    for (final id in helpStarters) {
      expect(ids, contains(id));
    }
  });

  test('HELP-02 English questions find the right manual topic', () {
    expect(best('how do I pause'), 'pause');
    expect(best('server not reaching'), 'server-asleep');
    expect(best('forgot password'), 'forgot-password');
    expect(best('what does watch mean'), 'results');
    expect(best('add new student'), 'add-students');
    expect(best('could not open the class'), 'could-not-open');
    expect(best('noisy room'), 'room-check');
    expect(best('how many steps'), 'tasks');
  });

  test('HELP-03 Roman Urdu and Urdu questions work too', () {
    expect(best('consent kaise lein'), 'consent');
    expect(best('urdu awaz samajh nahi aati'), 'record-voices');
    expect(best('pin bhool gai'), 'remember-me');
    expect(best('mic band kaise'), 'mic-mix');
    expect(best('upload nahi ho raha'), 'uploads');
    expect(best('bacha thak gaya'), 'break');
    expect(best('سیشن کیسے روکیں'), 'pause');
  });

  test('HELP-04 off-topic questions get no made-up answer', () {
    expect(bot.ask('what is the weather'), isEmpty);
    expect(bot.ask('hello'), isEmpty);
    expect(bot.ask('   '), isEmpty);
  });

  testWidgets('HELP-05 ask, read the steps, open a related topic', (
    tester,
  ) async {
    await pumpIlmScreen(tester, const HelpChatScreen());
    expect(find.textContaining('I am Jugnu'), findsOneWidget);

    // Starter chips open a topic straight away.
    await tester.tap(find.byKey(const Key('help-chip-consent')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-answer-consent')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('help-input')),
      'how do I pause',
    );
    await tester.tap(find.byKey(const Key('help-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-answer-pause')), findsOneWidget);
    expect(find.textContaining('Teacher exit'), findsOneWidget);
  });

  testWidgets('HELP-06 an Urdu question gets the Urdu answer, right-to-left', (
    tester,
  ) async {
    await pumpIlmScreen(tester, const HelpChatScreen());
    await tester.enterText(
      find.byKey(const Key('help-input')),
      'سیشن کیسے روکیں',
    );
    await tester.tap(find.byKey(const Key('help-send')));
    await tester.pumpAndSettle();
    final answer = find.byKey(const Key('help-answer-pause'));
    expect(answer, findsOneWidget);
    expect(Directionality.of(tester.element(answer)), TextDirection.rtl);
    expect(find.text('سیشن کیسے روکیں؟'), findsOneWidget);
  });
}
