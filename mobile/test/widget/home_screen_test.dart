// T103 — home screen (FR-006, US2 acceptance scenario 1). Written before T104.
import 'package:tekto/features/recovery/data/local_training_history.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/recovery/domain/recovery.dart';
import 'package:tekto/features/workout/ui/home_cards.dart';
import 'package:tekto/features/workout/ui/home_screen.dart';
import 'package:tekto/shared/models/plan_model.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/features/workout/domain/home_workouts.dart';
import 'package:tekto/shared/widgets/tek.dart';

import '../helpers/workout_fixtures.dart';

/// The name of the workout over the photo.
Finder _title(String text) => find.byWidgetPredicate((w) => w is FitTitle && w.text == text);

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await seedWorkoutFixture(db);
  });

  tearDown(() => db.close());

  Future<void> pumpHome(
    WidgetTester tester, {
    required DateTime now,
    PlanModel? plan,
    bool noPlan = false,
    bool pro = false,
    Map<String, MuscleRecovery> recovery = const {},
    Locale locale = const Locale('en'),
  }) async {
    final router = GoRouter(initialLocation: '/home', routes: [
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: '/workout/:sessionId',
        builder: (_, s) => Text('workout ${s.pathParameters['sessionId']}'),
        routes: [GoRoute(path: 'preview', builder: (_, s) => Text('preview ${s.pathParameters['sessionId']}'))],
      ),
      GoRoute(path: '/profile', builder: (_, __) => const Text('profile page')),
      GoRoute(path: '/progress', builder: (_, __) => const Text('progress page')),
      GoRoute(path: '/onboarding/disclaimer', builder: (_, __) => const Text('onboarding')),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        currentUserIdProvider.overrideWithValue(kUserId),
        clockProvider.overrideWithValue(() => now),
        activePlanProvider.overrideWith((ref) => Stream.value(noPlan ? null : (plan ?? fixturePlan()))),
        unseenAdaptationProvider.overrideWith((ref) => Stream.value(null)), // adaptation_card_test covers it
        // The recovery card (FR-051) has its own tests.
        entitlementProvider.overrideWith(
            (ref) => Stream.value(pro ? const EntitlementState(isPro: true, isTrial: false) : EntitlementState.free)),
        recoveryProvider.overrideWith((ref) async => recovery),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// Lets drift's stream-closing timers run before the test ends.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  testWidgets('training day: today\'s session with duration, target muscles and Start Workout', (tester) async {
    await pumpHome(tester, now: kWednesday);

    expect(_title('Full Body A'), findsOneWidget);
    expect(find.text('Today, week 1 of 4'), findsOneWidget);
    expect(find.text('Quads and chest'), findsOneWidget);
    expect(find.text('2 exercises, 45 min'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Start workout'), findsOneWidget);
    expect(find.textContaining('Rest day'), findsNothing);

    // What comes first, and the coach's word on it.
    expect(find.text('First up'), findsOneWidget);
    expect(find.text('Goblet Squat'), findsOneWidget);
    expect(find.textContaining('goblet squat', findRichText: true), findsOneWidget, reason: 'inside a sentence');
    await unmount(tester);
  });

  testWidgets('Start Workout opens the live workout for that session', (tester) async {
    await pumpHome(tester, now: kWednesday);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Start workout'));
    await tester.pumpAndSettle();

    expect(find.text('workout $kSessionId'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('rest day: the next workout with its real day, and the choice to start it today', (tester) async {
    await pumpHome(tester, now: DateTime(2026, 11, 10, 9)); // Tuesday

    expect(find.text('Rest day. Next workout: tomorrow'), findsOneWidget);
    expect(_title('Full Body A'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Start it today'));
    await tester.pumpAndSettle();
    expect(find.text('workout $kSessionId'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('rest day after a missed workout: offers that one', (tester) async {
    await pumpHome(tester, now: kThursday);

    expect(find.text('Rest day. Still to do from Wednesday'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('rest day, Pro: recovered muscles invite, tired ones say how long', (tester) async {
    final now = DateTime(2026, 11, 10, 9);
    await pumpHome(tester, now: now, pro: true);
    expect(find.text('Your muscles are recovered'), findsOneWidget);
    await unmount(tester);

    await pumpHome(tester, now: now, pro: true, recovery: {
      'quads': MuscleRecovery(group: 'quads', percent: 60, readyAt: now.add(const Duration(hours: 13, minutes: 20))),
      'biceps': MuscleRecovery(group: 'biceps', percent: 10, readyAt: now.add(const Duration(hours: 40))),
    });
    expect(find.text('Quads still recovering'), findsOneWidget, reason: 'only muscles of the next workout count');
    expect(find.text('Fully recovered in about 14 h'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('10%'), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Start it today'), findsNothing, reason: 'possible, not advised');
    expect(find.widgetWithText(OutlinedButton, 'Start it today'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the week: a tap on a day with a workout shows it', (tester) async {
    await pumpHome(tester, now: DateTime(2026, 11, 10, 9)); // Tuesday
    await tester.tap(find.text('Tue')); // a rest day has nothing to open
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.text('Wed'));
    await tester.pumpAndSettle();
    expect(find.text('preview $kSessionId'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the profile opens from the top right corner', (tester) async {
    await pumpHome(tester, now: kWednesday);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('profile page'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the week list starts any open workout; a finished one is checked', (tester) async {
    await db.into(db.workoutLogs).insert(WorkoutLogsCompanion.insert(
        id: 'w1', userId: kUserId, sessionId: kSessionId, startedAt: Value(kWednesday), finishedAt: Value(kWednesday)));
    await db.into(db.sessions).insert(SessionsCompanion.insert(
        id: 's-fri',
        planId: kPlanId,
        weekNumber: 1,
        dayOfWeek: DateTime.friday,
        nameEn: 'Full Body B',
        nameFr: 'B', //
        muscleGroups: '[]'));
    await pumpHome(tester, now: kWednesday);
    expect(find.text('Done today, week 1 of 4'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'See my progress'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('week-s-fri')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 workouts'), findsOneWidget);
    expect(find.text('Wed, 2 exercises, 3 sets'), findsOneWidget);
    expect(find.byTooltip('Start Full Body A'), findsNothing);
    await tester.tap(find.byTooltip('Start Full Body B'));
    await tester.pumpAndSettle();
    expect(find.text('workout s-fri'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('week finished on a rest day: next week comes first', (tester) async {
    await db.into(db.workoutLogs).insert(WorkoutLogsCompanion.insert(
        id: 'w1', userId: kUserId, sessionId: kSessionId, startedAt: Value(kWednesday), finishedAt: Value(kWednesday)));
    await pumpHome(tester, now: kThursday);
    expect(find.text('Rest day. Next week, Wednesday'), findsOneWidget);
    expect(_title('Full Body A (week 2)'), findsOneWidget);
    await unmount(tester);
  });

  for (final (name, now) in [('training day', kWednesday), ('rest day', kThursday)]) {
    testWidgets('accessible, $name: touch targets and labels', (tester) async {
      tester.view.physicalSize = const Size(1125, 2436);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await pumpHome(tester, now: now, pro: true);
      for (var i = 0; i < 2; i++) {
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pumpAndSettle();
      }
      handle.dispose();
      await unmount(tester);
    });
  }

  test('card title: the rest of a long name goes under it', () {
    expect(cardTitle(('Full body, squat first', null)), ('Full body', 'Squat first'));
    expect(cardTitle(('Push', 'Chest, shoulders')), ('Push', 'Chest, shoulders'));
    expect(cardTitle(('Legs', null)), ('Legs', null));
  });

  test('the picture shows what the first exercise is done with', () {
    String name(String? slug) => equipmentPhoto(slug).split('/').last;
    expect(name('barbell-squat'), 'bar-floor.jpg');
    expect(name('goblet-squat'), 'kettlebells.jpg');
    expect(name('kettlebell-swing'), 'kettlebells.jpg');
    expect(name('dumbbell-row'), 'dumbbells.jpg');
    expect(name('pull-up'), 'rings.jpg');
    expect(name('cable-fly'), 'ropes.jpg', reason: 'not the dumbbells of a fly');
    expect(name('barbell-curl'), 'bar-floor.jpg');
    expect(name('hammer-curl'), 'dumbbells.jpg');
    expect(name('seated-leg-curl'), 'bar-floor.jpg');
    expect(name('hanging-leg-raise'), 'rings.jpg');
    expect(name('lat-pulldown'), 'ropes.jpg');
    expect(name(null), 'bar-floor.jpg');
  });

  test('where the button of the tab bar leads: the waiting workout, the plan, or Home without a plan', () async {
    Future<String> path(DateTime now, {PlanModel? plan}) async {
      final container = ProviderContainer(overrides: [
        appDatabaseProvider.overrideWithValue(db),
        currentUserIdProvider.overrideWithValue(kUserId),
        clockProvider.overrideWithValue(() => now),
        activePlanProvider.overrideWith((ref) => Stream.value(plan)),
      ]);
      final sub = container.listen(startWorkoutPathProvider, (_, __) {});
      final week = container.listen(homeWeekProvider, (_, __) {});
      // Waits for the database, however busy the machine is.
      for (var i = 0; i < 500 && plan != null && week.read() == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(Duration.zero);
      final path = sub.read();
      container.dispose();
      return path;
    }

    expect(await path(kWednesday, plan: fixturePlan()), '/workout/$kSessionId');
    expect(await path(DateTime(2026, 11, 10), plan: fixturePlan()), '/workout/$kSessionId', reason: 'the next one');
    expect(await path(kWednesday), '/home');
    await db.into(db.workoutLogs).insert(WorkoutLogsCompanion.insert(
        id: 'w1', userId: kUserId, sessionId: kSessionId, startedAt: Value(kWednesday), finishedAt: Value(kWednesday)));
    expect(await path(kWednesday, plan: fixturePlan()), '/plan', reason: 'done for today');
  });

  testWidgets('uses the plan\'s current week, not a later week on the same weekday', (tester) async {
    await pumpHome(tester, now: kWednesday, plan: fixturePlan(currentWeek: 2));

    expect(_title('Full Body A (week 2)'), findsOneWidget);
    expect(find.textContaining('50 min'), findsOneWidget);
    expect(_title('Full Body A'), findsNothing);
    await unmount(tester);
  });

  testWidgets('session name follows the app language', (tester) async {
    await pumpHome(tester, now: kWednesday, locale: const Locale('fr'));

    expect(_title('Corps entier A'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('no active plan: offers to build one', (tester) async {
    await pumpHome(tester, now: kWednesday, noPlan: true);

    expect(_title('No active plan'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Start workout'), findsNothing);
    await unmount(tester);
  });
}
