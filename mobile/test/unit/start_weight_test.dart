// FR-057, FR-060 — today's start weight and the reason shown beside "Last time".
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/features/workout/domain/live_session.dart';

void main() {
  const last = LastSet(weightKg: 60, reps: 6);
  ({double? startKg, WeightReason? reason}) start(
          {LastSet? from = last,
          double? plan = 50,
          bool adapted = false,
          bool lighter = false,
          bool wasLighter = false}) =>
      startWeight(last: from, suggestedKg: plan, adapted: adapted, lighterWeek: lighter, lastWasLighter: wasLighter);

  test('no history: the plan value, with no reason to explain', () {
    expect(start(from: null), (startKg: 50.0, reason: null));
  });
  test('history wins over an older plan value', () {
    expect(start(), (startKg: 60.0, reason: WeightReason.same));
  });
  test('a plan adapted after that workout decides, up or down', () {
    expect(start(plan: 62.5, adapted: true), (startKg: 62.5, reason: WeightReason.higher));
    expect(start(plan: 55, adapted: true), (startKg: 55.0, reason: WeightReason.lower));
  });
  test('a lighter week starts at 90 %, once', () {
    final first = start(lighter: true);
    expect(first.startKg, closeTo(54, 1.3));
    expect(first.reason, WeightReason.lighterWeek);
    expect(start(lighter: true, wasLighter: true).startKg, 60, reason: 'already reduced last time');
  });
}
