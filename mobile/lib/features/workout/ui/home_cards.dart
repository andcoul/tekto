// The parts of Home under the photo: what comes first in the workout, the coach's line and the
// workouts of the week.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../coach/ui/coach_launcher.dart';
import '../../plan/domain/next_up.dart';
import '../domain/home_workouts.dart';
import '../domain/live_session.dart';
import '../../../shared/utils/names.dart';

/// Title and quiet line of a workout: "Full body, squat first" is "Full body" and "Squat first".
(String, String?) cardTitle((String, String?) name) {
  final (title, focus) = name;
  final comma = title.indexOf(', ');
  if (focus != null || comma < 0) return name;
  final rest = title.substring(comma + 2);
  return (title.substring(0, comma), rest[0].toUpperCase() + rest.substring(1));
}

/// "Next workout: Friday", "Still to do from Monday" or "Next week, Monday".
String nextLabel(AppLocalizations l, int weekday, NextWhen when, int today, String lang) {
  final name = weekdayName(weekday, lang), day = lang == 'en' ? name : name.toLowerCase();
  return switch (when) {
    NextWhen.thisWeek => l.homeNextUp(weekday == today + 1 ? l.homeTomorrow : day),
    NextWhen.missed => l.homeNextMissed(day),
    NextWhen.nextWeek => today == 7 && weekday == 1 ? l.homeNextUp(l.homeTomorrow) : l.homeNextWeek(day),
  };
}

/// "Quads, glutes and hamstrings" from muscle groups.
String muscleNames(AppLocalizations l, List<String> groups, String lang) {
  final names = [for (final g in groups) muscleGroupLabel(g, lang).toLowerCase()];
  if (names.isEmpty) return '';
  final all = names.length == 1 ? names.single : l.homeAnd(names.take(names.length - 1).join(', '), names.last);
  return all[0].toUpperCase() + all.substring(1);
}

/// The exercise the workout begins with: sets, reps and today's weight, and the loaded end of the
/// bar (or its photo when it is not done with a bar).
class HomeFirstUp extends StatelessWidget {
  const HomeFirstUp({super.key, required this.exercise, required this.unit});
  final LiveExercise exercise;

  /// `kg` or `lb`.
  final String unit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t, e = exercise;
    final lang = Localizations.localeOf(context).languageCode;
    final kg = e.startWeightKg ?? 0, weight = kgToUnit(kg, unit);
    final reps = e.repsMin == e.repsMax ? '${e.repsMin}' : '${e.repsMin}–${e.repsMax}';
    final big = MediaQuery.textScalerOf(context).scale(10) > 14;
    return Material(
      color: c.group,
      child: InkWell(
        onTap: () => context.push('/library/${e.slug}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.homeFirstUp, style: t.labelMedium),
                const SizedBox(height: 3),
                Text(e.name(lang), style: t.titleLarge!.copyWith(height: 1.15)),
                const SizedBox(height: 3),
                Text(
                    kg > 0
                        ? l.homeSetsAt(e.sets, reps, formatWeight(weight), unit == 'lb' ? l.unitLb : l.unitKg)
                        : l.homeSetsOf(e.sets, reps),
                    style: t.labelLarge!.copyWith(fontSize: 14, color: c.text)),
              ]),
            ),
            if (!big) ...[
              const SizedBox(width: 12),
              if (e.usesBarbell && kg > 0)
                BarEnd(plates: barPlates(weight, unit))
              else
                SlantClip(cut: 15, right: false, child: ExercisePhoto(e.slug, width: 104, height: 64)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// What the coach has to say about the first exercise, with the question behind it.
class HomeCoachLine extends ConsumerWidget {
  const HomeCoachLine({super.key, required this.exercise, required this.sessionId, required this.unit});
  final LiveExercise exercise;
  final String sessionId, unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), e = exercise;
    final lang = Localizations.localeOf(context).languageCode;
    final name = e.name(lang), short = nameInSentence(name);
    final last = e.last;
    final diff = last == null || e.startWeightKg == null
        ? ''
        : formatWeight(kgToUnit((e.startWeightKg! - last.weightKg).abs(), unit));
    final u = unit == 'lb' ? l.unitLb : l.unitKg;
    return CoachLine(
      text: switch (e.weightReason) {
        WeightReason.higher => l.homeCoachHigher(short, diff, u),
        WeightReason.lower => l.homeCoachLower(name, diff, u),
        WeightReason.lighterWeek => l.homeCoachLighter(short, diff, u),
        WeightReason.same => l.homeCoachSame(name),
        null => l.homeCoachFirst(short),
      },
      link: l.homeAskWhy,
      onTap: () => openCoach(context,
          screen: 'home', exerciseSlug: e.slug, sessionId: sessionId, ask: l.homeAskWhyQuestion(short)),
    );
  }
}

/// The week's workouts one under the other, with a play button on each one still open.
class HomeWeekList extends ConsumerWidget {
  const HomeWeekList({super.key, required this.workouts});
  final List<HomeWorkout> workouts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), lang = Localizations.localeOf(context).languageCode;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(l.progressThisWeek, note: l.progressWeekGoal(workouts.where((w) => w.done).length, workouts.length)),
      const SizedBox(height: 12),
      for (final (i, w) in workouts.indexed) ...[
        if (i > 0) const SizedBox(height: 6),
        () {
          final name = lang == 'fr' ? w.day.session.nameFr : w.day.session.nameEn;
          final (title, _) = splitSessionName(name);
          return PhotoStrip(
            key: ValueKey('week-${w.id}'),
            image: ExercisePhoto.asset(w.day.exercises.firstOrNull?.slot.exerciseSlug ?? ''),
            height: 72,
            photoWidth: 88,
            selected: w.today && !w.done,
            onTap: () => context.push('/workout/${w.id}/preview'),
            trailing: w.done
                ? SizedBox.square(
                    dimension: 48,
                    child: Center(
                        child: TekIcon(TekIcons.checkmarkAlt,
                            size: 22, color: context.c.text, semanticLabel: l.homeDayDone)),
                  )
                : SlantIconButton(
                    icon: LookIcons.play,
                    label: l.homeStartNamed(title),
                    height: 44,
                    onPressed: () => context.go('/workout/${w.id}'),
                  ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: context.t.titleLarge!.copyWith(fontSize: 17)),
              const SizedBox(height: 2),
              Text(
                  '${weekdayShort(l)[w.day.session.dayOfWeek - 1]}, '
                  '${l.homeSessionCount(w.day.exercises.length)}, ${l.progressSets(w.sets)}',
                  style: context.t.labelMedium),
            ]),
          );
        }(),
      ],
    ]);
  }
}
