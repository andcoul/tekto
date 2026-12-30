// T158, T277 — the full library: every exercise by movement, one row of equipment filters with
// localized labels, a search, and one video at a time to keep offline (FR-013, FR-015, FR-033).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/library/domain/exercise_provider.dart';
import 'package:tekto/features/library/ui/exercise_list_screen.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/features/library/data/video_download_service.dart';
import 'package:tekto/features/library/ui/gallery_screen.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/workout/domain/home_workouts.dart';
import 'package:tekto/shared/widgets/tek.dart';

ExerciseModel _ex(String slug, String name, List<String> equipment, {String muscle = 'lats'}) => ExerciseModel(
      slug: slug, nameEn: name, nameFr: name, equipment: equipment, musclePrimary: [muscle], //
      muscleSecondary: const [], cuesEn: const [], cuesFr: const [], commonMistakesEn: const [],
      commonMistakesFr: const [], formCheckSupported: false, videoFrontUrl: 'v.m3u8', //
    );

final _library = [
  _ex('pull-up', 'Pull-up', ['bodyweight', 'pull_up_bar']),
  _ex('dumbbell-row', 'Dumbbell row', ['dumbbell']),
  _ex('leg-press', 'Leg press', ['machine'], muscle: 'quadriceps'),
];

/// Remembers what was saved and removed.
class _Downloads implements VideoDownloadService {
  final calls = <String>[];

  @override
  Future<void> downloadExercise(ExerciseModel exercise, {required bool isPro}) async =>
      calls.add('save ${exercise.slug}');

  @override
  Future<void> removeDownload(String slug) async => calls.add('remove $slug');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_Downloads> _pump(WidgetTester tester, Locale locale,
    {String at = '/library/all', bool pro = false, Set<String> saved = const {}}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final downloads = _Downloads();
  final router = GoRouter(initialLocation: at, routes: [
    GoRoute(path: '/library', builder: (_, __) => const GalleryScreen()),
    GoRoute(
        path: '/library/all', builder: (_, s) => ExerciseListScreen(search: s.uri.queryParameters['search'] == '1')),
    GoRoute(path: '/library/:slug', builder: (_, s) => Text('exercise ${s.pathParameters['slug']}')),
    GoRoute(path: '/workout/:id', builder: (_, s) => Text('workout ${s.pathParameters['id']}')),
    GoRoute(path: '/paywall', builder: (_, __) => const Text('PAYWALL')),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      exercisesProvider.overrideWith((ref) async => _library),
      entitlementProvider.overrideWith(
          (ref) => Stream.value(pro ? const EntitlementState(isPro: true, isTrial: false) : EntitlementState.free)),
      offlineExercisesProvider.overrideWith((ref) => Stream.value(saved)),
      videoDownloadServiceProvider.overrideWithValue(downloads),
      startWorkoutPathProvider.overrideWithValue('/workout/today'),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  ));
  await tester.pumpAndSettle();
  return downloads;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('equipment filters: those the library has, with labels in the app language', (tester) async {
    await _pump(tester, const Locale('en'));
    for (final label in ['All kit', 'Dumbbells', 'Bodyweight', 'Machines', 'Pull-up bar']) {
      expect(find.widgetWithText(TekChip, label), findsOneWidget, reason: label);
    }
    expect(find.widgetWithText(TekChip, 'Barbell'), findsNothing, reason: 'it would show nothing');
    expect(find.textContaining('_'), findsNothing, reason: 'never a raw key');

    await _pump(tester, const Locale('fr'));
    expect(find.textContaining('Search'), findsNothing);
    expect(find.widgetWithText(TekChip, 'Barre de traction'), findsOneWidget);
  });

  testWidgets('a filter shows only its exercises, and a second tap removes it', (tester) async {
    await _pump(tester, const Locale('en'));
    await _tap(tester, find.byKey(const ValueKey('filter-pull_up_bar')));
    expect(find.text('Pull-up'), findsOneWidget);
    expect(find.text('Dumbbell row'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('filter-pull_up_bar')));
    expect(find.text('Dumbbell row'), findsOneWidget);
  });

  testWidgets('sorted by movement; the search looks at names, muscles and equipment', (tester) async {
    await _pump(tester, const Locale('en'));
    expect(find.text('Legs'), findsOneWidget);
    expect(find.text('Pull'), findsOneWidget);
    expect(find.text('Push'), findsNothing, reason: 'nothing in it');
    for (final (word, shown, hidden) in [
      ('press', 'Leg press', 'Dumbbell row'),
      ('back', 'Dumbbell row', 'Leg press'),
      ('machine', 'Leg press', 'Pull-up'),
    ]) {
      await tester.enterText(find.byType(TextField), word);
      await tester.pumpAndSettle();
      expect(find.text(shown), findsOneWidget, reason: word);
      expect(find.text(hidden), findsNothing, reason: word);
    }
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('No exercise matches that.'), findsOneWidget);
  });

  testWidgets('Pro keeps one video for offline and removes it again', (tester) async {
    final d = await _pump(tester, const Locale('en'), pro: true, saved: {'leg-press'});
    expect(find.text('1 exercise ready offline'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('save-pull-up')));
    await _tap(tester, find.byKey(const ValueKey('save-leg-press')));
    expect(d.calls, ['save pull-up', 'remove leg-press']);
  });

  testWidgets('a free user is told that offline video is Pro', (tester) async {
    final d = await _pump(tester, const Locale('en'));
    expect(find.text('Offline video comes with Pro'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('save-pull-up')));
    expect(find.text('PAYWALL'), findsOneWidget);
    expect(d.calls, isEmpty);
  });

  testWidgets('Train leads into the workout that is waiting', (tester) async {
    await _pump(tester, const Locale('en'));
    await _tap(tester, find.byKey(const ValueKey('library-train')));
    expect(find.text('workout today'), findsOneWidget);
  });

  group('gallery', () {
    Finder tile(String slug) => find.byKey(ValueKey('tile-$slug'));

    testWidgets('a tap opens the photo over the full width, and from there the exercise', (tester) async {
      await _pump(tester, const Locale('en'), at: '/library');
      expect(find.text('3 moves, each one on video'), findsOneWidget);
      final closed = tester.getSize(tile('dumbbell-row')).width;
      await _tap(tester, tile('dumbbell-row'));
      expect(tester.getSize(tile('dumbbell-row')).width, greaterThan(closed * 1.9));
      await _tap(tester, find.widgetWithText(SlantButton, 'Watch the move'));
      expect(find.text('exercise dumbbell-row'), findsOneWidget);
    });

    testWidgets('a movement shows only its photos', (tester) async {
      await _pump(tester, const Locale('en'), at: '/library');
      await _tap(tester, find.byKey(const ValueKey('movement-legs')));
      expect(tile('leg-press'), findsOneWidget);
      expect(tile('pull-up'), findsNothing);
      expect(find.text('1 move, on video'), findsOneWidget);
    });

    testWidgets('the search opens the full library ready to type', (tester) async {
      await _pump(tester, const Locale('en'), at: '/library');
      await tester.tap(find.byTooltip('Search the full library'));
      await tester.pumpAndSettle();
      expect(find.byType(ExerciseListScreen), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isTrue);
    });
  });
}
