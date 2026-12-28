import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/models/exercise_model.dart';
import '../../../shared/services/local_db/database.dart';
import '../../../shared/services/sync/sync_queue.dart';

/// Library exercises that may be added to a session: the same rules as a swap (a filmed clip,
/// Constitution IV; equipment at hand; nothing the user must be careful with), not in it already.
/// Those that share a muscle with the session come first.
List<ExerciseModel> addableExercises(
  List<ExerciseModel> library, {
  required Set<String> inSession,
  required List<String> equipment,
  required List<String> limitations,
}) {
  final available = {...equipment, 'bodyweight'};
  final muscles = {
    for (final e in library)
      if (inSession.contains(e.slug)) ...e.musclePrimary
  };
  int shared(ExerciseModel e) => e.musclePrimary.where(muscles.contains).length;
  return library
      .where((e) =>
          !inSession.contains(e.slug) &&
          e.videoFrontUrl != null &&
          e.equipment.every(available.contains) &&
          !e.contraindications.any(limitations.contains))
      .toList()
    ..sort((a, b) {
      final byShared = shared(b).compareTo(shared(a));
      return byShared != 0 ? byShared : a.nameEn.compareTo(b.nameEn);
    });
}

/// The user's own changes to one session: sets, reps, rest, order, added and removed exercises.
/// Saved on the device first and synced later, so they work in a gym without signal (Constitution I).
class SessionEditor {
  SessionEditor({required AppDatabase db, required SyncQueue queue})
      : _db = db,
        _queue = queue;
  final AppDatabase _db;
  final SyncQueue _queue;

  static const maxSets = 10, maxReps = 50, maxRestSec = 300;

  /// Why an added exercise is in the plan (FR-058), in the words of `SWAPPED_REASON` on the server.
  static const addedReasonEn = 'You added this exercise yourself.';
  static const addedReasonFr = 'Vous avez ajouté cet exercice vous-même.';

  Future<List<PlanExercise>> _slots(String sessionId) => (_db.select(_db.planExercises)
        ..where((p) => p.sessionId.equals(sessionId))
        ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
      .get();

  Future<void> update(String sessionId, String id,
          {required int sets, required int repsMin, required int repsMax, required int restSec}) =>
      _edit(sessionId, () async {
        final s = sets.clamp(1, maxSets), lo = repsMin.clamp(1, maxReps), rest = restSec.clamp(0, maxRestSec);
        final hi = repsMax.clamp(lo, maxReps);
        await (_db.update(_db.planExercises)..where((p) => p.id.equals(id))).write(
            PlanExercisesCompanion(sets: Value(s), repsMin: Value(lo), repsMax: Value(hi), restSec: Value(rest)));
        await _queue.enqueue(
            operation: 'update',
            tableName: 'plan_exercises',
            payload: {'id': id, 'sets': s, 'reps_min': lo, 'reps_max': hi, 'rest_sec': rest});
      });

  Future<void> add(String sessionId, String slug) => _edit(sessionId, () async {
        final slots = await _slots(sessionId);
        final id = const Uuid().v4(), order = slots.isEmpty ? 0 : slots.last.sortOrder + 1;
        await _db.into(_db.planExercises).insert(PlanExercisesCompanion.insert(
            id: id,
            sessionId: sessionId,
            exerciseSlug: slug,
            sortOrder: Value(order),
            sets: 3,
            repsMin: 8,
            repsMax: 12,
            reasonEn: const Value(addedReasonEn),
            reasonFr: const Value(addedReasonFr)));
        await _queue.enqueue(operation: 'insert', tableName: 'plan_exercises', payload: {
          'id': id,
          'session_id': sessionId,
          'exercise_slug': slug,
          'sort_order': order,
          'sets': 3,
          'reps_min': 8,
          'reps_max': 12,
          'rest_sec': 90,
          'reason_en': addedReasonEn,
          'reason_fr': addedReasonFr,
        });
      });

  /// False when it has to stay: the last exercise, or one with sets already logged.
  Future<bool> remove(String sessionId, String id) async {
    final logged = await (_db.select(_db.setLogs)
          ..where((s) => s.planExerciseId.equals(id))
          ..limit(1))
        .get();
    if (logged.isNotEmpty || (await _slots(sessionId)).length < 2) return false;
    await _edit(sessionId, () async {
      await (_db.delete(_db.planExercises)..where((p) => p.id.equals(id))).go();
      await _queue.enqueue(operation: 'delete', tableName: 'plan_exercises', payload: {'id': id});
    });
    return true;
  }

  /// Moves an exercise one place earlier (-1) or later (1).
  Future<void> move(String sessionId, String id, int by) => _edit(sessionId, () async {
        final slots = await _slots(sessionId);
        final from = slots.indexWhere((s) => s.id == id), to = from + by;
        if (from < 0 || to < 0 || to >= slots.length) return;
        slots.insert(to, slots.removeAt(from));
        for (final (i, s) in slots.indexed) {
          if (s.sortOrder == i) continue;
          await (_db.update(_db.planExercises)..where((p) => p.id.equals(s.id)))
              .write(PlanExercisesCompanion(sortOrder: Value(i)));
          await _queue
              .enqueue(operation: 'update', tableName: 'plan_exercises', payload: {'id': s.id, 'sort_order': i});
        }
      });

  /// Runs [change] and scales the session's estimated time with the work it now holds.
  Future<void> _edit(String sessionId, Future<void> Function() change) => _db.transaction(() async {
        int work(List<PlanExercise> slots) => slots.fold(0, (sum, s) => sum + s.sets * (45 + s.restSec));
        final before = work(await _slots(sessionId));
        await change();
        final after = work(await _slots(sessionId));
        final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(sessionId))).getSingleOrNull();
        final min = session?.estimatedMin;
        if (min == null || before == 0 || after == before) return;
        final now = (min * after / before).round().clamp(5, 240);
        await (_db.update(_db.sessions)..where((s) => s.id.equals(sessionId)))
            .write(SessionsCompanion(estimatedMin: Value(now)));
        await _queue
            .enqueue(operation: 'update', tableName: 'sessions', payload: {'id': sessionId, 'estimated_min': now});
      });
}
