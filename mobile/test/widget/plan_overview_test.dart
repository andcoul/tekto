// T138 — the plan shows this week's sessions with their exercises, and any exercise can be
// swapped outside a workout (FR-028 "at any time"; US1 scenario 1: named exercises, sets, reps).
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/onboarding/domain/onboarding_controller.dart';
import 'package:tekto/features/library/domain/exercise_provider.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/plan/ui/exercise_swap_sheet.dart';
import 'package:tekto/features/plan/ui/plan_overview_screen.dart';
import 'package:tekto/features/workout/domain/live_session.dart';
import 'package:tekto/features/workout/domain/workout_providers.dart';
import 'package:tekto/features/workout/ui/session_preview_screen.dart';
import 'package:tekto/shared/widgets/tek.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/services/local_db/database.dart';

import '../helpers/workout_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester,
      {bool online = true, String unit = 'kg', List<String> notices = const [], String initial = '/plan'}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: initial, routes: [
      GoRoute(path: '/plan', builder: (_, __) => const PlanOverviewScreen()),
      GoRoute(
          path: '/workout/:id/preview', builder: (_, s) => SessionPreviewScreen(sessionId: s.pathParameters['id']!)),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        if (notices.isNotEmpty) onboardingControllerProvider.overrideWith(() => _GeneratedPlan(notices)),
        currentUserIdProvider.overrideWithValue(kUserId),
        activePlanProvider.overrideWith((ref) => Stream.value(fixturePlan())),
        unseenAdaptationProvider.overrideWith((ref) => Stream.value(null)),
        isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        userPrefsProvider.overrideWith((ref) async => UserPrefs(unit: unit, equipment: const ['dumbbell'])),
        exercisesProvider.overrideWith((ref) async => [
              for (final slug in ['goblet-squat', 'dumbbell-lunge'])
                ExerciseModel(
                  slug: slug,
                  nameEn: slug,
                  nameFr: slug,
                  equipment: const ['dumbbell'],
                  musclePrimary: const ['quadriceps'],
                  muscleSecondary: const [],
                  cuesEn: const [],
                  cuesFr: const [],
                  commonMistakesEn: const [],
                  commonMistakesFr: const [],
                  videoFrontUrl: 'v.m3u8',
                  formCheckSupported: false,
                ),
            ]),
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

  Future<void> settleDb(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  testWidgets('this week lists its sessions; opening one shows its exercises with sets × reps and weight',
      (tester) async {
    await tester.runAsync(() => seedWorkoutFixture(db));
    await pump(tester);
    expect(find.text('Full Body A'), findsOneWidget);
    expect(find.text('Full Body A (week 2)'), findsNothing, reason: 'only the current week');
    await tester.ensureVisible(find.text('Full Body A'));
    await tester.tap(find.text('Full Body A'));
    await settleDb(tester);
    expect(find.text('Goblet Squat'), findsOneWidget);
    expect(find.textContaining('2 × 8–10'), findsOneWidget);
    expect(find.textContaining('16 kg'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('weights follow the unit setting', (tester) async {
    await tester.runAsync(() => seedWorkoutFixture(db));
    await pump(tester, unit: 'lb', initial: '/workout/$kSessionId/preview');
    expect(find.textContaining('35.3 lb'), findsOneWidget); // 16 kg
    await unmount(tester);
  });

  testWidgets('each exercise has a swap action that opens the rule-based swap sheet (no AI)', (tester) async {
    await tester.runAsync(() => seedWorkoutFixture(db));
    await pump(tester, initial: '/workout/$kSessionId/preview');
    expect(find.byIcon(CupertinoIcons.slider_horizontal_3), findsNWidgets(2));
    await tester.tap(find.byTooltip('Customize Goblet Squat'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Swap exercise'));
    await tester.tap(find.text('Swap exercise'));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseSwapSheet), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('offline, swap is disabled (it needs the server), the plan still shows and can be customized',
      (tester) async {
    await tester.runAsync(() => seedWorkoutFixture(db));
    await pump(tester, online: false, initial: '/workout/$kSessionId/preview');
    expect(find.text('Goblet Squat'), findsOneWidget);
    await tester.tap(find.byTooltip('Customize Goblet Squat'));
    await tester.pumpAndSettle();
    expect(find.text('Connect to swap an exercise.'), findsOneWidget);
    expect(tester.widget<TekRow>(find.widgetWithText(TekRow, 'Swap exercise')).onTap, isNull);
    expect(find.byKey(const ValueKey('session-edit-save')), findsOneWidget, reason: 'the rest works offline');
    await unmount(tester);
  });

  testWidgets('a Pro plan capped at 6 days shows a dismissible rest-day note (T209, FR-002a)', (tester) async {
    await pump(tester, notices: const ['pro_plan_days_capped']);
    final note = find.textContaining('one rest day');
    expect(note, findsOneWidget);
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('notice-rest')), matching: find.byType(IconButton)));
    await tester.pumpAndSettle();
    expect(note, findsNothing);
    await unmount(tester);
  });
}

/// The onboarding controller right after plan generation returned [notices].
class _GeneratedPlan extends OnboardingController {
  _GeneratedPlan(this.notices);
  final List<String> notices;

  @override
  OnboardingState build() => OnboardingState(
        result: GeneratedPlanInfo(planId: kPlanId, source: 'ai', fallbackNotice: false, notices: notices),
      );
}
