// FR-059 — the monthly report is computed on the device from logged workouts, and prints to PDF.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/progress/domain/monthly_report.dart';
import 'package:tekto/features/progress/ui/monthly_report_pdf.dart';
import 'package:tekto/features/progress/ui/monthly_report_screen.dart';

ReportSet _set(int day, String slug, double kg, int reps, Set<String> groups, {int month = 11}) =>
    ReportSet(day: DateTime(2026, month, day, 18), slug: slug, weightKg: kg, reps: reps, groups: groups);

MonthlyReport _november({int? planned = 12, int finished = 11}) => buildMonthlyReport(
      month: DateTime(2026, 11),
      finished: [for (var i = 1; i <= finished; i++) DateTime(2026, 11, i * 2)],
      planned: planned,
      level: 'intermediate',
      sets: [
        _set(30, 'back-squat', 60, 5, {'quads'}, month: 10), // before the month: not counted
        _set(2, 'back-squat', 60, 5, {'quads'}),
        _set(2, 'back-squat', 50, 5, {'quads'}), // lighter set the same day is ignored
        _set(28, 'back-squat', 66, 5, {'quads'}),
        _set(3, 'bench-press', 50, 5, {'chest'}),
        _set(27, 'bench-press', 50, 5, {'chest'}),
        _set(5, 'push-up', 0, 12, {'chest'}), // no weight: work, but no strength line
        _set(1, 'back-squat', 90, 5, {'quads'}, month: 12), // after the month
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('strength compares the best set of the first and last day of the month', () {
    final r = _november();
    expect(r.lifts.map((l) => l.slug), ['back-squat', 'bench-press'], reason: 'most improved first');
    expect(r.lifts.first.fromKg, closeTo(70, 0.01));
    expect(r.lifts.first.toKg, closeTo(77, 0.01));
    expect([r.lifts.first.percent, r.lifts.last.percent, r.liftsUp], [10, 0, 1]);
  });

  test('a lift trained on one day only has no before and after, so it is not shown', () {
    final r = buildMonthlyReport(
        month: DateTime(2026, 11),
        finished: [DateTime(2026, 11, 2)],
        planned: null,
        level: 'beginner',
        sets: [
          _set(2, 'deadlift', 80, 5, {'back'})
        ]);
    expect(r.lifts, isEmpty);
    expect(r.planned, isNull);
  });

  test('muscles: average sets a week against the level range; low ones are flagged', () {
    final r = _november();
    expect((r.targetMin, r.targetMax), (14, 18));
    final chest = r.muscles.firstWhere((m) => m.group == 'chest');
    expect(chest.setsPerWeek, closeTo(3 / (30 / 7), 0.01));
    expect(chest.under, isTrue);
  });

  test('advice: at most three things, and missed sessions come first', () {
    expect(_november().advice.map((a) => a.kind), isNot(contains(AdviceKind.showUp)));
    final missed = _november(finished: 5).advice;
    expect(missed.first.kind, AdviceKind.showUp);
    expect(missed.length, lessThanOrEqualTo(3));
  });

  for (final lang in ['en', 'fr']) {
    test('the PDF is made without a network, with accents ($lang)', () async {
      await initializeDateFormatting(lang);
      final l = lookupAppLocalizations(Locale(lang));
      final text = ReportText(r: _november(), l: l, lang: lang, unit: 'kg', now: DateTime(2026, 12, 2), names: const {
        'back-squat': ('Back squat', 'Squat arrière'),
        'bench-press': ('Bench press', 'Développé couché')
      });
      expect(text.fromTo(_november().lifts.first), lang == 'fr' ? contains('70') : '70 to 77 kg');
      final bytes = await buildReportPdf(text);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    });
  }
}
