import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/supabase_client.dart';
import '../local_db/database.dart';

/// Copies the user's own `users` row to the device, where Settings, the live workout, swaps and
/// the profile read it (Constitution I). Onboarding saves the profile on the server only, so
/// without this copy every preference falls back to its default and changes have no row to update.
///
/// Changes still waiting in the sync queue win over the server's values. Offline it does nothing
/// and returns false.
class ProfileSyncService {
  ProfileSyncService({required AppDatabase db, required TektoDioClient api})
      : _db = db,
        _api = api;

  final AppDatabase _db;
  final TektoDioClient _api;

  Future<bool> pull(String userId) async {
    try {
      final response = await _api
          .get<List<dynamic>>('/rest/v1/users', queryParameters: {'select': '*', 'id': 'eq.$userId', 'limit': '1'});
      final rows = (response.data ?? const []).cast<Map<String, dynamic>>();
      if (rows.isEmpty) return false; // onboarding not finished
      final waiting = await (_db.select(_db.syncQueueTable)
            ..where((q) => q.tableName_.equals('users') & q.operation.equals('update'))
            ..orderBy([(q) => OrderingTerm.asc(q.id)]))
          .get();
      final row = {...rows.single};
      for (final w in waiting) {
        final change = jsonDecode(w.payload) as Map<String, dynamic>;
        if (change['id'] == userId) row.addAll(change);
      }
      await _db.into(_db.users).insertOnConflictUpdate(_companion(row));
      return true;
    } on Object {
      return false;
    }
  }

  static UsersCompanion _companion(Map<String, dynamic> r) {
    String? json(Object? v) => v == null ? null : jsonEncode(v);
    DateTime? date(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();
    return UsersCompanion.insert(
      id: r['id'] as String,
      goal: r['goal'] as String,
      level: r['level'] as String,
      daysPerWeek: r['days_per_week'] as int,
      sessionLengthMin: r['session_length_min'] as int,
      equipment: jsonEncode(r['equipment'] ?? const <String>[]),
      limitations: Value(json(r['limitations'])),
      limitationsNote: Value(r['limitations_note'] as String?),
      language: Value(r['language'] as String? ?? 'en'),
      unit: Value(r['unit'] as String? ?? 'kg'),
      timezone: Value(r['timezone'] as String? ?? 'UTC'),
      healthSyncEnabled: Value(r['health_sync_enabled'] as bool? ?? false),
      consentAt: Value(date(r['consent_at'])),
      consentVersion: Value(r['consent_version'] as String?),
      strengthEstimates: Value(json(r['strength_estimates'])),
      focusMuscles: Value(jsonEncode(r['focus_muscles'] ?? const <String>[])),
      trainingDays: Value(json(r['training_days'])),
      shareWorkouts: Value(r['share_workouts'] as bool? ?? false),
      displayName: Value(r['display_name'] as String?),
      username: Value(r['username'] as String?),
      onboardingCompletedAt: Value(date(r['onboarding_completed_at'])),
      createdAt: Value(date(r['created_at']) ?? DateTime.now()),
      updatedAt: Value(date(r['updated_at']) ?? DateTime.now()),
    );
  }
}
