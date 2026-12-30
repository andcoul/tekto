// T274 — next goal, the set that reaches it, top weights and week totals on Progress.
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/features/progress/data/progress_repository.dart';
import 'package:tekto/features/progress/domain/lift_goal.dart';

HistoryEntry _h(DateTime at, double kg, int min) => HistoryEntry(
    workoutLogId: '$at', finishedAt: at, sessionNameEn: '', sessionNameFr: '', totalVolumeKg: kg, minutes: min);

void main() {
  test('the goal is the next round number, never the current one', () {
    expect(nextGoal(48, lb: false), (goal: 50, from: 45));
    expect(nextGoal(50, lb: false), (goal: 55, from: 50));
    expect(nextGoal(3, lb: false), (goal: 5, from: 0));
    expect(nextGoal(100, lb: false), (goal: 110, from: 100));
    expect(nextGoal(106, lb: true), (goal: 110, from: 100));
    expect(nextGoal(225, lb: true), (goal: 240, from: 220));
  });

  test('the suggested set reaches the goal with plates that exist, and barely more', () {
    for (final lb in [false, true]) {
      for (var goal = 5; goal <= 400; goal += 5) {
        final s = setForGoal(goal, lb: lb);
        final max = s.weight * (1 + s.reps / 30);
        expect(max, greaterThanOrEqualTo(goal - 1e-6), reason: '$goal');
        expect(s.weight % (lb ? 5 : 2.5), 0);
        expect(s.reps, inInclusiveRange(5, 12));
      }
    }
    expect(setForGoal(50, lb: false), (reps: 10, weight: 37.5));
  });

  test('top weights round down and go down as the reps go up', () {
    expect([
      for (final r in [5, 8, 10, 12]) topWeight(48, r, lb: false)
    ], [
      40,
      37.5,
      35,
      32.5
    ]);
    expect([
      for (final r in [5, 8, 10, 12]) topWeight(27.9, r, lb: false)
    ], [
      23,
      22,
      20,
      19
    ]);
    expect(topWeight(1, 12, lb: false), 1, reason: 'never zero');
  });

  test('weeks start on Monday, oldest first, empty weeks included, across a new year', () {
    final now = DateTime(2027, 1, 1, 9); // a Friday
    final w = weekTotals([
      _h(DateTime(2026, 12, 28, 0, 1), 100, 30),
      _h(DateTime(2026, 12, 27, 23, 59), 50, 20),
      _h(DateTime(2026, 12, 10), 10, 5),
      _h(DateTime(2026, 11, 1), 999, 99),
    ], now, 4);
    expect([
      for (final x in w) x.start
    ], [
      for (final d in [7, 14, 21, 28]) DateTime(2026, 12, d)
    ]);
    expect([for (final x in w) x.kg], [10, 0, 50, 100]);
    expect(w.last.workouts, 1);
    expect(w.last.minutes, 30);
  });
}
