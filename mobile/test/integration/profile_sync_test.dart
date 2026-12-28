// The user's profile must exist on the device, or Settings changes are lost and swaps only offer
// bodyweight moves (found on a phone, 2026-12-28).
import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:tekto/features/workout/data/workout_session_repository.dart';
import 'package:tekto/features/workout/ui/session_preview_screen.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/profile_sync_service.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';
import 'package:tekto/shared/widgets/tek.dart';

class _Server implements TektoDioClient {
  bool offline = false;
  final patches = <Object?>[];
  Map<String, dynamic>? row = {
    'id': 'u-1', 'goal': 'muscle', 'level': 'beginner', 'days_per_week': 3, 'session_length_min': 45, //
    'equipment': ['barbell', 'dumbbell'], 'unit': 'kg', 'language': 'en', 'timezone': 'UTC',
    'share_workouts': false, 'health_sync_enabled': false, 'created_at': '2026-12-01T10:00:00Z',
  };

  Never _down(String path) =>
      throw DioException(requestOptions: RequestOptions(path: path), type: DioExceptionType.connectionError);

  @override
  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) async {
    if (offline) _down(path);
    expect(queryParameters?['id'], 'eq.u-1');
    return Response<T>(requestOptions: RequestOptions(path: path), data: [if (row != null) row] as T, statusCode: 200);
  }

  @override
  Future<Response<T>> patch<T>(String path, {Object? data, Map<String, dynamic>? queryParameters}) async {
    if (offline) _down(path);
    patches.add(data);
    return Response<T>(requestOptions: RequestOptions(path: path), statusCode: 204);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late _Server server;
  late StreamController<List<ConnectivityResult>> network;
  late SyncQueue queue;
  late ProfileSyncService profile;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    server = _Server();
    network = StreamController.broadcast(sync: true);
    queue = SyncQueue(db: db, dio: server, connectivityChanges: network.stream);
    profile = ProfileSyncService(db: db, api: server);
  });
  tearDown(() async {
    queue.dispose();
    await network.close();
    await db.close();
  });

  SettingsService settings() => SettingsService(
        db: db,
        queue: queue,
        api: _NoApi(),
        userId: 'u-1',
        applyLocale: (_) {},
        wipeLocalData: () async {},
        pullProfile: () => profile.pull('u-1'),
      );

  test('pull copies the profile; swaps then see the real equipment', () async {
    expect(await profile.pull('u-1'), isTrue);
    final prefs = await WorkoutSessionRepository(db).userPrefs('u-1');
    expect(prefs.equipment, containsAll(['barbell', 'dumbbell']));
  });

  test('a setting changed with no local profile is saved, not lost', () async {
    await settings().setUnit('lb');
    expect((await db.select(db.users).getSingle()).unit, 'lb');
    expect(await db.select(db.syncQueueTable).get(), hasLength(1));
  });

  test('offline with no local profile the change fails loudly and queues nothing', () async {
    server.offline = true;
    await expectLater(settings().setUnit('lb'), throwsStateError);
    expect(await db.select(db.syncQueueTable).get(), isEmpty);
  });

  test('a waiting local change wins over the server value', () async {
    await profile.pull('u-1');
    await settings().setShareWorkouts(true);
    await profile.pull('u-1'); // the server still says false
    expect((await db.select(db.users).getSingle()).shareWorkouts, isTrue);
  });

  test('no server row or no network: false, and nothing written', () async {
    server.row = null;
    expect(await profile.pull('u-1'), isFalse);
    server.offline = true;
    expect(await profile.pull('u-1'), isFalse);
    expect(await db.select(db.users).get(), isEmpty);
  });

  test('while online a change is sent at once; an unreachable server never uses up its tries', () async {
    await profile.pull('u-1');
    server.offline = true;
    network.add([ConnectivityResult.wifi]);
    await settings().setUnit('lb');
    for (var i = 0; i < 4; i++) {
      await queue.flush();
    }
    final waiting = await db.select(db.syncQueueTable).getSingle();
    expect((waiting.status, waiting.retryCount), ('pending', 0));

    server.offline = false;
    await settings().setShareWorkouts(true);
    await queue.flush();
    expect(jsonEncode(server.patches), allOf(contains('"unit":"lb"'), contains('"share_workouts":true')));
    expect(await db.select(db.syncQueueTable).get(), isEmpty);
  });

  test('session names split into a short title and its focus', () {
    expect(splitSessionName('Push — Chest / Shoulders / Triceps'), ('Push', 'Chest, shoulders, triceps'));
    expect(splitSessionName('Full Body A'), ('Full Body A', null));
  });

  testWidgets('a screen opened alone inside the tab shell still has a way back', (tester) async {
    final router = GoRouter(initialLocation: '/plan', routes: [
      GoRoute(path: '/home', builder: (_, __) => const Text('home')),
      ShellRoute(builder: (_, __, child) => child, routes: [
        GoRoute(path: '/plan', builder: (_, __) => Scaffold(appBar: AppBar(leading: const TekBack()))),
      ]),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}

class _NoApi implements SettingsApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
