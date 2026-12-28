// T248 — the user's own changes to one session: kept on the device, queued for the server.
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/features/plan/data/session_editor.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';

import '../helpers/workout_fixtures.dart';

class _Offline implements TektoDioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'offline');
}

ExerciseModel _ex(String slug,
        {List<String> equipment = const ['dumbbell'],
        List<String> muscles = const ['chest'],
        String? video = 'v',
        List<String> contra = const []}) =>
    ExerciseModel(
      slug: slug,
      nameEn: slug,
      nameFr: slug,
      equipment: equipment,
      musclePrimary: muscles,
      muscleSecondary: const [],
      cuesEn: const [],
      cuesFr: const [],
      commonMistakesEn: const [],
      commonMistakesFr: const [],
      videoFrontUrl: video,
      contraindications: contra,
      formCheckSupported: false,
    );

void main() {
  late AppDatabase db;
  late SyncQueue queue;
  late SessionEditor editor;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = SyncQueue(db: db, dio: _Offline(), connectivityChanges: const Stream<List<ConnectivityResult>>.empty());
    editor = SessionEditor(db: db, queue: queue);
    await seedWorkoutFixture(db);
  });
  tearDown(() async {
    queue.dispose();
    await db.close();
  });

  Future<List<PlanExercise>> slots() async =>
      (await db.select(db.planExercises).get()).where((p) => p.sessionId == kSessionId).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  Future<List<(String, String, Map<String, dynamic>)>> queued() async => [
        for (final q in await db.select(db.syncQueueTable).get())
          (q.operation, q.tableName_, jsonDecode(q.payload) as Map<String, dynamic>)
      ];

  test('new sets, reps and rest are saved and queued; the session time follows', () async {
    final before = (await db.select(db.sessions).get()).firstWhere((s) => s.id == kSessionId).estimatedMin!;
    await editor.update(kSessionId, 'pe-squat', sets: 4, repsMin: 12, repsMax: 6, restSec: 120);
    final squat = (await slots()).firstWhere((s) => s.id == 'pe-squat');
    expect((squat.sets, squat.repsMin, squat.repsMax, squat.restSec), (4, 12, 12, 120),
        reason: 'max is never below min');
    final q = await queued();
    expect((q.first.$1, q.first.$2), ('update', 'plan_exercises'));
    expect(q.first.$3, {'id': 'pe-squat', 'sets': 4, 'reps_min': 12, 'reps_max': 12, 'rest_sec': 120});
    expect(
        (await db.select(db.sessions).get()).firstWhere((s) => s.id == kSessionId).estimatedMin, greaterThan(before));
    expect(q.last.$2, 'sessions');
  });

  test('an added exercise comes last, and can move earlier', () async {
    await editor.add(kSessionId, 'dumbbell-row');
    expect((await slots()).last.exerciseSlug, 'dumbbell-row');
    final sent = (await queued()).firstWhere((q) => q.$1 == 'insert').$3;
    expect(sent['session_id'], kSessionId);
    expect(sent['reason_en'], 'You added this exercise yourself.', reason: 'every exercise says why (FR-058)');
    expect(sent['reason_fr'], 'Vous avez ajouté cet exercice vous-même.');
    expect((await slots()).last.reasonEn, sent['reason_en']);
    await editor.move(kSessionId, (await slots()).last.id, -1);
    expect((await slots()).map((s) => s.exerciseSlug), ['goblet-squat', 'dumbbell-row', 'push-up']);
    await editor.move(kSessionId, 'pe-squat', -1);
    expect((await slots()).first.id, 'pe-squat', reason: 'the first one stays first');
  });

  test('removing: gone and queued, but never the last exercise of the session', () async {
    expect(await editor.remove(kSessionId, 'pe-squat'), isTrue);
    expect((await slots()).map((s) => s.id), ['pe-pushup']);
    expect((await queued()).any((q) => q.$1 == 'delete' && q.$3['id'] == 'pe-squat'), isTrue);
    expect(await editor.remove(kSessionId, 'pe-pushup'), isFalse);
  });

  test('unsent changes are reported, so a plan refresh does not undo them', () async {
    expect(await queue.flushed(const {'plan_exercises'}), isTrue);
    await db.into(db.syncQueueTable).insert(SyncQueueTableCompanion.insert(
        operation: 'delete', tableName_: 'plan_exercises', payload: '{}')); // no id: dropped when sent
    expect(await queue.flushed(const {'plan_exercises'}), isTrue);
    await editor.add(kSessionId, 'dumbbell-row');
    expect(await queue.flushed(const {'plan_exercises'}), isFalse);
  });

  test('only exercises with a clip, the right equipment and no conflict are offered', () {
    final found = addableExercises([
      _ex('in-session'),
      _ex('z-same-muscle'),
      _ex('a-other-muscle', muscles: ['lats']),
      _ex('no-clip', video: null),
      _ex('needs-barbell', equipment: ['barbell']),
      _ex('bad-shoulder', contra: ['shoulder']),
    ], inSession: {
      'in-session'
    }, equipment: [
      'dumbbell'
    ], limitations: [
      'shoulder'
    ]);
    expect(found.map((e) => e.slug), ['z-same-muscle', 'a-other-muscle']);
  });
}
