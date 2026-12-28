import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'tek.dart';

/// One chat message. The user's own sits on the right in the main colour; the team's is green-tinted.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.mine, required this.child, this.label, this.team = false});
  final bool mine, team;
  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = mine ? c.on : c.text;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? c.tint : (team ? c.goodSoft : c.group),
          borderRadius: BorderRadius.circular(22),
        ),
        child: DefaultTextStyle.merge(
          style: context.t.bodyLarge!.copyWith(color: fg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (label != null)
              Text(label!, style: context.t.labelMedium!.copyWith(color: mine ? c.on : (team ? c.good : c.text2))),
            child,
          ]),
        ),
      ),
    );
  }
}

/// The message field with its round send button.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.hint,
    required this.sendLabel,
    required this.onSend,
    this.busy = false,
    this.inputKey,
    this.sendKey,
    this.enabled = true,
  });
  final TextEditingController controller;
  final String hint, sendLabel;
  final VoidCallback? onSend;
  final bool busy, enabled;
  final Key? inputKey, sendKey;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              key: inputKey,
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: hint, counterText: ''),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: sendKey,
            tooltip: sendLabel,
            onPressed: busy ? null : onSend,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(50),
              backgroundColor: context.c.tint,
              foregroundColor: context.c.on,
              disabledBackgroundColor: context.c.fill,
            ),
            icon: busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(CupertinoIcons.arrow_up, size: 22),
          ),
        ]),
      );
}

/// A tap anywhere in the chat closes the keyboard. Buttons and links inside keep their own taps.
class ChatTapArea extends StatelessWidget {
  const ChatTapArea({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      );
}
