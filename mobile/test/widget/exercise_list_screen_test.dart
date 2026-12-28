// T158 — library equipment filter uses the FR-001 vocabulary with localized labels (FR-013, FR-033).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/library/domain/exercise_provider.dart';
import 'package:tekto/features/library/ui/exercise_list_screen.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/widgets/tek.dart';

ExerciseModel _ex(String slug, String name, List<String> equipment) => ExerciseModel(
      slug: slug, nameEn: name, nameFr: name, equipment: equipment, musclePrimary: const ['lats'], //
      muscleSecondary: const [], cuesEn: const [], cuesFr: const [], commonMistakesEn: const [],
      commonMistakesFr: const [], formCheckSupported: false,
    );

final _library = [
  _ex('pull-up', 'Pull-up', ['bodyweight', 'pull_up_bar']),
  _ex('dumbbell-row', 'Dumbbell row', ['dumbbell']),
  _ex('leg-press', 'Leg press', ['machine']),
];

Future<void> _pump(WidgetTester tester, Locale locale) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [exercisesProvider.overrideWith((ref) async => _library)],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ExerciseListScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _openFilter(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('library-filter')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('equipment filters cover the FR-001 vocabulary with English labels', (tester) async {
    await _pump(tester, const Locale('en'));
    await _openFilter(tester);
    for (final label in [
      'Barbell', 'Dumbbells', 'Cable', 'Machines', 'Bands', 'Pull-up bar', 'Dip station', 'Bench', //
      'Smith machine', 'Trap bar', 'Suspension', 'Bodyweight',
    ]) {
      expect(find.widgetWithText(TekChip, label), findsOneWidget, reason: label);
    }
    expect(find.textContaining('_'), findsNothing, reason: 'never a raw key');
  });

  testWidgets('filtering by pull-up bar or machines shows only those exercises', (tester) async {
    await _pump(tester, const Locale('en'));
    await _openFilter(tester);
    await _tap(tester, 'filter-pull_up_bar');
    expect(find.text('Show 1 exercise'), findsOneWidget, reason: 'the button says what it will show');
    await _tap(tester, 'filter-show');
    expect(find.text('Pull-up'), findsOneWidget);
    expect(find.text('Dumbbell row'), findsNothing);

    // The active filter is a chip on the page; tapping it removes it.
    await tester.tap(find.widgetWithText(TekChip, 'Pull-up bar'));
    await tester.pumpAndSettle();
    await _openFilter(tester);
    await _tap(tester, 'filter-machine');
    await _tap(tester, 'filter-show');
    expect(find.text('Leg press'), findsOneWidget);
    expect(find.text('Pull-up'), findsNothing);
  });

  testWidgets('without a filter: one shelf per muscle; search narrows to a list', (tester) async {
    await _pump(tester, const Locale('en'));
    expect(find.byKey(const ValueKey('muscle-back')), findsOneWidget);
    expect(find.text('All 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'press');
    await tester.pumpAndSettle();
    expect(find.text('Leg press'), findsOneWidget);
    expect(find.text('Dumbbell row'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No exercises found.'), findsOneWidget);
  });

  testWidgets('filters and the search hint are in French for French users', (tester) async {
    await _pump(tester, const Locale('fr'));
    expect(find.textContaining('Search'), findsNothing);
    await _openFilter(tester);
    for (final label in ['Dos', 'Élastiques', 'Barre de traction', 'Banc']) {
      expect(find.widgetWithText(TekChip, label), findsOneWidget, reason: label);
    }
  });
}
