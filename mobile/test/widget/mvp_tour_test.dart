// FR-055–FR-060 (design tour, confirmed 2026-12): plan reveal, own form score on the paywall, the
// four tabs, milestones, and that every main screen fits a small phone in both languages and
// themes, at normal and very large text.
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/ui/coach_screen.dart';
import 'package:tekto/features/library/domain/exercise_provider.dart';
import 'package:tekto/features/library/ui/exercise_detail_screen.dart';
import 'package:tekto/features/onboarding/ui/onboarding_quiz_screen.dart';
import 'package:tekto/features/onboarding/ui/plan_ready_screen.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/plan/ui/plan_overview_screen.dart';
import 'package:tekto/features/plan/ui/plan_why_screen.dart';
import 'package:tekto/features/profile/data/profile_photo.dart';
import 'package:tekto/features/profile/ui/profile_screen.dart';
import 'package:tekto/features/progress/ui/monthly_report_screen.dart';
import 'package:tekto/features/progress/ui/progress_screen.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:tekto/features/settings/ui/settings_screen.dart';
import 'package:tekto/features/social/data/social_api.dart';
import 'package:tekto/features/social/ui/friends_screen.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/subscription/domain/pro_offers.dart';
import 'package:tekto/features/subscription/ui/paywall_screen.dart';
import 'package:tekto/features/subscription/ui/pro_offer_options.dart';
import 'package:tekto/features/subscription/ui/subscription_settings_screen.dart';
import 'package:tekto/features/workout/ui/home_screen.dart';
import 'package:tekto/features/workout/ui/live_workout_screen.dart';
import 'package:tekto/features/workout/ui/session_preview_screen.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/models/plan_model.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';
import 'package:tekto/shared/widgets/tek.dart';
import 'package:tekto/shared/widgets/tekto_tab_bar.dart';

import '../helpers/fake_photo_store.dart';
import '../helpers/workout_fixtures.dart';
import '../unit/progress_repository_test.dart' show kNow, seedHistory;

class _OfflineApi implements TektoDioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('offline');
}

final _plan = fixturePlan().copyWith(
  weeksTotal: 8,
  phases: const [
    PlanPhase(key: 'find', fromWeek: 1, toWeek: 2),
    PlanPhase(key: 'build', fromWeek: 3, toWeek: 5),
    PlanPhase(key: 'push', fromWeek: 6, toWeek: 7),
    PlanPhase(key: 'deload', fromWeek: 8, toWeek: 8),
  ],
  targets: const [StrengthTarget(exerciseSlug: 'goblet-squat', nowKg: 80, lowKg: 84, highKg: 88)],
);

const _squat = ExerciseModel(
  slug: 'goblet-squat',
  nameEn: 'Goblet Squat',
  nameFr: 'Goblet squat',
  equipment: ['dumbbell'],
  musclePrimary: ['quadriceps'],
  muscleSecondary: ['glutes'],
  cuesEn: ['Brace your core', 'Sit between your knees', 'Push the floor away'],
  cuesFr: [],
  commonMistakesEn: ['Heels lift off the floor'],
  commonMistakesFr: [],
  formCheckSupported: true,
  formCheckLiftKey: 'squat',
);

void main() {
  late AppDatabase db;
  late SyncQueue queue;

  tearDown(() async {
    queue.dispose();
    await db.close().timeout(const Duration(seconds: 5), onTimeout: () {});
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    bool pro = false,
    Locale locale = const Locale('en'),
    bool dark = false,
    double text = 1,
    DateTime? now,
    List<ExerciseModel> library = const [],
    Future<void> Function(AppDatabase db)? extra,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 × 780 dp
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    queue = SyncQueue(db: db, dio: _OfflineApi(), connectivityChanges: const Stream<List<ConnectivityResult>>.empty());
    await tester.runAsync(() async {
      await seedHistory(db);
      await extra?.call(db);
    });
    final router = GoRouter(initialLocation: '/s', routes: [
      GoRoute(path: '/s', builder: (_, __) => screen),
      GoRoute(path: '/workout/:id', builder: (_, s) => Scaffold(body: Text('WORKOUT ${s.pathParameters['id']}'))),
      for (final p in ['/home', '/progress', '/library', '/profile', '/paywall', '/plan/why'])
        GoRoute(path: p, builder: (_, __) => Scaffold(body: Text('AT $p'))),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        syncQueueProvider.overrideWithValue(queue),
        dioClientProvider.overrideWithValue(_OfflineApi()),
        settingsServiceProvider.overrideWithValue(null),
        friendRequestsProvider.overrideWith((ref) async => const []),
        feedProvider.overrideWith((ref) async => const []),
        currentUserIdProvider.overrideWithValue(kUserId),
        photoStoreProvider.overrideWithValue(FakePhotoStore()),
        photoFileProvider.overrideWithValue(FakePhotoFile()),
        clockProvider.overrideWithValue(() => now ?? kNow),
        activePlanProvider.overrideWith((ref) => Stream.value(_plan)),
        unseenAdaptationProvider.overrideWith((ref) => Stream.value(null)),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        exercisesProvider.overrideWith((ref) async => library),
        leaderboardProvider.overrideWith((ref) async => const <LeaderboardEntry>[]),
        entitlementProvider.overrideWith(
            (ref) => Stream.value(pro ? const EntitlementState(isPro: true, isTrial: false) : EntitlementState.free)),
        proOffersProvider.overrideWith((ref) async => const [
              ProOffer(isAnnual: true, priceString: '79,99 €', price: 79.99),
              ProOffer(isAnnual: false, priceString: '12,99 €', price: 12.99),
            ]),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await settle(tester);
  }

  testWidgets('plan reveal: targets labelled as an estimate, and the 8-week phases (FR-057)', (tester) async {
    await pump(tester, const PlanReadyScreen());
    expect(find.text('84 to 88 kg'), findsOneWidget);
    expect(find.text('80 kg now'), findsOneWidget);
    expect(find.textContaining('An estimate, not a promise.'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Lighter week'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Your 8 weeks'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('each exercise says why it is in the plan, in the app language (FR-058)', (tester) async {
    Future<void> reasons(AppDatabase db) => db.update(db.planExercises).write(
        const PlanExercisesCompanion(reasonEn: Value('Builds your legs.'), reasonFr: Value('Développe vos jambes.')));
    await pump(tester, const PlanWhyScreen(), extra: reasons, locale: const Locale('fr'));
    expect(find.text('Développe vos jambes.'), findsNWidgets(2));
    expect(find.text('Builds your legs.'), findsNothing);
    await unmount(tester);
  });

  group('form-check paywall (FR-031)', () {
    Future<void> check(AppDatabase db) => db.into(db.formCheckSessions).insert(FormCheckSessionsCompanion.insert(
        id: 'f1',
        userId: kUserId,
        exerciseSlug: 'goblet-squat',
        repCount: const Value(5),
        formScore: const Value(64),
        flaggedReps: Value(jsonEncode([2, 4])),
        topTipEn: const Value('Push your knees out.'),
        wasFreeTry: const Value(true)));

    testWidgets('shows the score, lift and tip of the user\'s own free check', (tester) async {
      await pump(tester, const PaywallScreen(feature: PaywallFeature.formCheck), extra: check);
      expect(find.byKey(const ValueKey('own-form-result')), findsOneWidget);
      expect(find.text('64'), findsOneWidget);
      expect(find.text('Goblet Squat, 5 reps'), findsOneWidget);
      expect(find.text('Push your knees out.'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('without a check only what Pro includes shows', (tester) async {
      await pump(tester, const PaywallScreen(feature: PaywallFeature.formCheck));
      expect(find.byKey(const ValueKey('own-form-result')), findsNothing);
      expect(find.byType(ProTable), findsOneWidget);
      await unmount(tester);
    });
  });

  /// Nothing trained yet, so the workout of the day is waiting.
  Future<void> untrained(AppDatabase db) => db.delete(db.workoutLogs).go();

  testWidgets('tab bar: Home, Gallery, Progress, Coach, and the workout in the middle (FR-048)', (tester) async {
    await pump(tester, const TabShell(location: '/home', child: SizedBox.expand()));
    for (final label in ['Home', 'Gallery', 'Progress', 'Coach']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('Progress'));
    await settle(tester);
    expect(find.text('AT /progress'), findsOneWidget);
    await unmount(tester);

    await pump(tester, const TabShell(location: '/home', child: SizedBox.expand()), now: kWednesday, extra: untrained);
    await tester.tap(find.byTooltip('Start workout'));
    await settle(tester);
    expect(find.text('WORKOUT $kSessionId'), findsOneWidget, reason: 'straight into the workout of the day');
    await unmount(tester);
  });

  testWidgets('milestones: reached ones and what is left for the next (no emoji)', (tester) async {
    await pump(tester, const MilestonesScreen());
    expect(
        find.byKey(const ValueKey('milestone-workouts-1')).evaluate().isNotEmpty ||
            find.textContaining('to go').evaluate().isNotEmpty,
        isTrue);
    expect(find.textContaining(RegExp('[\u{1F300}-\u{1FAFF}]', unicode: true)), findsNothing);
    await unmount(tester);
  });

  testWidgets('the coach tab is a full page that works', (tester) async {
    await pump(tester, const TabShell(location: '/coach', child: CoachScreen(page: true)));
    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.text('Home'));
    await settle(tester);
    expect(find.text('AT /home'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('an exercise that is not in the library says so and leads back', (tester) async {
    await pump(tester, const ExerciseDetailScreen(exerciseSlug: 'gone'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('AT /library'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the form check opens from the top of the exercise page, without scrolling', (tester) async {
    await pump(tester, const ExerciseDetailScreen(exerciseSlug: 'goblet-squat'), library: const [_squat]);
    expect(find.bySemanticsLabel('Check my form').hitTestable(), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('exercise page: cues, mistakes and swaps in tabs, and the set starts from here', (tester) async {
    const legPress = ExerciseModel(
      slug: 'leg-press', nameEn: 'Leg Press', nameFr: 'Presse', equipment: ['machine'], //
      musclePrimary: ['quadriceps'], muscleSecondary: [], cuesEn: [], cuesFr: [], commonMistakesEn: [],
      commonMistakesFr: [], formCheckSupported: false, //
    );
    await pump(tester, const ExerciseDetailScreen(exerciseSlug: 'goblet-squat'),
        library: const [_squat, legPress], now: kWednesday, extra: untrained);
    expect(find.text('Brace your core'), findsOneWidget);
    Future<void> open(String tab) async {
      await tester.ensureVisible(find.byKey(ValueKey('tab-$tab')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('tab-$tab')));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await open('mistakes');
    expect(find.text('Heels lift off the floor'), findsOneWidget);
    expect(find.text('Brace your core'), findsNothing);
    await open('swaps');
    expect(find.text('Same muscles: Leg Press'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('start-set')));
    await settle(tester);
    expect(find.text('WORKOUT $kSessionId'), findsOneWidget);
    await unmount(tester);
  });

  // A layout that does not fit throws, which fails the test.
  testWidgets('a session exercise is customized from the preview: new sets show at once and are queued',
      (tester) async {
    await pump(tester, const SessionPreviewScreen(sessionId: kSessionId), pro: true);
    await tester.tap(find.byTooltip('Customize Goblet Squat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More: Sets'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('session-edit-save')));
    await tester.tap(find.byKey(const ValueKey('session-edit-save')));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.textContaining('3 × 8–10'), findsOneWidget);
    final q = (await tester.runAsync(() => db.select(db.syncQueueTable).get()))!;
    expect(q.first.tableName_, 'plan_exercises');
    await unmount(tester);
  });

  testWidgets('the customize sheet fits: French, text × 2', (tester) async {
    await pump(tester, const SessionPreviewScreen(sessionId: kSessionId), locale: const Locale('fr'), text: 2);
    final button = find.byIcon(TekIcons.sliderHorizontal3).first;
    await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('session-edit-save')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  final screens = <String, (Widget Function(), DateTime?)>{
    'home': (() => const HomeScreen(), kWednesday),
    'home, rest day': (() => const HomeScreen(), kThursday),
    'plan': (() => const PlanOverviewScreen(), null),
    'plan reveal': (() => const PlanReadyScreen(), null),
    'session preview': (() => const SessionPreviewScreen(sessionId: kSessionId), null),
    'live workout': (() => const LiveWorkoutScreen(sessionId: kSessionId), null),
    'progress': (() => const ProgressScreen(), null),
    'history': (() => const HistoryScreen(), null),
    'monthly report': (() => const MonthlyReportScreen(), null),
    'profile': (() => const ProfileScreen(), null),
    'milestones': (() => const MilestonesScreen(), null),
    'paywall': (() => const PaywallScreen(), null),
    'coach page': (() => const CoachScreen(page: true), null),
    'settings': (() => const SettingsScreen(), null),
    'training preferences': (() => const OnboardingQuizScreen(editProfile: true), null),
    'subscription': (() => const SubscriptionSettingsScreen(), null),
    'friends': (() => const FriendsScreen(), null),
    'why each exercise': (() => const PlanWhyScreen(), null),
    'records': (() => const RecordsScreen(), null),
  };
  for (final MapEntry(key: name, value: (build, now)) in screens.entries) {
    for (final (lang, dark, text) in [('en', false, 1.0), ('fr', true, 1.0), ('fr', false, 2.0)]) {
      testWidgets('$name fits: $lang, ${dark ? 'dark' : 'light'}, text × $text', (tester) async {
        await pump(tester, build(), pro: true, locale: Locale(lang), dark: dark, text: text, now: now);
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) {
          for (var i = 0; i < 6; i++) {
            await tester.drag(list.first, const Offset(0, -500), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 300));
          }
        }
        final error = tester.takeException();
        expect(error, isNull, reason: error is FlutterError ? error.toStringDeep() : null);
        await unmount(tester);
      });
    }
  }
}
