// T205 — Pro surfaces without a widget test until analyze run 11 (Constitution V: every paywall
// surface; FR-051 recovery on Home, FR-052 focus muscles).
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/onboarding/ui/focus_muscles_picker.dart';
import 'package:tekto/features/recovery/data/local_training_history.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/subscription/domain/pro_offers.dart';
import 'package:tekto/features/subscription/ui/paywall_screen.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/workout/domain/workout_controller.dart';
import 'package:tekto/features/workout/ui/home_screen.dart';
import 'package:tekto/shared/services/local_db/database.dart';

import '../helpers/workout_fixtures.dart';

class _Workout extends WorkoutController {
  _Workout(this.active);
  final bool active;
  @override
  WorkoutState build() => WorkoutState(isWorkoutActive: active);
}

Widget _localized(Widget child) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

/// Lets drift's stream-closing timers run before the test ends.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

Future<void> _pumpHost(WidgetTester tester, {required bool workoutActive}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.runAsync(() => seedWorkoutFixture(db));
  final router = GoRouter(initialLocation: '/home', routes: [
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/workout/:id', builder: (_, __) => const Scaffold(body: Text('WORKOUT'))),
    GoRoute(path: '/paywall', builder: (_, __) => const Scaffold(body: Text('FULL PAYWALL'))),
    GoRoute(path: '/recovery', builder: (_, __) => const Scaffold(body: Text('RECOVERY'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      currentUserIdProvider.overrideWithValue(kUserId),
      clockProvider.overrideWithValue(() => kWednesday),
      activePlanProvider.overrideWith((ref) => Stream.value(fixturePlan())),
      unseenAdaptationProvider.overrideWith((ref) => Stream.value(null)),
      entitlementProvider.overrideWith((ref) => Stream.value(EntitlementState.free)),
      workoutControllerProvider.overrideWith(() => _Workout(workoutActive)),
      recoveryProvider.overrideWith((ref) async => const {}),
      proOffersProvider
          .overrideWith((ref) async => const [ProOffer(isAnnual: true, priceString: '79,99 €', price: 79.99)]),
      isOnlineProvider.overrideWith((ref) => Stream.value(true)),
      proPurchaseProvider.overrideWithValue((_) async {}),
      proRestoreProvider.overrideWithValue(() async {}),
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

void main() {
  group('recovery card (FR-051)', () {
    testWidgets('free user: the card opens the full paywall and Home stays usable', (tester) async {
      await _pumpHost(tester, workoutActive: false);
      expect(find.widgetWithText(ElevatedButton, 'Start workout'), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const ValueKey('recovery-card')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('recovery-card')));
      await tester.pumpAndSettle();
      expect(find.text('FULL PAYWALL'), findsOneWidget);
      expect(find.text('RECOVERY'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('free user during a workout: bottom-sheet paywall, the screen behind stays visible', (tester) async {
      await _pumpHost(tester, workoutActive: true);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('recovery-card')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('recovery-card')));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(BottomSheet), matching: find.byType(PaywallView)), findsOneWidget);
      expect(find.text('FULL PAYWALL'), findsNothing);
      expect(find.text('Full Body A'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('focus muscles (FR-052)', () {
    Future<List<String>> pumpPicker(WidgetTester tester, {required bool isPro}) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final selected = <String>[];
      await tester.pumpWidget(_localized(StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: SingleChildScrollView(
              child: FocusMusclesPicker(
            isPro: isPro,
            selected: List.of(selected),
            onToggle: (g) => setState(() => selected.contains(g) ? selected.remove(g) : selected.add(g)),
          )),
        ),
      )));
      await tester.pumpAndSettle();
      return selected;
    }

    testWidgets('free user: can pick, sees a non-blocking Pro note, no paywall', (tester) async {
      final selected = await pumpPicker(tester, isPro: false);
      expect(find.byKey(const ValueKey('focus-pro-note')), findsOneWidget);
      expect(find.text('Your focus muscles shape your plan with Pro.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('focus-glutes')));
      await tester.pumpAndSettle();
      expect(selected, ['glutes']);
      expect(find.byType(PaywallView), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('Pro user: no note', (tester) async {
      await pumpPicker(tester, isPro: true);
      expect(find.byKey(const ValueKey('focus-pro-note')), findsNothing);
    });
  });
}
