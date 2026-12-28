import 'package:flutter/material.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// One part of a coach reply. The coach writes a small, fixed format (coach-message/prompt.ts):
/// a sentence, `## Heading`, `- item`, `- Name | sets × reps | weight` and `> next step`.
sealed class ReplyBlock {
  const ReplyBlock();
}

class ReplyText extends ReplyBlock {
  const ReplyText(this.text);
  final String text;
}

class ReplyNext extends ReplyBlock {
  const ReplyNext(this.text);
  final String text;
}

class ReplySection extends ReplyBlock {
  ReplySection(this.title);
  final String? title;
  final items = <ReplyItem>[];
}

/// [detail] and [value] are empty for a plain line. [number] is set in a numbered list.
class ReplyItem {
  const ReplyItem(this.name, {this.detail = '', this.value = '', this.number});
  final String name, detail, value;
  final String? number;
}

final _heading = RegExp(r'^#{1,6}\s+(.+?)\s*#*$');
final _boldLine = RegExp(r'^\*\*([^*]+?):?\*\*:?$');
final _item = RegExp(r'^(?:[-*•]|(\d{1,2})[.)])\s+(.+)$');

/// Never fails: anything outside the format, and replies from before it, stay readable text.
List<ReplyBlock> parseReply(String content) {
  final blocks = <ReplyBlock>[];
  for (final raw in content.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty || RegExp(r'^(-{3,}|#+|[-*•>])$').hasMatch(line)) continue;
    final heading = _heading.firstMatch(line) ?? _boldLine.firstMatch(line);
    if (heading != null) {
      blocks.add(ReplySection(heading[1]!.replaceAll('**', '')));
      continue;
    }
    if (line.startsWith('>')) {
      blocks.add(ReplyNext(line.substring(1).trim()));
      continue;
    }
    final item = _item.firstMatch(line);
    if (item != null) {
      if (blocks.lastOrNull is! ReplySection) blocks.add(ReplySection(null));
      final parts = [for (final p in item[2]!.split('|')) p.trim()];
      (blocks.last as ReplySection).items.add(ReplyItem(parts.first,
          detail: parts.length > 2 ? parts.sublist(1, parts.length - 1).join(', ') : '',
          value: parts.length > 1 ? parts.last : '',
          number: item[1]));
      continue;
    }
    blocks.add(ReplyText(line));
  }
  return blocks;
}

/// `**bold**` in [text]; a marker still waiting for its end while streaming is hidden.
TextSpan _rich(String text) => TextSpan(children: [
      for (final (i, part) in text.split('**').indexed)
        if (part.isNotEmpty) TextSpan(text: part, style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w700) : null),
    ]);

/// The coach's answer over the full width: text on the page, sections as cards, the next step last.
class CoachReply extends StatelessWidget {
  const CoachReply(this.content, {super.key});
  final String content;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, b) in parseReply(content).indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
            child: switch (b) {
              ReplyText(:final text) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text.rich(_rich(text), style: t.bodyLarge!.copyWith(height: 1.45)),
                ),
              ReplyNext(:final text) => Container(
                  padding: const EdgeInsets.all(16),
                  decoration:
                      BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(CupertinoIcons.arrow_right_circle_fill, size: 22, color: c.tint)),
                    const SizedBox(width: 12),
                    Expanded(child: Text.rich(_rich(text), style: t.titleMedium)),
                  ]),
                ),
              ReplySection() => _Section(b),
            },
          ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.s);
  final ReplySection s;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (s.title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(header: true, child: Text(s.title!, style: t.titleMedium!.copyWith(color: c.tint))),
          ),
        for (final (i, item) in s.items.indexed)
          item.value.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 22,
                      child: item.number != null
                          ? Text(item.number!, style: t.titleMedium!.copyWith(color: c.tint))
                          : Padding(
                              padding: const EdgeInsets.only(top: 9),
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(color: c.tint, shape: BoxShape.circle)),
                              ),
                            ),
                    ),
                    Expanded(child: Text.rich(_rich(item.name), style: t.bodyLarge)),
                  ]),
                )
              : LineRow(
                  first: i == 0,
                  title: item.name.replaceAll('**', ''),
                  subtitle: item.detail.isEmpty ? null : item.detail,
                  trailing: Text(item.value,
                      textAlign: TextAlign.end,
                      style: t.titleMedium!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ),
      ]),
    );
  }
}
