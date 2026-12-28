// The real router: deeper screens open from any screen, inside or outside the tab shell, and lead back.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/router/app_router.dart';
import 'package:tekto/features/auth/data/user_profile_provider.dart';
import 'package:tekto/features/auth/data/auth_service.dart';
import 'package:tekto/features/library/domain/exercise_provider.dart';
import 'package:tekto/features/library/ui/exercise_detail_screen.dart';
import 'package:tekto/features/onboarding/domain/onboarding_gate.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/workout/domain/live_session.dart';
import 'package:tekto/features/workout/domain/workout_providers.dart';
import 'package:tekto/features/workout/ui/session_preview_screen.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/services/local_db/database.dart' hide User;
import 'package:tekto/shared/widgets/photo_focus.dart';

import '../helpers/workout_fixtures.dart';

void main() {
  testWidgets('an exercise opens from the session preview and goes back to it', (tester) async {
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() => seedWorkoutFixture(db));

    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      currentUserIdProvider.overrideWithValue(kUserId),
      authStateProvider.overrideWith((ref) => Stream.value(const User(
          id: kUserId, appMetadata: {}, userMetadata: {}, aud: 'authenticated', createdAt: '2026-01-01T00:00:00Z'))),
      userProfileProvider.overrideWith((ref) async => {'id': kUserId, 'consent_version': kConsentVersion}),
      activePlanProvider.overrideWith((ref) => Stream.value(fixturePlan())),
      isOnlineProvider.overrideWith((ref) => Stream.value(false)),
      userPrefsProvider.overrideWith((ref) async => const UserPrefs()),
      exercisesProvider.overrideWith((ref) async => [
            const ExerciseModel(
              slug: 'goblet-squat',
              nameEn: 'Goblet Squat',
              nameFr: 'Goblet Squat',
              equipment: ['dumbbell'],
              musclePrimary: ['quadriceps'],
              muscleSecondary: [],
              cuesEn: ['Sit down between your hips.'],
              cuesFr: [],
              commonMistakesEn: [],
              commonMistakesFr: [],
              videoFrontUrl: 'v.mp4',
              formCheckSupported: false,
            ),
          ]),
    ]);
    addTearDown(container.dispose);
    final router = container.listen(appRouterProvider, (_, __) {}).read();
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    router.push('/workout/$kSessionId/preview');
    await settle();
    expect(find.byType(SessionPreviewScreen), findsOneWidget);

    await tester.tap(find.text('Goblet Squat'));
    await settle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ExerciseDetailScreen), findsOneWidget);
    expect(find.text('Sit down between your hips.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back').last);
    await settle();
    expect(find.byType(ExerciseDetailScreen), findsNothing);
    expect(find.byType(SessionPreviewScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  test('a clip is drawn as large as the frame allows, with the whole movement inside', () {
    const box = Size(375, 440);
    for (final slug in ['bench-press', 'deadlift', 'overhead-press', 'unknown']) {
      final r = clipRect(slug, box, 9 / 16, top: 44, bottom: 58);
      expect(r.width, lessThanOrEqualTo(box.width + 0.01), reason: slug);
      expect(r.width, closeTo(375, 0.01), reason: slug);
      expect(r.top, lessThanOrEqualTo(0), reason: '$slug: reaches the top edge');
    }
    expect(clipRect('bench-press', box, 9 / 16, top: 44, bottom: 58).width, closeTo(375, 0.01));
    // The short player on the exercise page: hands and feet of a standing movement stay in view.
    final r = clipRect('overhead-press', const Size(375, 357), 9 / 16, top: 44, bottom: 58, whole: true);
    expect(r.top + r.height * .05, greaterThanOrEqualTo(44));
    expect(r.top + r.height * .88, lessThanOrEqualTo(357 - 58));
  });
}
