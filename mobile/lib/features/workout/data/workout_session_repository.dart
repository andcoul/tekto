import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../shared/models/muscle_groups.dart';
import '../../../shared/models/plan_model.dart';
import '../../../shared/services/local_db/database.dart';
import '../../plan/domain/adaptation_provider.dart';
import '../domain/live_session.dart';

/// Reads everything a workout needs from the device database — never the network
/// (Constitution I: the active plan and its exercise text are on-device before the
/// first workout).
class WorkoutSessionRepository {
  WorkoutSessionRepository(this._db);

  final AppDatabase _db;

  /// Today's session for [plan]: the session of the plan's current week whose
  /// `day_of_week` (1 = Monday … 7 = Sunday) is [weekday].
  Future<TodayStatus> today({required String planId, required int currentWeek, required int weekday}) async {
    final row = await (_db.select(_db.sessions)
          ..where((s) => s.planId.equals(planId) & s.weekNumber.equals(currentWeek) & s.dayOfWeek.equals(weekday)))
        .getSingleOrNull();
    if (row == null) return const RestDay();
    final slots = await (_db.select(_db.planExercises)
          ..where((p) => p.sessionId.equals(row.id))
          ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
        .get();
    return TrainingDay(
      sessionId: row.id,
      nameEn: row.nameEn,
      nameFr: row.nameFr,
      muscleGroups: _strings(row.muscleGroups),
      estimatedMin: row.estimatedMin,
      exerciseSlugs: [for (final s in slots) s.exerciseSlug],
    );
  }

  Future<LiveSession> loadSession(String sessionId) async {
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(sessionId))).getSingle();
    final slots = await (_db.select(_db.planExercises)
          ..where((p) => p.sessionId.equals(sessionId))
          ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
        .get();
    final slugs = slots.map((s) => s.exerciseSlug).toSet();
    final exercises = {
      for (final e in await (_db.select(_db.exercises)..where((e) => e.slug.isIn(slugs))).get()) e.slug: e,
    };
    final downloads = {
      for (final d in await (_db.select(_db.exerciseVideoDownloads)..where((d) => d.exerciseSlug.isIn(slugs))).get())
        d.exerciseSlug: d,
    };
    final history = await _history(session.planId, slugs);
    final lighterWeek = phaseAt(history.phases, session.weekNumber)?.key == 'deload';

    return LiveSession(
      sessionId: session.id,
      nameEn: session.nameEn,
      nameFr: session.nameFr,
      estimatedMin: session.estimatedMin,
      dayOfWeek: session.dayOfWeek,
      exercises: [
        for (final slot in slots)
          _liveExercise(slot, exercises[slot.exerciseSlug], downloads[slot.exerciseSlug],
              last: history.last[slot.exerciseSlug], lighterWeek: lighterWeek, change: history.changes[slot.id]),
      ],
    );
  }

  /// Per exercise slug, the last set logged in a finished workout (FR-009, FR-060). `adapted` is
  /// true when the plan was adapted after that workout's week: the plan's value is then newer
  /// (FR-026). Free plans are never adapted, so they always follow history.
  Future<_History> _history(String planId, Set<String> slugs) async {
    if (slugs.isEmpty) return const _History();
    final rows = await (_db.select(_db.setLogs).join([
      innerJoin(_db.planExercises, _db.planExercises.id.equalsExp(_db.setLogs.planExerciseId)),
      innerJoin(_db.workoutLogs, _db.workoutLogs.id.equalsExp(_db.setLogs.workoutLogId)),
      innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.workoutLogs.sessionId)),
    ])
          ..where(_db.planExercises.exerciseSlug.isIn(slugs) & _db.workoutLogs.finishedAt.isNotNull())
          ..orderBy([OrderingTerm.desc(_db.setLogs.loggedAt)]))
        .get();

    final plan = await (_db.select(_db.plans)..where((p) => p.id.equals(planId))).getSingleOrNull();
    final log = plan == null ? const [] : _list(plan.adaptationLog);
    final adaptedWeeks = {
      for (final e in log)
        if (e is Map && e['week'] is int) e['week'] as int,
    };
    final phases = [
      for (final p in plan == null ? const [] : _list(plan.phases))
        if (p is Map) PlanPhase.fromJson(Map<String, dynamic>.from(p)),
    ];
    final changes = {
      for (final e in log)
        if (AdaptationSummary.tryParse(e) case final summary?)
          for (final c in summary.changes)
            if (c.isWeight) c.planExerciseId: c,
    };

    final last = <String, ({LastSet set, bool adapted, bool lighter})>{};
    for (final r in rows) {
      final slug = r.readTable(_db.planExercises).exerciseSlug;
      if (last.containsKey(slug)) continue; // newest set per exercise only
      final set = r.readTable(_db.setLogs);
      final session = r.readTable(_db.sessions);
      final samePlan = session.planId == planId;
      last[slug] = (
        set: LastSet(weightKg: set.weightKg, reps: set.reps, rpe: set.rpeActual),
        adapted: samePlan && adaptedWeeks.any((w) => w >= session.weekNumber),
        lighter: samePlan && phaseAt(phases, session.weekNumber)?.key == 'deload',
      );
    }
    return _History(last: last, phases: phases, changes: changes);
  }

  /// An unreadable list only means we fall back to history.
  static List<dynamic> _list(String json) {
    try {
      return jsonDecode(json) as List;
    } on Object {
      return const [];
    }
  }

  /// The unfinished workout for [sessionId], if the app closed mid-workout.
  Future<({String workoutLogId, List<LoggedSet> sets})?> findOpenLog({
    required String userId,
    required String sessionId,
  }) async {
    final log = await (_db.select(_db.workoutLogs)
          ..where((w) => w.userId.equals(userId) & w.sessionId.equals(sessionId) & w.finishedAt.isNull())
          ..orderBy([(w) => OrderingTerm.desc(w.startedAt)])
          ..limit(1))
        .getSingleOrNull();
    if (log == null) return null;
    return (workoutLogId: log.id, sets: await setsFor(log.id));
  }

  Future<List<LoggedSet>> setsFor(String workoutLogId) async {
    final rows = await (_db.select(_db.setLogs)
          ..where((s) => s.workoutLogId.equals(workoutLogId))
          ..orderBy([(s) => OrderingTerm.asc(s.loggedAt), (s) => OrderingTerm.asc(s.setNumber)]))
        .get();
    return [
      for (final r in rows)
        LoggedSet(
          id: r.id,
          planExerciseId: r.planExerciseId,
          setNumber: r.setNumber,
          weightKg: r.weightKg,
          reps: r.reps,
          rpe: r.rpeActual,
          isPr: r.isPr,
        ),
    ];
  }

  Future<WorkoutSummary> summarize(String workoutLogId) async {
    final log = await (_db.select(_db.workoutLogs)..where((w) => w.id.equals(workoutLogId))).getSingle();
    final sets = await setsFor(workoutLogId);
    final ids = sets.map((s) => s.planExerciseId).toSet();
    final slots = {
      for (final p in await (_db.select(_db.planExercises)..where((p) => p.id.isIn(ids))).get()) p.id: p.exerciseSlug,
    };
    final exercises = {
      for (final e in await (_db.select(_db.exercises)..where((e) => e.slug.isIn(slots.values))).get()) e.slug: e,
    };
    ({String slug, String nameEn, String nameFr}) named(String slug) =>
        (slug: slug, nameEn: exercises[slug]?.nameEn ?? slug, nameFr: exercises[slug]?.nameFr ?? slug);

    final perExercise = <({String slug, String nameEn, String nameFr}), int>{};
    final perMuscle = <String, int>{};
    final best = <String, LoggedSet>{};
    for (final s in sets) {
      final slug = slots[s.planExerciseId];
      if (slug == null) continue;
      perExercise.update(named(slug), (n) => n + 1, ifAbsent: () => 1);
      final e = exercises[slug];
      final groups = {
        for (final m in e == null ? const <String>[] : _strings(e.musclePrimary))
          if (muscleGroupOf(m) case final g?) g,
      };
      for (final g in groups) {
        perMuscle.update(g, (n) => n + 1, ifAbsent: () => 1);
      }
      if (s.isPr) best[slug] = s; // later records of a workout beat earlier ones
    }
    return WorkoutSummary(
      workoutLogId: workoutLogId,
      startedAt: log.startedAt,
      totalVolumeKg: sets.fold(0.0, (sum, s) => sum + s.weightKg * s.reps),
      exercisesCompleted: ids.length,
      prCount: sets.where((s) => s.isPr).length,
      setCount: sets.length,
      records: [
        for (final MapEntry(key: slug, value: s) in best.entries)
          (nameEn: named(slug).nameEn, nameFr: named(slug).nameFr, weightKg: s.weightKg, reps: s.reps),
      ],
      setsPerExercise: perExercise,
      setsPerMuscle: perMuscle,
    );
  }

  /// Ids of the sessions of [week] with a finished workout, live.
  Stream<Set<String>> watchDoneSessions({required String planId, required int week}) {
    final q = _db.select(_db.sessions).join([
      innerJoin(_db.workoutLogs, _db.workoutLogs.sessionId.equalsExp(_db.sessions.id)),
    ])
      ..where(_db.sessions.planId.equals(planId) &
          _db.sessions.weekNumber.equals(week) &
          _db.workoutLogs.finishedAt.isNotNull());
    return q.watch().map((rows) => {for (final r in rows) r.readTable(_db.sessions).id});
  }

  Future<UserPrefs> userPrefs(String? userId) async {
    if (userId == null) return const UserPrefs();
    final row = await (_db.select(_db.users)..where((u) => u.id.equals(userId))).getSingleOrNull();
    if (row == null) return const UserPrefs();
    return UserPrefs(
      unit: row.unit == 'lb' ? 'lb' : 'kg',
      healthSyncEnabled: row.healthSyncEnabled,
      equipment: _strings(row.equipment),
      limitations: row.limitations == null ? const [] : _strings(row.limitations!),
    );
  }

  static LiveExercise _liveExercise(PlanExercise slot, Exercise? e, ExerciseVideoDownload? d,
      {({LastSet set, bool adapted, bool lighter})? last, required bool lighterWeek, AdaptationChange? change}) {
    final start = startWeight(
      last: last?.set,
      suggestedKg: slot.suggestedWeightKg,
      adapted: last?.adapted ?? false,
      lighterWeek: lighterWeek,
      lastWasLighter: last?.lighter ?? false,
      stepKg: e != null && _strings(e.equipment).contains('dumbbell') ? 1 : 2.5,
    );
    return LiveExercise(
      planExerciseId: slot.id,
      slug: slot.exerciseSlug,
      // Text is cached for every plan exercise; the slug is a last-resort label.
      nameEn: e?.nameEn ?? slot.exerciseSlug,
      nameFr: e?.nameFr ?? slot.exerciseSlug,
      cuesEn: e == null ? const [] : _strings(e.cuesEn),
      cuesFr: e == null ? const [] : _strings(e.cuesFr),
      sets: slot.sets,
      repsMin: slot.repsMin,
      repsMax: slot.repsMax,
      restSec: slot.restSec,
      rpeTarget: slot.rpeTarget,
      rirTarget: slot.rirTarget,
      suggestedWeightKg: slot.suggestedWeightKg,
      startWeightKg: start.startKg,
      last: last?.set,
      weightReason: start.reason,
      adaptReasonEn: change?.reasonEn,
      adaptReasonFr: change?.reasonFr,
      reasonEn: slot.reasonEn,
      reasonFr: slot.reasonFr,
      videoUrl: e?.videoFrontUrl,
      captions: {
        if (e?.captionsEnUrl != null) 'en': e!.captionsEnUrl!,
        if (e?.captionsFrUrl != null) 'fr': e!.captionsFrUrl!,
      },
      localVideoPath: d?.localPath,
      localCaptions: d == null ? const {} : (jsonDecode(d.captionsLocalPaths) as Map).cast<String, String>(),
      formCheckSupported: e?.formCheckSupported ?? false,
      equipment: e == null ? const [] : _strings(e.equipment),
    );
  }

  static List<String> _strings(String json) => (jsonDecode(json) as List).cast<String>();
}

class _History {
  const _History({this.last = const {}, this.phases = const [], this.changes = const {}});
  final Map<String, ({LastSet set, bool adapted, bool lighter})> last;
  final List<PlanPhase> phases;

  /// Weight changes of the weekly adaptations, by the plan exercise they changed.
  final Map<String, AdaptationChange> changes;
}
