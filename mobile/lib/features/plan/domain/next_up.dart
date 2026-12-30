import 'plan_week_provider.dart';

enum NextWhen { thisWeek, missed, nextWeek }

/// What to train next, seen from a rest day (T273).
typedef NextUp = ({PlanDay day, NextWhen when});

/// The next open session after [weekday] this week, else the first one still open from earlier this
/// week, else the first of [following]. Sessions done early are skipped. Null at the end of the plan.
NextUp? nextUp(List<PlanDay> week, List<PlanDay> following, Set<String> done, int weekday) {
  List<PlanDay> open(List<PlanDay> days) => days.where((d) => !done.contains(d.session.id)).toList()
    ..sort((a, b) => a.session.dayOfWeek.compareTo(b.session.dayOfWeek));
  final now = open(week);
  for (final d in now) {
    if (d.session.dayOfWeek > weekday) return (day: d, when: NextWhen.thisWeek);
  }
  if (now.where((d) => d.session.dayOfWeek < weekday).firstOrNull case final d?) return (day: d, when: NextWhen.missed);
  final next = open(following).firstOrNull;
  return next == null ? null : (day: next, when: NextWhen.nextWeek);
}
