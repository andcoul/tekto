import 'dart:math' as math;

import '../data/progress_repository.dart';

// All values are in the user's unit; [lb] picks the usual plate steps (T274). Same formula as the
// estimated max itself: max = weight × (1 + reps / 30).

double _step(bool lb) => lb ? 5 : 2.5;

/// The next round number above an estimated max: every 5 kg (10 lb), every 10 kg (20 lb) for heavy lifts.
({int goal, int from}) nextGoal(int max, {required bool lb}) {
  final step = (max >= (lb ? 200 : 100) ? 10 : 5) * (lb ? 2 : 1);
  final from = max ~/ step * step;
  return (goal: from + step, from: from);
}

/// The set of 5 to 12 reps, with a weight that can be loaded, that just reaches [goal].
({int reps, double weight}) setForGoal(int goal, {required bool lb}) {
  final step = _step(lb);
  ({int reps, double weight})? best;
  var over = double.infinity;
  for (var reps = 5; reps <= 12; reps++) {
    final weight = (goal / (1 + reps / 30) / step - 1e-9).ceil() * step;
    final extra = weight * (1 + reps / 30) - goal;
    if (extra < over - 1e-9) {
      over = extra;
      best = (reps: reps, weight: weight);
    }
  }
  return best!;
}

/// The heaviest weight for [reps] at an estimated max of [max], in steps that can be loaded. Light
/// lifts go by single units, or neighbouring rep counts would show the same weight.
double topWeight(double max, int reps, {required bool lb}) {
  final step = max < (lb ? 90 : 40) ? 1.0 : _step(lb);
  return math.max(step, (max / (1 + reps / 30) / step + 1e-9).floor() * step);
}

/// One week of training, Monday first.
class WeekTotal {
  const WeekTotal(this.start, {required this.workouts, required this.minutes, required this.kg});
  final DateTime start;
  final int workouts, minutes;
  final double kg;
}

/// The last [count] weeks up to this one, oldest first; weeks without a workout are zero.
List<WeekTotal> weekTotals(List<HistoryEntry> history, DateTime now, int count) => [
      for (var i = count - 1; i >= 0; i--)
        () {
          final start = DateTime(now.year, now.month, now.day - (now.weekday - 1) - 7 * i);
          final end = DateTime(start.year, start.month, start.day + 7);
          final of = history.where((h) => !h.finishedAt.isBefore(start) && h.finishedAt.isBefore(end));
          return WeekTotal(start,
              workouts: of.length,
              minutes: of.fold(0, (sum, h) => sum + (h.minutes ?? 0)),
              kg: of.fold(0, (sum, h) => sum + h.totalVolumeKg));
        }(),
    ];
