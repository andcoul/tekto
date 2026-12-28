// T263, T264 — one coach chat a day, New chat, past chats, deletion and the 90-day limit (FR-016).
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/features/coach/domain/coach_provider.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';

class _FakeApi extends TektoDioClient {
  _FakeApi() : super(accessToken: () => null, baseUrl: 'http://localhost', anonKey: 'test');
  final sentTo = <String>[];

  @override
  Future<Stream<SseEvent>> postEventStream(String path, {Object? data}) async {
    sentTo.add((data! as Map)['conversation_id'] as String);
    return Stream.fromIterable([
      const SseEvent('text', {'text': 'Answer'}),
      SseEvent('done', {'message_id': 'srv-${sentTo.length}', 'quota_remaining': null}),
    ]);
  }
}

final _signedIn = NotifierProvider<_User, String?>(_User.new);

class _User extends Notifier<String?> {
  @override
  String? build() => 'user-1';
  void change(String? id) => state = id;
}

void main() {
  late AppDatabase db;
  late _FakeApi api;
  late DateTime now;

  ProviderContainer start() {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      dioClientProvider.overrideWithValue(api),
      syncQueueProvider.overrideWith(
        (ref) => SyncQueue(db: db, dio: api, connectivityChanges: const Stream<List<ConnectivityResult>>.empty()),
      ),
      currentUserIdProvider.overrideWith((ref) => ref.watch(_signedIn)),
      clockProvider.overrideWithValue(() => now),
      entitlementProvider.overrideWith((ref) => Stream.value(const EntitlementState(isPro: true, isTrial: false))),
    ]);
    // Listened to, as the screen does: a stream nobody listens to is paused.
    c.listen(entitlementProvider, (_, __) {});
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    api = _FakeApi();
    now = DateTime(2026, 12, 28, 10);
  });
  tearDown(() => db.close().timeout(const Duration(seconds: 5), onTimeout: () {}));

  Future<void> ask(ProviderContainer c, String question) async {
    await c.read(entitlementProvider.future);
    await c.read(coachControllerProvider.notifier).sendMessage(question);
  }

  CoachController ctrl(ProviderContainer c) => c.read(coachControllerProvider.notifier);
  List<String> shown(ProviderContainer c) => [for (final m in c.read(coachControllerProvider).messages) m.content];
  Future<List<String?>> past(ProviderContainer c) async {
    final sub = c.listen(coachChatsProvider, (_, __) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final list = [for (final chat in sub.read().requireValue) chat.firstQuestion];
    sub.close();
    return list;
  }

  test('same day: closing the app keeps the chat, in order, and the next question continues it', () async {
    final first = start();
    await ctrl(first).open();
    await ask(first, 'One');
    await ask(first, 'Two');

    now = DateTime(2026, 12, 28, 23, 59);
    final again = start();
    await ctrl(again).open();
    expect(shown(again), ['One', 'Answer', 'Two', 'Answer']);
    await ask(again, 'Three');
    expect(api.sentTo.toSet(), hasLength(1));
  });

  test('a new day starts empty and in a new chat; the old one is in the past chats', () async {
    final c = start();
    await ask(c, 'One');
    now = DateTime(2026, 12, 29, 0, 1);
    await ctrl(c).open();
    expect(shown(c), isEmpty);
    await ask(c, 'Two');
    expect(api.sentTo.toSet(), hasLength(2));
    expect(await past(c), ['Two', 'One']);
  });

  test('New chat stays empty when the coach is closed and opened again', () async {
    final c = start();
    await ask(c, 'One');
    ctrl(c).newChat();
    await ctrl(c).open();
    expect(shown(c), isEmpty);
    await ask(c, 'Two');
    await ctrl(c).open();
    expect(shown(c), ['Two', 'Answer']);
    expect(api.sentTo.toSet(), hasLength(2));
  });

  test('a past chat can be reopened and continued', () async {
    final c = start();
    await ask(c, 'One');
    now = DateTime(2026, 12, 30, 9);
    await ctrl(c).open();
    await ctrl(c).openChat(api.sentTo.first);
    expect(shown(c), ['One', 'Answer']);
    await ask(c, 'Two');
    expect(api.sentTo.toSet(), hasLength(1));
    await ctrl(c).open();
    expect(shown(c), ['One', 'Answer', 'Two', 'Answer']);
  });

  test('deleting a chat removes it from the phone and queues the deletion for the server', () async {
    final c = start();
    await ask(c, 'One');
    ctrl(c).newChat();
    await ask(c, 'Two');
    await ctrl(c).deleteChat(api.sentTo.first);
    expect(await past(c), ['Two']);
    expect(shown(c), ['Two', 'Answer']);
    expect(await db.select(db.coachMessages).get(), hasLength(2));

    await ctrl(c).deleteChat(api.sentTo.last);
    expect(shown(c), isEmpty);
    final queued = await db.select(db.syncQueueTable).get();
    expect(queued.map((q) => (q.operation, q.tableName_)), everyElement(('delete', 'coach_conversations')));
    expect(queued.map((q) => q.payload), [for (final id in api.sentTo) contains(id)]);
  });

  test('a chat unused for more than 90 days goes; a younger one stays', () async {
    final c = start();
    await ask(c, 'Old');
    now = now.add(const Duration(days: 1));
    await ctrl(c).open();
    await ask(c, 'Younger');
    now = DateTime(2026, 12, 28, 10).add(const Duration(days: 90, hours: 1));
    await ctrl(c).open();
    expect(await past(c), ['Younger']);
  });

  test('another account never sees the chat', () async {
    final c = start();
    await ask(c, 'One');
    c.read(_signedIn.notifier).change('user-2');
    await ctrl(c).open();
    expect(shown(c), isEmpty);
    expect(await past(c), isEmpty);
  });
}
