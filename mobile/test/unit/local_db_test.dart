// Verifies the foundational local DB work (T016, T017): SQLCipher is the bundled SQLite,
// the free-try query is per lift, and isPro follows the data-model rule.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/shared/services/local_db/daos/form_check_dao.dart';
import 'package:tekto/shared/services/local_db/daos/subscription_dao.dart';
import 'package:tekto/shared/services/local_db/database.dart';

import '../helpers/workout_fixtures.dart';

/// A real file older than v6 has none of these columns (FR-055–FR-057).
Future<void> dropV6(AppDatabase db) async {
  for (final (table, column) in [
    ('users', 'training_days'), ('plans', 'phases'), ('plans', 'targets'), //
    ('plan_exercises', 'reason_en'), ('plan_exercises', 'reason_fr'),
  ]) {
    await db.customStatement('ALTER TABLE $table DROP COLUMN $column');
  }
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('schema v1 → v2 adds plan_exercises.rir_target and body_weight_entries, keeping data', () async {
    final dir = await Directory.systemTemp.createTemp('tekto_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // Build a current file, then roll it back to the v1 shape (v3's column removed too).
    final v2 = AppDatabase.forTesting(NativeDatabase(file));
    await v2.customStatement(
        "INSERT INTO plan_exercises (id, session_id, exercise_slug, sets, reps_min, reps_max) VALUES ('pe1', 's1', 'goblet-squat', 3, 8, 12)");
    await v2.customStatement('DROP TABLE body_weight_entries');
    await v2.customStatement('ALTER TABLE plan_exercises DROP COLUMN rir_target');
    await v2.customStatement('ALTER TABLE plans DROP COLUMN adaptation_seen_week');
    for (final c in ['focus_muscles', 'share_workouts', 'display_name', 'username']) {
      await v2.customStatement('ALTER TABLE users DROP COLUMN $c');
    }
    await dropV6(v2);
    await v2.customStatement('PRAGMA user_version = 1');
    await v2.close();

    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);
    final columns = await upgraded.customSelect('PRAGMA table_info(plan_exercises)').get();
    expect(columns.map((c) => c.read<String>('name')), contains('rir_target'));
    final kept = await upgraded.select(upgraded.planExercises).getSingle();
    expect([kept.id, kept.rirTarget], ['pe1', null]);
    await upgraded.into(upgraded.bodyWeightEntries).insert(
        BodyWeightEntriesCompanion.insert(id: 'bw1', userId: 'u1', weightKg: 80, measuredOn: DateTime(2026, 11, 15)));
    expect(await upgraded.select(upgraded.bodyWeightEntries).get(), hasLength(1));
  });

  test('schema v2 → v3 adds plans.adaptation_seen_week (0), keeping plans', () async {
    final dir = await Directory.systemTemp.createTemp('tekto_migration_v3');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final v2 = AppDatabase.forTesting(NativeDatabase(file));
    await v2.customStatement("INSERT INTO plans (id, user_id, name, weeks_total) VALUES ('p1', 'u1', 'Plan', 4)");
    await v2.customStatement('ALTER TABLE plans DROP COLUMN adaptation_seen_week');
    for (final c in ['focus_muscles', 'share_workouts', 'display_name', 'username']) {
      await v2.customStatement('ALTER TABLE users DROP COLUMN $c');
    }
    await dropV6(v2);
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    final upgraded = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(upgraded.close);
    final plan = await upgraded.select(upgraded.plans).getSingle();
    expect([plan.id, plan.adaptationSeenWeek], ['p1', 0]);
  });

  test('the bundled SQLite is SQLCipher (Constitution II)', () async {
    final row = await db.customSelect('PRAGMA cipher_version;').getSingleOrNull();
    expect(row, isNotNull, reason: 'pubspec hooks must build sqlite3 with source: sqlcipher');
  });

  test('a keyed database file is not readable as plain SQLite', () async {
    final dir = await Directory.systemTemp.createTemp('tekto_db');
    final file = File('${dir.path}/enc.sqlite');
    final enc = AppDatabase.forTesting(NativeDatabase(file, setup: (raw) => raw.execute("PRAGMA key = 'abc123';")));
    await enc.into(enc.users).insert(UsersCompanion.insert(
          id: 'u1',
          goal: 'muscle',
          level: 'beginner',
          daysPerWeek: 3,
          sessionLengthMin: 45,
          equipment: '[]',
        ));
    await enc.close();
    final header = String.fromCharCodes((await file.readAsBytes()).take(15));
    expect(header, isNot('SQLite format 3'), reason: 'plain SQLite files start with this header');
    await dir.delete(recursive: true);
  });

  group('FormCheckDao.hasFreeTry', () {
    late FormCheckDao dao;

    setUp(() async {
      dao = FormCheckDao(db);
      for (final (slug, lift) in [('barbell-squat', 'squat'), ('goblet-squat', 'squat'), ('deadlift', 'deadlift')]) {
        await db.into(db.exercises).insert(ExercisesCompanion.insert(
              slug: slug,
              nameEn: slug,
              nameFr: slug,
              equipment: '[]',
              musclePrimary: '[]',
              muscleSecondary: '[]',
              cuesEn: '[]',
              cuesFr: '[]',
              commonMistakesEn: '[]',
              commonMistakesFr: '[]',
              formCheckSupported: const Value(true),
              formCheckLiftKey: Value(lift),
            ));
      }
    });

    test('false before any try', () async {
      expect(await dao.hasFreeTry('u1', 'squat'), isFalse);
    });

    test('a free try on one squat variation uses up the squat lift, not deadlift', () async {
      await dao.insertSession(FormCheckSessionsCompanion.insert(
        id: 's1',
        userId: 'u1',
        exerciseSlug: 'goblet-squat',
        wasFreeTry: const Value(true),
      ));
      expect(await dao.hasFreeTry('u1', 'squat'), isTrue);
      expect(await dao.hasFreeTry('u1', 'deadlift'), isFalse);
      expect(await dao.hasFreeTry('u2', 'squat'), isFalse);
    });

    test('Pro sessions (was_free_try = false) do not count', () async {
      await dao.insertSession(FormCheckSessionsCompanion.insert(id: 's2', userId: 'u1', exerciseSlug: 'deadlift'));
      expect(await dao.hasFreeTry('u1', 'deadlift'), isFalse);
    });
  });

  group('SubscriptionDao.isPro', () {
    final now = DateTime.utc(2026, 11, 10);
    Subscription sub({String tier = 'pro', bool trial = false, DateTime? trialEnds, DateTime? periodEnds}) =>
        Subscription(
          id: 'x',
          userId: 'u',
          tier: tier,
          isTrial: trial,
          trialEndsAt: trialEnds,
          currentPeriodEndsAt: periodEnds,
          createdAt: now,
          updatedAt: now,
        );

    test('follows tier == pro AND (period active OR trial active)', () {
      final dao = SubscriptionDao(db);
      final later = now.add(const Duration(days: 3));
      final earlier = now.subtract(const Duration(days: 3));
      expect(dao.isPro(null, now: now), isFalse);
      expect(dao.isPro(sub(tier: 'free', periodEnds: later), now: now), isFalse);
      expect(dao.isPro(sub(periodEnds: later), now: now), isTrue);
      expect(dao.isPro(sub(periodEnds: earlier), now: now), isFalse);
      expect(dao.isPro(sub(trial: true, trialEnds: later), now: now), isTrue);
      expect(dao.isPro(sub(trial: true, trialEnds: earlier), now: now), isFalse);
      // A trial flag with an expired trial but an active period is still Pro.
      expect(dao.isPro(sub(trial: true, trialEnds: earlier, periodEnds: later), now: now), isTrue);
    });
  });

  // T159 — v3 → v4 remaps saved equipment to the 2026-11-20 vocabulary (T150, migration 014).
  test('schema v3 → v6 remaps users.equipment, adds the social columns and keeps the rest', () async {
    final dir = await Directory.systemTemp.createTemp('tekto_migration_v4');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final v3 = AppDatabase.forTesting(NativeDatabase(file));
    await v3.customStatement(
      "INSERT INTO users (id, goal, level, days_per_week, session_length_min, equipment, language) "
      "VALUES ('u1', 'muscle', 'beginner', 3, 45, '[\"dumbbell\"]', 'fr'), "
      "('u2', 'strength', 'advanced', 4, 60, '[\"barbell\",\"cable\"]', 'en')",
    );
    // A real v3 file has none of the v5 columns (FR-049, FR-052).
    for (final c in ['focus_muscles', 'share_workouts', 'display_name', 'username']) {
      await v3.customStatement('ALTER TABLE users DROP COLUMN $c');
    }
    await dropV6(v3);
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final v4 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v4.close);
    final users = {for (final u in await v4.select(v4.users).get()) u.id: u};
    expect((jsonDecode(users['u1']!.equipment) as List).toSet(), {'dumbbell', 'bench', 'bodyweight'});
    expect(
      (jsonDecode(users['u2']!.equipment) as List).toSet(),
      {'barbell', 'cable', 'machine', 'bench', 'pull_up_bar', 'dip_station', 'bodyweight'},
    );
    expect([users['u1']!.goal, users['u1']!.language, users['u1']!.sessionLengthMin], ['muscle', 'fr', 45]);
    // v5 columns arrive with their defaults.
    expect([users['u1']!.focusMuscles, users['u1']!.shareWorkouts, users['u1']!.displayName], ['[]', false, null]);
    expect(await v4.customSelect('PRAGMA user_version').map((r) => r.read<int>('user_version')).getSingle(), 6);
  });

  test('schema v5 → v6 adds training days, roadmap and reasons, keeping the plan and profile', () async {
    final dir = await Directory.systemTemp.createTemp('tekto_migration_v6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final v5 = AppDatabase.forTesting(NativeDatabase(file));
    await seedWorkoutFixture(v5);
    await dropV6(v5);
    await v5.customStatement('PRAGMA user_version = 5');
    await v5.close();

    final v6 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v6.close);
    expect((await v6.select(v6.plans).getSingle()).name, 'Starter plan');
    expect((await v6.select(v6.users).getSingle()).goal, 'muscle');
    expect((await v6.select(v6.planExercises).get()).map((e) => e.reasonEn), [null, null]);
    expect(await v6.customSelect('PRAGMA user_version').map((r) => r.read<int>('user_version')).getSingle(), 6);
  });
}
