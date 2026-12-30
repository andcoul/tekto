import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'tek.dart';

/// One chat message. The user's own sits on the right on Steel; an answer is text on the page.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.mine, required this.child, this.label, this.team = false});
  final bool mine, team;

  /// Who answers: the assistant or the team.
  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final style = context.t.bodyLarge!;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (mine ? .68 : .82)),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: mine ? const EdgeInsets.fromLTRB(16, 12, 20, 12) : EdgeInsets.zero,
        decoration: mine ? ShapeDecoration(color: c.fill, shape: const SlantBorder(cut: 10, left: false)) : null,
        child: DefaultTextStyle.merge(
          style: style.copyWith(
              color: c.text, height: mine ? 1.35 : 1.42, fontWeight: mine ? FontWeight.w600 : FontWeight.w400),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (label != null) ...[
              Text(label!,
                  style: context.t.labelLarge!
                      .copyWith(fontWeight: FontWeight.w800, color: team || mine ? c.text : c.text2)),
              const SizedBox(height: 2),
            ],
            child,
          ]),
        ),
      ),
    );
  }
}

/// The message field with its send button, side by side as one slanted bar.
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
  Widget build(BuildContext context) {
    final c = context.c;
    final off = busy || onSend == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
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
            style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w500),
            decoration: InputDecoration(hintText: hint, counterText: ''),
          ),
        ),
        Transform.translate(
          offset: const Offset(-6, 0),
          child: SlantIconButton(
            key: sendKey,
            icon: LookIcons.send,
            label: sendLabel,
            width: 62,
            height: 50,
            cut: AppSizes.slantMd,
            color: off ? c.fill : c.tint,
            iconColor: c.on,
            onPressed: off ? null : onSend,
            child:
                busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.5)) : null,
          ),
        ),
      ]),
    );
  }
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
