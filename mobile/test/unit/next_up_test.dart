// T273 — what Home offers on a rest day.
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/features/plan/domain/next_up.dart';
import 'package:tekto/features/plan/domain/plan_week_provider.dart';
import 'package:tekto/shared/services/local_db/database.dart';

PlanDay _d(String id, int day) => (
      session: Session(
          id: id,
          planId: 'p',
          weekNumber: 1,
          dayOfWeek: day,
          nameEn: id,
          nameFr: id,
          muscleGroups: '[]',
          createdAt: DateTime(2026)),
      exercises: const [],
    );

void main() {
  final week = [_d('mon', 1), _d('wed', 3), _d('fri', 5)], after = [_d('mon2', 1), _d('wed2', 3)];

  test('the next open day, skipping a session done early', () {
    expect(nextUp(week, after, {'mon'}, 2)!.day.session.id, 'wed');
    final n = nextUp(week, after, {'mon', 'wed'}, 2)!;
    expect((n.day.session.id, n.when), ('fri', NextWhen.thisWeek));
  });

  test('nothing left ahead: the one that was missed, then next week, then nothing', () {
    final missed = nextUp(week, after, {'mon', 'fri'}, 6)!;
    expect((missed.day.session.id, missed.when), ('wed', NextWhen.missed));
    final next = nextUp(week, after, {'mon', 'wed', 'fri', 'mon2'}, 7)!;
    expect((next.day.session.id, next.when), ('wed2', NextWhen.nextWeek));
    expect(nextUp(week, const [], {'mon', 'wed', 'fri'}, 7), isNull);
  });
}
