/// The monthly report (FR-059), computed on the device from logged workouts. Pure.
library;

/// One logged working set.
class ReportSet {
  const ReportSet(
      {required this.day, required this.slug, required this.weightKg, required this.reps, this.groups = const {}});
  final DateTime day;
  final String slug;
  final double weightKg;
  final int reps;

  /// Muscle groups the exercise trains first.
  final Set<String> groups;
}

/// Estimated one-rep max of a lift at the start and the end of the month.
class LiftChange {
  const LiftChange({required this.slug, required this.fromKg, required this.toKg});
  final String slug;
  final double fromKg, toKg;

  int get percent => ((toKg / fromKg - 1) * 100).round();
  bool get up => percent > 0;
}

class MuscleWork {
  const MuscleWork({required this.group, required this.setsPerWeek, required this.under});
  final String group;
  final double setsPerWeek;

  /// Below the level's weekly minimum; only large muscles are judged.
  final bool under;
}

enum AdviceKind { addSets, keepClimbing, holdWeight, showUp }

/// One thing to do next month; [subject] is a muscle group or an exercise slug.
class Advice {
  const Advice(this.kind, [this.subject]);
  final AdviceKind kind;
  final String? subject;
}

class MonthlyReport {
  const MonthlyReport({
    required this.month,
    required this.finished,
    required this.planned,
    required this.lifts,
    required this.muscles,
    required this.targetMin,
    required this.targetMax,
    required this.advice,
  });

  /// First day of the month.
  final DateTime month;
  final int finished;

  /// Null when the plan of that month is not on the device.
  final int? planned;
  final List<LiftChange> lifts;
  final List<MuscleWork> muscles;
  final int targetMin, targetMax;
  final List<Advice> advice;

  int get liftsUp => lifts.where((l) => l.up).length;
}

/// Weekly sets per muscle by level; the same bounds as the plan validator (FR-002a).
({int min, int max}) weeklySetRange(String level) => switch (level) {
      'beginner' => (min: 10, max: 14),
      'advanced' => (min: 16, max: 22),
      _ => (min: 14, max: 18),
    };

/// Muscles with a weekly minimum; smaller ones also work as helpers and are not judged.
const kJudgedGroups = {'chest', 'back', 'shoulders', 'quads', 'hamstrings', 'glutes'};

double _e1rm(ReportSet s) => s.weightKg * (1 + s.reps / 30);

/// Builds the report of [month] from every set logged up to its end. [finished] holds the days of
/// the workouts finished that month.
MonthlyReport buildMonthlyReport({
  required DateTime month,
  required List<DateTime> finished,
  required int? planned,
  required List<ReportSet> sets,
  required String level,
}) {
  final start = DateTime(month.year, month.month), end = DateTime(month.year, month.month + 1);
  final range = weeklySetRange(level);
  final inMonth = sets.where((s) => !s.day.isBefore(start) && s.day.isBefore(end)).toList();

  // Strength: the best set of the first and of the last day the lift was trained this month.
  final byLift = <String, Map<DateTime, double>>{};
  for (final s in inMonth) {
    if (s.weightKg <= 0 || s.reps <= 0) continue;
    final day = DateTime(s.day.year, s.day.month, s.day.day);
    final days = byLift[s.slug] ??= {};
    final v = _e1rm(s);
    if (v > (days[day] ?? 0)) days[day] = v;
  }
  final lifts = <LiftChange>[];
  final counts = <String, int>{};
  for (final MapEntry(key: slug, value: days) in byLift.entries) {
    if (days.length < 2) continue;
    final order = days.keys.toList()..sort();
    lifts.add(LiftChange(slug: slug, fromKg: days[order.first]!, toKg: days[order.last]!));
    counts[slug] = days.length;
  }
  lifts.sort((a, b) => b.percent.compareTo(a.percent));

  // Muscles: average over the weeks trained in the month, from the first workout when the user
  // started during it.
  final startedBefore = sets.any((s) => s.day.isBefore(start));
  final first = inMonth.isEmpty ? start : inMonth.map((s) => s.day).reduce((a, b) => a.isBefore(b) ? a : b);
  final from = startedBefore ? start : DateTime(first.year, first.month, first.day);
  final days =
      DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
  final weeks = days < 7 ? 1.0 : days / 7;
  final perGroup = <String, int>{};
  for (final s in inMonth) {
    for (final g in s.groups) {
      perGroup[g] = (perGroup[g] ?? 0) + 1;
    }
  }
  final muscles = [
    for (final MapEntry(key: g, value: n) in perGroup.entries)
      MuscleWork(group: g, setsPerWeek: n / weeks, under: kJudgedGroups.contains(g) && (n / weeks).round() < range.min),
  ]..sort((a, b) => b.setsPerWeek.compareTo(a.setsPerWeek));

  final under = muscles.where((m) => m.under).toList().reversed;
  final climbing = lifts.where((l) => l.up).firstOrNull;
  final level0 = lifts.where((l) => !l.up).lastOrNull;
  final advice = [
    if (planned != null && planned > 0 && finished.length / planned < 0.75) const Advice(AdviceKind.showUp),
    if (under.isNotEmpty) Advice(AdviceKind.addSets, under.first.group),
    if (climbing != null) Advice(AdviceKind.keepClimbing, climbing.slug),
    if (level0 != null) Advice(AdviceKind.holdWeight, level0.slug),
  ].take(3).toList();

  return MonthlyReport(
    month: start,
    finished: finished.length,
    planned: planned == null ? null : (planned < finished.length ? finished.length : planned),
    lifts: lifts,
    muscles: muscles,
    targetMin: range.min,
    targetMax: range.max,
    advice: advice,
  );
}
