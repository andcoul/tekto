import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/core/di/providers.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/domain/plan_week_provider.dart';
import '../domain/pr_detection_service.dart';
import 'home_screen.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/weight_units.dart';
import '../domain/workout_controller.dart';
import '../domain/workout_providers.dart';

/// Workout summary (US2 acceptance scenario 4): total volume in the user's unit,
/// exercises completed, PRs hit, and the session effort rating (1–10).
class WorkoutSummaryScreen extends ConsumerStatefulWidget {
  const WorkoutSummaryScreen({super.key, required this.sessionId, required this.workoutLogId});
  final String sessionId;

  /// From the route's `?log=` parameter; null sends the user home.
  final String? workoutLogId;

  @override
  ConsumerState<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends ConsumerState<WorkoutSummaryScreen> {
  /// 1–10; "Right" until the user says otherwise.
  int _effortRating = 7;
  bool _saving = false;

  Future<void> _finish() async {
    final logId = widget.workoutLogId;
    final logs = ref.read(workoutLogRepositoryProvider);
    if (logId == null || logs == null) {
      context.go('/home');
      return;
    }
    setState(() => _saving = true);
    final summary = await ref.read(workoutSummaryProvider(logId).future);
    final finishedAt =
        await logs.finishWorkout(logId, effortRating: _effortRating, totalVolumeKg: summary.totalVolumeKg);
    final prefs = await ref.read(userPrefsProvider.future);

    // Fire and forget: the workout is saved; Health must never hold the user here (FR-012).
    unawaited(ref.read(healthSyncServiceProvider).syncFinishedWorkout(
          workoutLogId: logId,
          healthSyncEnabled: prefs.healthSyncEnabled,
          start: summary.startedAt,
          end: finishedAt,
        ));

    // Fire and forget: if this workout completed the training week, a Pro plan is adapted now
    // (FR-026 early trigger); its summary shows as a card once the plan refreshes.
    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId != null) {
        unawaited(ref.read(adaptationServiceProvider).afterWorkoutFinished(
              sessionId: widget.sessionId,
              userId: userId,
              isPro: ref.read(entitlementProvider).value?.isPro ?? false,
            ));
      }
    } on Object {
      // Never keep the user here: the hourly batch adapts the week anyway.
    }

    ref.read(workoutControllerProvider.notifier).reset();
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.c;
    final lang = Localizations.localeOf(context).languageCode;
    final fr = lang == 'fr';
    final logId = widget.workoutLogId;
    final summary = logId == null ? null : ref.watch(workoutSummaryProvider(logId)).value;
    final session = ref.watch(liveSessionProvider(widget.sessionId)).value;
    final plan = ref.watch(activePlanProvider).value;
    final key = plan == null ? null : (planId: plan.id, week: plan.currentWeek);
    final week = key == null ? const <PlanDay>[] : ref.watch(planWeekProvider(key)).value ?? const <PlanDay>[];
    // This workout is only saved as finished on "Finish", so it is counted here already.
    final done = {...?(key == null ? null : ref.watch(doneSessionsProvider(key)).value), widget.sessionId};
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String kg(double v) => formatWeight(kgToUnit(v, unit));

    return Scaffold(
      bottomNavigationBar:
          Dock(children: [ElevatedButton(onPressed: _saving ? null : _finish, child: Text(l.workoutFinishShort))]),
      body: summary == null
          ? Center(child: logId == null ? const SizedBox() : const CircularProgressIndicator())
          : ListView(padding: EdgeInsets.zero, children: [
              HeroCard(
                radius: const BorderRadius.vertical(bottom: Radius.circular(AppSizes.heroRadius)),
                padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 28),
                child: Builder(
                  builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      session == null
                          ? l.workoutSummaryTitle
                          : l.summaryTitleLine(session.name(lang),
                              ref.watch(clockProvider)().difference(summary.startedAt).inMinutes.clamp(1, 600)),
                      style: context.t.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          summary.totalVolumeKg > 0
                              ? l.workoutVolumeValue(
                                  NumberFormat.decimalPattern(locale)
                                      .format(kgToUnit(summary.totalVolumeKg, unit).round()),
                                  label)
                              : l.workoutSummaryTitle,
                          style: AppText.hero(64, color: context.c.text),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                        summary.totalVolumeKg > 0 ? l.summaryLifted(summary.setCount) : l.summaryReps(summary.setCount),
                        style: context.t.bodyLarge),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final r in summary.records)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Panel(
                        child: Row(children: [
                          Medal(value: kg(r.weightKg), label: '$label × ${r.reps}', record: true, size: 88),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(l.summaryRecordTitle(fr ? r.nameFr : r.nameEn), style: context.t.headlineSmall),
                              const SizedBox(height: 4),
                              Text(
                                  l.summaryRecordSub(
                                      kgToUnit(const PRDetectionService().compute(weightKg: r.weightKg, reps: r.reps),
                                              unit)
                                          .round()
                                          .toString(),
                                      label),
                                  style: context.t.bodyMedium),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  if (summary.setsPerMuscle.isNotEmpty) ...[
                    _MusclesWorked(sets: summary.setsPerMuscle),
                    const SizedBox(height: 16),
                  ],
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(l.summaryOverall, style: context.t.titleMedium),
                      const SizedBox(height: 12),
                      TekSegments<int>(
                        items: {4: l.summaryEasy, 7: l.summaryRight, 9: l.summaryHard, 10: l.summaryTooHard},
                        value: _effortRating,
                        keyOf: (v) => ValueKey('overall-$v'),
                        onChanged: (v) => setState(() => _effortRating = v),
                      ),
                    ]),
                  ),
                  if (week.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    WeekBar(
                      marks: weekMarks(week.map((d) => d.session), done, 0),
                      semanticLabel: l.weekBarLabel(week.length, week.where((d) => done.contains(d.session.id)).length),
                    ),
                    const SizedBox(height: 10),
                    Text(l.summaryWeek(week.where((d) => done.contains(d.session.id)).length, week.length),
                        textAlign: TextAlign.center, style: context.t.bodyMedium),
                  ],
                  const SizedBox(height: 24),
                  TekGroup(header: l.workoutSummaryExercises, inset: 84, children: [
                    for (final MapEntry(key: e, value: n) in summary.setsPerExercise.entries)
                      TekRow(photo: e.slug, title: fr ? e.nameFr : e.nameEn, value: l.summarySets(n)),
                  ]),
                ]),
              ),
            ]),
      backgroundColor: c.bg,
    );
  }
}

/// Front and back figure shaded by how much each muscle did.
class _MusclesWorked extends StatelessWidget {
  const _MusclesWorked({required this.sets});
  final Map<String, int> sets;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final lang = Localizations.localeOf(context).languageCode;
    final most = sets.values.reduce((a, b) => a > b ? a : b);
    final levels = {
      for (final MapEntry(key: g, value: n) in sets.entries) g: n >= most * 0.67 ? 3 : (n >= most * 0.34 ? 2 : 1)
    };
    final spoken =
        [for (final e in sets.entries) '${muscleGroupLabel(e.key, lang)}: ${l.summarySets(e.value)}'].join(', ');
    return Panel(
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          MuscleFigure(
              view: FigureView.front, groupLevels: levels, height: 230, semanticLabel: '${l.summaryMuscles}: $spoken'),
          MuscleFigure(view: FigureView.back, groupLevels: levels, height: 230),
        ]),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, spacing: 18, runSpacing: 6, children: [
          for (final (color, text) in [
            (c.body[3], l.summaryMostWork),
            (c.body[1], l.summarySome),
            (c.bodyBase, l.summaryNone)
          ])
            KeySwatch(color: color, label: text),
        ]),
      ]),
    );
  }
}
