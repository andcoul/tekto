import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../shared/widgets/look.dart' show LookPhoto;
import '../../plan/domain/next_up.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/domain/plan_week_provider.dart';
import 'workout_providers.dart';

/// One workout as Home shows it.
class HomeWorkout {
  const HomeWorkout({required this.day, required this.done, required this.today, this.next});
  final PlanDay day;
  final bool done, today;

  /// Set on the workout offered on a rest day.
  final NextWhen? next;

  String get id => day.session.id;

  /// Waiting to be done: today's, or the one offered on a rest day.
  bool get open => !done && (today || next != null);

  /// Training sets per muscle group, most first.
  List<String> get groups {
    final sets = <String, int>{};
    for (final e in day.exercises) {
      for (final g in slotGroups(e)) {
        sets[g] = (sets[g] ?? 0) + e.slot.sets;
      }
    }
    return sets.keys.toList()..sort((a, b) => sets[b]!.compareTo(sets[a]!));
  }

  int get sets => day.exercises.fold(0, (sum, e) => sum + e.slot.sets);

  /// The equipment picture of the workout: what its first exercise is done with.
  String get photo => equipmentPhoto(day.exercises.firstOrNull?.slot.exerciseSlug);
}

/// Picture for a workout or a plan that starts with [slug].
String equipmentPhoto(String? slug) {
  bool has(String words) => slug != null && RegExp(words).hasMatch(slug);
  return LookPhoto.asset(has('kettlebell|goblet')
      ? 'kettlebells'
      : has('cable|band|rope|pulldown|face-pull|pallof')
          ? 'ropes'
          : has('barbell|preacher|reverse-curl|leg-curl|leg-press|leg-extension|machine|smith')
              ? 'bar-floor'
              : has('push-up|pull-up|chin-up|dip|plank|crunch|sit-up|twist|hanging|suspension|inverted|bodyweight'
                      '|glute-bridge|calf-raise|rollout|single-leg-hip')
                  ? 'rings'
                  : has('dumbbell|curl|raise|fly|arnold|skull|triceps-ext|curtsy|bulgarian|rdl')
                      ? 'dumbbells'
                      : 'bar-floor');
}

/// The week on Home. [lead] is the workout to do now: today's, or the next one on a rest day.
class HomeWeekState {
  const HomeWeekState({required this.workouts, required this.week, required this.lead});

  /// This week's workouts, and the next one when it is in the following week.
  final List<HomeWorkout> workouts;
  final List<HomeWorkout> week;
  final HomeWorkout? lead;
}

/// Null while it loads or when there is no plan. Read from the device, so it works offline.
final homeWeekProvider = Provider.autoDispose<HomeWeekState?>((ref) {
  final now = ref.watch(clockProvider)();
  final plan = ref.watch(activePlanProvider).value;
  if (plan == null) return null;
  final key = (planId: plan.id, week: plan.currentWeek), after = (planId: plan.id, week: plan.currentWeek + 1);
  final week = ref.watch(planWeekProvider(key)).value, following = ref.watch(planWeekProvider(after)).value;
  final done = ref.watch(doneSessionsProvider(key)).value, early = ref.watch(doneSessionsProvider(after)).value;
  if (week == null || following == null || done == null || early == null) return null;

  final rest = week.every((d) => d.session.dayOfWeek != now.weekday);
  final next = rest ? nextUp(week, following, {...done, ...early}, now.weekday) : null;
  final workouts = [
    for (final (i, d) in [...week, if (next?.when == NextWhen.nextWeek) next!.day].indexed)
      HomeWorkout(
        day: d,
        done: done.contains(d.session.id),
        today: i < week.length && d.session.dayOfWeek == now.weekday,
        next: next?.day.session.id == d.session.id ? next!.when : null,
      ),
  ];
  return HomeWeekState(
    workouts: workouts,
    week: workouts.take(week.length).toList(),
    lead: workouts.where((w) => w.today || w.next != null).firstOrNull ?? workouts.lastOrNull,
  );
});

/// Where "start a workout" leads from the tab bar and the library: straight into the workout that is
/// waiting, else to the plan, or to Home while there is no plan.
final startWorkoutPathProvider = Provider.autoDispose<String>((ref) {
  final lead = ref.watch(homeWeekProvider)?.lead;
  if (lead != null && lead.open) return '/workout/${lead.id}';
  return ref.watch(activePlanProvider).value == null ? '/home' : '/plan';
});
