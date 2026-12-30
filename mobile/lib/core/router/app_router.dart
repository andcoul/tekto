import 'package:tekto/features/profile/ui/profile_screen.dart';
import 'package:tekto/features/recovery/ui/recovery_screen.dart';
import 'package:tekto/features/social/ui/friends_screen.dart';
import 'package:tekto/features/social/ui/invite_screen.dart';
import 'package:tekto/features/support/ui/support_chat_screen.dart';
import 'package:tekto/features/plan/ui/program_library_screen.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import '../../shared/widgets/tekto_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/data/auth_service.dart';
import '../../features/auth/data/user_profile_provider.dart';
import '../../features/auth/ui/auth_screen.dart';
import '../../features/coach/ui/coach_screen.dart';
import '../../features/form_check/ui/form_check_screen.dart';
import '../../features/form_check/ui/form_summary_screen.dart';
import '../../features/library/ui/exercise_detail_screen.dart';
import '../../features/library/ui/exercise_list_screen.dart';
import '../../features/library/ui/gallery_screen.dart';
import '../../features/onboarding/domain/onboarding_controller.dart';
import '../../features/onboarding/domain/onboarding_gate.dart';
import '../../features/onboarding/ui/consent_screen.dart';
import '../../features/onboarding/ui/health_disclaimer_screen.dart';
import '../../features/onboarding/ui/onboarding_quiz_screen.dart';
import '../../features/onboarding/ui/plan_generation_screen.dart';
import '../../features/onboarding/ui/plan_ready_screen.dart';
import '../../features/plan/ui/plan_why_screen.dart';
import '../../features/onboarding/ui/trial_offer_screen.dart';
import '../../features/onboarding/ui/welcome_screen.dart';
import '../../features/plan/domain/adaptation_provider.dart';
import '../../features/plan/ui/adaptation_summary_screen.dart';
import '../../features/plan/ui/plan_overview_screen.dart';
import '../../features/progress/ui/monthly_report_screen.dart';
import '../../features/progress/ui/progress_screen.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../features/subscription/ui/paywall_screen.dart';
import '../../features/subscription/ui/subscription_settings_screen.dart';
import '../../features/workout/ui/home_screen.dart';
import '../../features/workout/ui/live_workout_screen.dart';
import '../../features/workout/ui/session_preview_screen.dart';
import '../../features/workout/ui/workout_summary_screen.dart';
import '../../shared/services/form_check/form_score_calculator.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // Re-run redirects when auth or the profile changes, without rebuilding the router
  // (rebuilding would reset navigation on every state change).
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authStateProvider, (_, __) => refresh.value++)
    ..listen(userProfileProvider, (_, __) => refresh.value++)
    ..onDispose(refresh.dispose);

  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: '/home',
    debugLogDiagnostics: false,
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthenticated = ref.read(authStateProvider).value != null;
      final profile = ref.read(userProfileProvider);
      final onboarding = ref.read(onboardingControllerProvider);

      // 1. Signed out: only the welcome screen and sign-in (the profile is saved per user).
      if (!isAuthenticated) return signedOutRedirect(location);

      final inOnboarding = location.startsWith('/onboarding');
      if (profile.hasValue) {
        final row = profile.value;
        // 2. New user (no profile yet) → onboarding.
        if (row == null && !inOnboarding) return '/onboarding/disclaimer';
        // 3. Accepted an older consent text → consent again (T044).
        if (row != null && needsReconsent(row['consent_version'] as String?) && location != '/onboarding/reconsent') {
          return '/onboarding/reconsent';
        }
      }
      if (location == '/auth' || location == '/onboarding/welcome') return '/home';

      // 4. Disclaimer → consent → quiz order (Constitution II/III).
      return onboardingRedirect(
        location: location,
        disclaimerAccepted: onboarding.disclaimerAccepted,
        consentGiven: onboarding.consentGiven,
        planGenerated: onboarding.result != null,
      );
    },
    routes: [
      // ── Auth ────────────────────────────────────────────────────────────
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),

      // ── Onboarding ──────────────────────────────────────────────────────
      GoRoute(
        path: '/onboarding/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/onboarding/disclaimer',
        builder: (context, state) => const HealthDisclaimerScreen(),
      ),
      GoRoute(
        path: '/onboarding/consent',
        builder: (context, state) => const ConsentScreen(),
      ),
      GoRoute(
        path: '/onboarding/reconsent',
        builder: (context, state) => const ConsentScreen(reconsent: true),
      ),
      GoRoute(
        path: '/onboarding/quiz',
        builder: (context, state) => const OnboardingQuizScreen(),
      ),
      GoRoute(
        path: '/onboarding/generating',
        // `?upgrade=1`: a trial was just started → regenerate as an AI plan (FR-004).
        builder: (context, state) => PlanGenerationScreen(upgrade: state.uri.queryParameters['upgrade'] == '1'),
      ),
      GoRoute(path: '/onboarding/ready', builder: (context, state) => const PlanReadyScreen()),
      GoRoute(
        path: '/onboarding/trial',
        builder: (context, state) => const TrialOfferScreen(),
      ),

      // ── Main shell ──────────────────────────────────────────────────────
      // Home, Gallery (with the exercise list), Progress and Coach share the tab bar (TabShell); every
      // deeper screen opens above it. (Pushing a shell screen from a screen outside the shell, such as
      // the session preview, would build the shell twice and crash.)
      ShellRoute(
        builder: (context, state, child) => TabShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),

          // ── Gallery and library ─────────────────────────────────────────────
          GoRoute(
            path: '/library',
            builder: (context, state) => const GalleryScreen(),
            routes: [
              // The same exercises as a list with search and equipment (before `:exerciseSlug`).
              GoRoute(
                path: 'all',
                pageBuilder: (context, state) =>
                    NoTransitionPage(child: ExerciseListScreen(search: state.uri.queryParameters['search'] == '1')),
              ),
              GoRoute(
                path: ':exerciseSlug',
                parentNavigatorKey: root,
                builder: (context, state) {
                  final slug = state.pathParameters['exerciseSlug']!;
                  return ExerciseDetailScreen(exerciseSlug: slug);
                },
              ),
            ],
          ),

          // ── Progress ────────────────────────────────────────────────────────
          GoRoute(
            path: '/progress',
            builder: (context, state) => const ProgressScreen(),
            routes: [
              GoRoute(
                  path: 'report', parentNavigatorKey: root, builder: (context, state) => const MonthlyReportScreen()),
              GoRoute(path: 'history', parentNavigatorKey: root, builder: (context, state) => const HistoryScreen()),
              GoRoute(path: 'records', parentNavigatorKey: root, builder: (context, state) => const RecordsScreen()),
            ],
          ),

          // ── Coach ───────────────────────────────────────────────────────────
          GoRoute(path: '/coach', builder: (context, state) => const CoachScreen(page: true)),
        ],
      ),

      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),

      GoRoute(path: '/plan', builder: (context, state) => const PlanOverviewScreen()),

      // ── Workout ─────────────────────────────────────────────────────────
      GoRoute(
        path: '/workout/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return LiveWorkoutScreen(sessionId: sessionId, exerciseSlug: state.uri.queryParameters['exercise']);
        },
      ),
      GoRoute(
        path: '/workout/:sessionId/preview',
        builder: (context, state) => SessionPreviewScreen(sessionId: state.pathParameters['sessionId']!),
      ),
      GoRoute(
        path: '/workout/:sessionId/summary',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return WorkoutSummaryScreen(sessionId: sessionId, workoutLogId: state.uri.queryParameters['log']);
        },
      ),

      // ── Form Check ──────────────────────────────────────────────────────
      GoRoute(
        path: '/form-check/:exerciseSlug',
        builder: (context, state) {
          final slug = state.pathParameters['exerciseSlug']!;
          return FormCheckScreen(exerciseSlug: slug);
        },
        routes: [
          GoRoute(
            path: 'summary',
            builder: (context, state) {
              final slug = state.pathParameters['exerciseSlug']!;
              // The form-check screen pushes the computed summary as `extra`.
              return FormSummaryScreen(
                exerciseSlug: slug,
                summary: state.extra! as FormSetSummary,
              );
            },
          ),
        ],
      ),

      // ── Settings ────────────────────────────────────────────────────────
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'subscription',
            builder: (context, state) => const SubscriptionSettingsScreen(),
          ),
          GoRoute(path: 'delete', builder: (context, state) => const DeleteAccountScreen()),
          // Edit onboarding answers (FR-046, T131): the quiz without its language step.
          GoRoute(
            path: 'profile',
            builder: (context, state) => const OnboardingQuizScreen(editProfile: true),
          ),
        ],
      ),

      // ── Paywall ─────────────────────────────────────────────────────────
      GoRoute(
        path: '/paywall',
        // Feature-specific clip and copy: /paywall?feature=form_check|coach|adaptive_plan|general.
        builder: (context, state) =>
            PaywallScreen(feature: PaywallFeature.fromKey(state.uri.queryParameters['feature'])),
      ),

      // ── Friends, recovery, support (FR-049–FR-054) ──────────────────────
      GoRoute(
        path: '/friends',
        builder: (context, state) => FriendsScreen(ranking: state.uri.queryParameters['view'] == 'ranking'),
      ),
      // The Feed tab is gone (FR-048): old links open the friends' workouts.
      GoRoute(path: '/feed', redirect: (_, __) => '/friends'),
      GoRoute(path: '/milestones', builder: (context, state) => const MilestonesScreen()),
      GoRoute(path: '/recovery', builder: (context, state) => const RecoveryScreen()),
      GoRoute(path: '/support', builder: (context, state) => const SupportChatScreen()),
      // Invite links: https://tekto.app/invite/<code> (FR-049).
      GoRoute(path: '/invite/:code', builder: (context, state) => InviteScreen(code: state.pathParameters['code']!)),

      // ── Plan library (Pro, FR-047) ──────────────────────────────────────
      GoRoute(
        path: '/plan/programs',
        builder: (context, state) => const ProgramLibraryScreen(),
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) => ProgramDetailScreen(slug: state.pathParameters['slug']!),
          ),
        ],
      ),

      GoRoute(path: '/plan/why', builder: (context, state) => const PlanWhyScreen()),

      // ── Plan adaptation ─────────────────────────────────────────────────
      GoRoute(
        path: '/plan/adaptation',
        builder: (context, state) => AdaptationSummaryScreen(summary: state.extra! as AdaptationSummary),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text(AppLocalizations.of(context).commonNotFound)),
    ),
  );
}
