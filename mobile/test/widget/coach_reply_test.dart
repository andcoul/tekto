// T261 — the coach's reply format (FR-016): sections, exercise rows, next step, and plain text.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/ui/widgets/coach_reply.dart';

const planReply = '''
You train 3 days a week: push, pull, then legs.

## Monday: Push
- Bench press | 4 × 6–8 | 40 kg
- Overhead press | 3 × 8–10 | 40 kg

## How hard
- Stop with **2 reps** left in you

> Start each lift with a light warm-up set.''';

void main() {
  test('sections, rows with sets and weight, and the next step', () {
    final b = parseReply(planReply);
    expect(b.map((x) => x.runtimeType), [ReplyText, ReplySection, ReplySection, ReplyNext]);
    final monday = b[1] as ReplySection;
    expect(monday.title, 'Monday: Push');
    expect((monday.items.first.name, monday.items.first.detail, monday.items.first.value),
        ('Bench press', '4 × 6–8', '40 kg'));
    expect((b[2] as ReplySection).items.single.value, isEmpty);
  });

  test('plain replies and other markdown stay readable', () {
    expect((parseReply('Rest 2 minutes.').single as ReplyText).text, 'Rest 2 minutes.');
    final b = parseReply('**Why it is there**\n1. First\n2) Second\n* Third\n---\n### Next');
    expect((b.first as ReplySection).title, 'Why it is there');
    expect((b.first as ReplySection).items.map((i) => i.number), ['1', '2', null]);
    expect((b.last as ReplySection).title, 'Next');
  });

  test('every cut of a streaming reply can be shown', () {
    for (var i = 0; i <= planReply.length; i++) {
      parseReply(planReply.substring(0, i));
    }
  });

  testWidgets('no markup reaches the user, at normal and very large text', (tester) async {
    for (final scale in [1.0, 2.0]) {
      for (final cut in [planReply.length, planReply.indexOf('2 reps') + 3]) {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(size: const Size(320, 640), textScaler: TextScaler.linear(scale)),
            child: Scaffold(
                body:
                    SingleChildScrollView(child: SizedBox(width: 320, child: CoachReply(planReply.substring(0, cut))))),
          ),
        ));
        expect(tester.takeException(), isNull);
        for (final mark in ['**', '##', '|']) {
          expect(find.textContaining(mark), findsNothing, reason: mark);
        }
      }
    }
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('40 kg'), findsNWidgets(2));
  });
}
