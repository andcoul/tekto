// Help & support chat (FR-054): instant AI answers, hand-off to the Tekto team on request.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/chat.dart';
import '../../../shared/widgets/tek.dart';
import '../data/support_api.dart';

final supportMessagesProvider =
    StreamProvider.autoDispose<List<SupportMessage>>((ref) => ref.watch(supportApiProvider).watch());

class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key});

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _ctrl = TextEditingController();
  final _sent = <SupportMessage>[];
  bool _sending = false;
  bool _waiting = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send({bool human = false}) async {
    final l = AppLocalizations.of(context);
    final text = human && _ctrl.text.trim().isEmpty ? l.supportHumanMessage : _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = await ref.read(supportApiProvider).send(text, wantHuman: human);
      _ctrl.clear();
      setState(() {
        _sent.addAll(r.messages);
        _waiting = r.waitingForAgent;
      });
      ref.invalidate(supportMessagesProvider);
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.supportError)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final live = ref.watch(supportMessagesProvider).value ?? const [];
    final ids = {for (final m in live) m.id};
    final messages = [...live, ..._sent.where((m) => !ids.contains(m.id))]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return Scaffold(
      appBar: AppBar(leading: const TekBack(), title: Text(l.supportTitle)),
      body: SafeArea(
        child: ChatTapArea(
            child: Column(children: [
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.base),
              children: [
                ChatBubble(mine: false, label: l.supportAi, child: Text(l.supportIntro)),
                for (final m in messages)
                  ChatBubble(
                    key: ValueKey(m.id),
                    mine: m.sender == 'user',
                    team: m.sender == 'agent',
                    label: switch (m.sender) {
                      'agent' => l.supportAgent,
                      'ai' => l.supportAi,
                      _ => null,
                    },
                    child: Text(m.body),
                  ),
                if (_waiting)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(l.supportWaiting,
                        style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
          if (!_waiting)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
                child: SmallButton(
                  key: const ValueKey('support-human'),
                  icon: CupertinoIcons.person,
                  label: l.supportHuman,
                  onPressed: _sending ? null : () => _send(human: true),
                ),
              ),
            ),
          ChatComposer(
            controller: _ctrl,
            hint: l.supportHint,
            sendLabel: l.supportSend,
            busy: _sending,
            onSend: _send,
            inputKey: const ValueKey('support-input'),
            sendKey: const ValueKey('support-send'),
          ),
        ])),
      ),
    );
  }
}
