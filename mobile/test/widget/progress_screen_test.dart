// T117 — written before the progress screen (FR-039, FR-040, FR-041). Offline: every value comes
// from the device DB; the fake API fails on any network use.
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/progress/ui/progress_screen.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';

import '../helpers/workout_fixtures.dart';
import '../unit/progress_repository_test.dart' show kNow, seedHistory;

class _OfflineApi implements TektoDioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('network used while offline: ${invocation.memberName}');
}

void main() {
  late AppDatabase db;
  late SyncQueue queue;

  Future<void> setUpDb({String unit = 'kg'}) async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await seedHistory(db);
    if (unit != 'kg') {
      await (db.update(db.users)..where((u) => u.id.equals(kUserId))).write(UsersCompanion(unit: Value(unit)));
    }
    queue = SyncQueue(db: db, dio: _OfflineApi(), connectivityChanges: const Stream<List<ConnectivityResult>>.empty());
  }

  tearDown(() async {
    queue.dispose();
    await db.close().timeout(const Duration(seconds: 5), onTimeout: () {});
  });

  Future<void> pump(WidgetTester tester, {bool pro = false, String initial = '/progress'}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: initial, routes: [
      GoRoute(path: '/progress', builder: (_, __) => const ProgressScreen()),
      GoRoute(path: '/progress/history', builder: (_, __) => const HistoryScreen()),
      GoRoute(path: '/progress/records', builder: (_, __) => const RecordsScreen()),
      GoRoute(path: '/paywall', builder: (_, __) => const Text('PAYWALL')),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        syncQueueProvider.overrideWithValue(queue),
        currentUserIdProvider.overrideWithValue(kUserId),
        clockProvider.overrideWithValue(() => kNow),
        entitlementProvider.overrideWith(
            (ref) => Stream.value(pro ? const EntitlementState(isPro: true, isTrial: false) : EntitlementState.free)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await settle(tester);
  }

  testWidgets('history: finished workouts with their volume; free users see the last 4 weeks', (tester) async {
    await setUpDb();
    await pump(tester, initial: '/progress/history');
    expect(find.text('Full Body A'), findsOneWidget);
    expect(find.textContaining('376 kg'), findsOneWidget);
    expect(find.text('Free accounts see the last 4 weeks. Pro shows everything.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Pro sees the full history', (tester) async {
    await setUpDb();
    await pump(tester, pro: true, initial: '/progress/history');
    expect(find.text('Full Body A'), findsNWidgets(2));
    expect(find.text('Free accounts see the last 4 weeks. Pro shows everything.'), findsNothing);
    await unmount(tester);
  });

  testWidgets('records: best weight × reps and e1RM per exercise', (tester) async {
    await setUpDb();
    await pump(tester, initial: '/progress/records');
    expect(find.text('Goblet Squat'), findsOneWidget);
    expect(find.text('22 kg × 8'), findsOneWidget);
    expect(find.textContaining('27.9 kg'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('top: the estimated max, the next goal with the set that reaches it, and top weights, from one workout',
      (tester) async {
    await setUpDb();
    await pump(tester);
    expect(find.text('28 kg', findRichText: true), findsOneWidget); // 22 kg × 8
    await show(tester, '2 kg to go');
    expect(find.text('30 kg', findRichText: true), findsOneWidget);
    expect(find.text('6 reps at 25 kg would get you there.'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('weeks: this week first, and a tap on a bar shows that week', (tester) async {
    await setUpDb();
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('week-bar-3')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Total lifted'), findsOneWidget);
    expect(find.text('376 kg'), findsOneWidget);
    expect(find.text('1 workout, 45 min'), findsOneWidget);
    expect(find.byKey(const ValueKey('week-bar-4')), findsNothing, reason: 'free: 4 weeks');
    await tester.ensureVisible(find.byKey(const ValueKey('week-bar-2')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('week-bar-2')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Week of Nov 2'), findsOneWidget);
    expect(find.text('No workouts, 0 min'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('volume: weekly sets per muscle; free gets a non-blocking Pro card instead of balance', (tester) async {
    await setUpDb();
    await pump(tester);
    await show(tester, 'Quads');
    expect(find.bySemanticsLabel(RegExp('Quads: 2 sets')), findsOneWidget);
    await show(tester, 'Tekto Pro shows your full history and muscle balance.');
    expect(find.text('Tekto Pro shows your full history and muscle balance.'), findsOneWidget);
    expect(find.textContaining('Push '), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    await unmount(tester);
  });

  testWidgets('volume: Pro sees push:pull muscle balance', (tester) async {
    await setUpDb();
    await pump(tester, pro: true);
    await show(tester, 'Push 1, pull 0');
    expect(find.text('Push 1, pull 0'), findsOneWidget);
    expect(find.text('Tekto Pro shows your full history and muscle balance.'), findsNothing);
    await unmount(tester);
  });

  testWidgets('body weight: logged in the user unit, stored in kg', (tester) async {
    await setUpDb(unit: 'lb');
    await pump(tester);
    await show(tester, 'Body weight');
    await tester.tap(find.byKey(const ValueKey('weight-row')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('body-weight-input')), '176');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await settle(tester);
    expect(find.text('176 lb'), findsOneWidget);
    final stored = (await tester.runAsync(() => db.select(db.bodyWeightEntries).getSingle()))!;
    expect(stored.weightKg, closeTo(79.83, 0.01));
    await unmount(tester);
  });
}

Future<void> show(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
  await tester.pump();
}

/// Lets Drift reads/writes finish on the real event loop, then rebuilds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}
