import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/tokens.g.dart';
import 'help_bot.dart';
import 'help_topics.dart';

/// Ask Jugnu: questions about using ILM, answered from the manual on the
/// phone (works offline). See [HelpBot].
class HelpChatScreen extends StatefulWidget {
  const HelpChatScreen({super.key});

  @override
  State<HelpChatScreen> createState() => _HelpChatScreenState();
}

sealed class _Message {}

class _Asked extends _Message {
  _Asked(this.text);
  final String text;
}

class _Answer extends _Message {
  _Answer({this.topic, this.related = const [], required this.urdu});

  /// Null: the hello message, or nothing found.
  final HelpTopic? topic;
  final List<HelpTopic> related;
  final bool urdu;
}

class _HelpChatScreenState extends State<HelpChatScreen> {
  static final _bot = HelpBot();
  static final _urduScript = RegExp(r'[؀-ۿ]');

  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _messages.add(
        _Answer(
          urdu: AppStrings.of(context).isUrdu,
          related: [for (final id in helpStarters) _bot.topic(id)],
        ),
      );
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String question) {
    final text = question.trim();
    if (text.isEmpty) return;
    final urdu =
        _urduScript.hasMatch(text) || AppStrings.of(context).isUrdu;
    final found = _bot.ask(text);
    setState(() {
      _messages
        ..add(_Asked(text))
        ..add(
          found.isEmpty
              ? _Answer(
                  urdu: urdu,
                  related: [for (final id in helpStarters) _bot.topic(id)],
                )
              : _Answer(
                  topic: found.first,
                  related: found.skip(1).toList(),
                  urdu: urdu,
                ),
        );
      _input.clear();
    });
    _scrollToEnd();
  }

  void _open(HelpTopic topic, {required bool urdu}) {
    setState(() {
      _messages
        ..add(_Asked(urdu ? topic.titleUr : topic.title))
        ..add(_Answer(topic: topic, urdu: urdu));
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      key: const Key('help-chat'),
      appBar: AppBar(
        title: Text(s.askJugnu),
        leading: const BackButton(key: Key('help-back')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                key: const Key('help-messages'),
                controller: _scroll,
                padding: const EdgeInsets.all(IlmSpace.lg),
                itemCount: _messages.length,
                itemBuilder: (context, i) => switch (_messages[i]) {
                  _Asked(:final text) => _AskedBubble(text: text),
                  final _Answer a => _AnswerBubble(
                    answer: a,
                    first: i == 0,
                    onTopic: (t) => _open(t, urdu: a.urdu),
                  ),
                },
              ),
            ),
            _InputBar(controller: _input, onSend: _ask),
          ],
        ),
      ),
    );
  }
}

class _AskedBubble extends StatelessWidget {
  const _AskedBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(
          bottom: IlmSpace.md,
          left: IlmSpace.xxl,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: IlmSpace.lg,
          vertical: IlmSpace.md,
        ),
        decoration: BoxDecoration(
          color: IlmColors.aubergine,
          borderRadius: BorderRadius.circular(IlmRadius.lg),
        ),
        child: Text(
          text,
          style: const TextStyle(color: IlmColors.white, fontSize: 16),
        ),
      ),
    );
  }
}

class _AnswerBubble extends StatelessWidget {
  const _AnswerBubble({
    required this.answer,
    required this.first,
    required this.onTopic,
  });

  final _Answer answer;
  final bool first;
  final ValueChanged<HelpTopic> onTopic;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final urdu = answer.urdu;
    final topic = answer.topic;
    final intro = topic == null ? (first ? s.helpHello : s.helpNoAnswer) : null;
    return Directionality(
      textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          key: topic == null ? null : Key('help-answer-${topic.id}'),
          margin: const EdgeInsets.only(bottom: IlmSpace.md),
          padding: const EdgeInsets.all(IlmSpace.lg),
          decoration: BoxDecoration(
            color: IlmColors.white,
            borderRadius: BorderRadius.circular(IlmRadius.lg),
            border: Border.all(color: IlmColors.lavender, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (intro != null) Text(intro, style: theme.textTheme.bodyLarge),
              if (topic != null) ...[
                Text(
                  urdu ? topic.titleUr : topic.title,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: IlmSpace.sm),
                Text(
                  urdu ? topic.answerUr : topic.answer,
                  style: theme.textTheme.bodyLarge!.copyWith(height: 1.5),
                ),
              ],
              if (answer.related.isNotEmpty) ...[
                const SizedBox(height: IlmSpace.md),
                if (topic != null)
                  Text(s.helpAlsoSee, style: theme.textTheme.labelLarge),
                const SizedBox(height: IlmSpace.xs),
                Wrap(
                  spacing: IlmSpace.sm,
                  runSpacing: IlmSpace.sm,
                  children: [
                    for (final t in answer.related)
                      ActionChip(
                        key: Key('help-chip-${t.id}'),
                        label: Text(urdu ? t.titleUr : t.title),
                        onPressed: () => onTopic(t),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({required this.controller, required this.onSend});

  final TextEditingController controller;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        IlmSpace.lg,
        IlmSpace.sm,
        IlmSpace.sm,
        IlmSpace.sm,
      ),
      decoration: const BoxDecoration(
        color: IlmColors.white,
        border: Border(top: BorderSide(color: IlmColors.lavender)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('help-input'),
              controller: controller,
              textInputAction: TextInputAction.send,
              onSubmitted: onSend,
              decoration: InputDecoration(
                hintText: s.helpHint,
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            key: const Key('help-send'),
            tooltip: s.helpSend,
            color: IlmColors.aubergine,
            icon: const Icon(Icons.send_rounded),
            onPressed: () => onSend(controller.text),
          ),
        ],
      ),
    );
  }
}
