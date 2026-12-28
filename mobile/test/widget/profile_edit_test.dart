// T131 — editing onboarding answers from Settings (FR-046).
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' hide Column, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/onboarding/ui/onboarding_quiz_screen.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';

class _NoNetwork implements TektoDioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('no network in this test');
}

class _FakeApi implements SettingsApi {
  int regenerations = 0;
  @override
  Future<void> regeneratePlan() async => regenerations++;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  late AppDatabase db;
  late SyncQueue queue;
  late _FakeApi api;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = SyncQueue(db: db, dio: _NoNetwork(), connectivityChanges: const Stream<List<ConnectivityResult>>.empty());
    api = _FakeApi();
  });

  tearDown(() async {
    queue.dispose();
    await db.close().timeout(const Duration(seconds: 5), onTimeout: () {});
  });

  Future<void> seed() => db.into(db.users).insert(UsersCompanion.insert(
        id: 'u-1',
        goal: 'muscle',
        level: 'beginner',
        daysPerWeek: 3,
        sessionLengthMin: 45,
        equipment: jsonEncode(['dumbbell']),
        limitations: Value(jsonEncode(['knee'])),
        limitationsNote: const Value('old ACL'),
        language: const Value('en'),
      ));

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: '/settings/profile', routes: [
      GoRoute(path: '/settings', builder: (_, __) => const Text('SETTINGS'), routes: [
        GoRoute(path: 'profile', builder: (_, __) => const OnboardingQuizScreen(editProfile: true)),
      ]),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        currentUserIdProvider.overrideWithValue('u-1'),
        entitlementProvider.overrideWith((ref) => Stream.value(EntitlementState.free)),
        settingsServiceProvider.overrideWithValue(SettingsService(
          db: db,
          queue: queue,
          api: api,
          userId: 'u-1',
          applyLocale: (_) {},
          wipeLocalData: () async {},
        )),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  /// Opens one answer from the overview.
  Future<void> open(WidgetTester tester, String row) async {
    await tester.ensureVisible(find.text(row).first);
    await tester.tap(find.text(row).first);
    await tester.pumpAndSettle();
  }

  Future<void> done(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(ElevatedButton, 'Done'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, dynamic>>> queued() async => [
        for (final r in (await db.select(db.syncQueueTable).get()))
          if (r.tableName_ == 'users') jsonDecode(r.payload) as Map<String, dynamic>,
      ];

  testWidgets('every answer is listed with its saved value, and there is no language row', (tester) async {
    await tester.runAsync(seed);
    await pump(tester);
    for (final value in ['Build muscle', 'Just starting', '45 min', '1 selected']) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    expect(find.text('English'), findsNothing);
  });

  testWidgets('saving updates the profile and queues it; regenerate is offered; cancel leaves the plan',
      (tester) async {
    await tester.runAsync(seed);
    await pump(tester);
    await open(tester, 'Goal');
    await tester.tap(find.text('Get stronger'));
    await tester.pumpAndSettle();
    await done(tester);
    await save(tester);

    final user = (await tester.runAsync(() => db.select(db.users).getSingle()))!;
    expect(user.goal, 'strength');
    expect(jsonDecode(user.equipment), ['dumbbell', 'bodyweight'],
        reason: 'unchanged answers are kept; bodyweight is always added');
    expect(user.limitationsNote, 'old ACL');
    final q = (await tester.runAsync(queued))!;
    expect(q.single['id'], 'u-1');
    expect(q.single['goal'], 'strength');
    expect(q.single.containsKey('language'), isFalse, reason: 'language has its own setting');
    expect(q.single.containsKey('consent_at'), isFalse, reason: 'editing limitations needs no new consent');

    expect(find.text('Rebuild my plan'), findsWidgets);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(api.regenerations, 0, reason: 'the current plan stays until the user confirms');
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  testWidgets('confirming regenerates the plan', (tester) async {
    await tester.runAsync(seed);
    await pump(tester);
    await save(tester);
    await tester.tap(find.text('Rebuild'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(api.regenerations, 1);
  });

  // T144 — equipment choices (FR-001, clarified 2026-11-20).
  const choices = [
    'Barbell', 'Dumbbells', 'Cable', 'Machines', 'Bands', 'Pull-up bar', 'Dip station', 'Bench', //
    'Smith machine', 'Trap bar', 'Suspension',
  ];

  testWidgets('the equipment step lists the eleven choices and a Gym shortcut, with no Bodyweight option',
      (tester) async {
    await tester.runAsync(seed);
    await pump(tester);
    await open(tester, 'Equipment');
    for (final label in choices) {
      await tester.scrollUntilVisible(find.text(label), 100, scrollable: find.byType(Scrollable).last);
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Bodyweight'), findsNothing, reason: 'bodyweight is always included');
    await tester.scrollUntilVisible(find.text('I go to a full gym'), -100, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('I go to a full gym'));
    await tester.pumpAndSettle();
    await done(tester);
    await save(tester);
    final user = (await tester.runAsync(() => db.select(db.users).getSingle()))!;
    expect(
      (jsonDecode(user.equipment) as List).toSet(),
      {
        'barbell', 'dumbbell', 'cable', 'machine', 'bands', 'pull_up_bar', 'dip_station', 'bench', //
        'smith_machine', 'trap_bar', 'suspension', 'bodyweight',
      },
    );
  });

  testWidgets('a user with no equipment can continue and is saved as bodyweight only', (tester) async {
    await tester.runAsync(seed);
    await pump(tester);
    await open(tester, 'Equipment');
    await tester.tap(find.text('Dumbbells'));
    await tester.pumpAndSettle();
    await done(tester);
    await save(tester);
    final user = (await tester.runAsync(() => db.select(db.users).getSingle()))!;
    expect(jsonDecode(user.equipment), ['bodyweight']);
  });
}
