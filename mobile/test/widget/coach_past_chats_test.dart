// T263 — New chat and Past chats on the coach (FR-016).
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:drift/drift.dart' show Value;

import 'coach_harness.dart';

Future<void> _chat(AppDatabase db, String id, String question, DateTime at, {int turns = 1}) async {
  await db.into(db.coachConversations).insert(CoachConversationsCompanion.insert(id: id, userId: 'user-1'));
  for (var i = 0; i < turns; i++) {
    for (final (role, text) in [('user', i == 0 ? question : '$question $i'), ('assistant', 'Reply $i to $question')]) {
      await db.into(db.coachMessages).insert(CoachMessagesCompanion.insert(
          id: '$id-$i-$role', conversationId: id, role: role, content: text, createdAt: Value(at)));
    }
  }
}

void main() {
  final now = DateTime.now();
  final before = DateTime(now.year, now.month, now.day - 1, 12);

  testWidgets('reopens today\'s long chat at its last reply; New chat clears it', (tester) async {
    final h = CoachHarness();
    await _chat(h.db, 'today', 'Rest time?', now, turns: 15);
    await h.pump(tester, pro: true);
    expect(find.textContaining('Reply 14', findRichText: true), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.square_pencil));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reply', findRichText: true), findsNothing);
    expect(find.text('Explain my plan'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('lists past chats by day, reopens and deletes them (text x$scale)', (tester) async {
      tester.view.physicalSize = const Size(375 * 3, 812 * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final h = CoachHarness();
      await _chat(h.db, 'a', 'Why squats?', before);
      await _chat(h.db, 'b', 'Rest time?', now);
      await h.pump(tester, pro: true);

      await tester.tap(find.byIcon(CupertinoIcons.clock));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);

      await tester.tap(find.text('Why squats?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Reply 0 to Why squats?', findRichText: true), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.clock));
      await tester.pumpAndSettle();
      final delete =
          find.descendant(of: find.byKey(const ValueKey('chat-a')), matching: find.byIcon(CupertinoIcons.trash));
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(delete, findsOneWidget);

      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete chat'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-a')), findsNothing);
      expect(find.byKey(const ValueKey('chat-b')), findsOneWidget);
      // The list's database stream ends with a zero-length timer.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('says when there are no past chats', (tester) async {
    await CoachHarness().pump(tester);
    await tester.tap(find.byIcon(CupertinoIcons.clock));
    await tester.pumpAndSettle();
    expect(find.text('No past chats yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
