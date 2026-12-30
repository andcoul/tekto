import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/plan_model.dart';
import '../../../shared/widgets/plan_phases.dart';
import '../../../shared/widgets/tek.dart';
import '../../coach/ui/coach_launcher.dart';
import '../../onboarding/domain/onboarding_controller.dart';
import '../../workout/domain/workout_providers.dart';
import '../domain/plan_provider.dart';
import '../domain/plan_week_provider.dart';
import 'adaptation_card.dart';
import 'plan_targets_card.dart';
import '../../../shared/utils/names.dart';

/// My plan: where it stands, its phases, this week's sessions and why each exercise is in it
/// (FR-002, FR-044, FR-057, FR-058). Works offline.
class PlanOverviewScreen extends ConsumerWidget {
  const PlanOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return LookPage(
      leading: const TekBack(),
      title: l.planTitle,
      action: const CoachButton(screen: 'plan_overview'),
      body: ref.watch(activePlanProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) =>
                EmptyState(icon: TekIcons.exclamationmarkCircle, title: l.planTitle, text: l.commonLoadError),
            data: (plan) => plan == null
                ? EmptyState(
                    icon: TekIcons.calendar,
                    title: l.planNone,
                    text: l.homeNoPlanSubtitle,
                    action: ElevatedButton(
                        onPressed: () => context.go('/onboarding/disclaimer'), child: Text(l.planGenerate)),
                  )
                : _PlanBody(plan: plan),
          ),
    );
  }
}

class _PlanBody extends ConsumerWidget {
  const _PlanBody({required this.plan});
  final PlanModel plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fr = lang == 'fr';
    final key = (planId: plan.id, week: plan.currentWeek);
    final week = ref.watch(planWeekProvider(key)).value ?? const <PlanDay>[];
    final done = ref.watch(doneSessionsProvider(key)).value ?? const <String>{};
    final weekday = ref.watch(clockProvider)().weekday;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final rationale = (fr ? plan.rationaleFr : plan.rationaleEn) ?? '';
    final phase = phaseAt(plan.phases, plan.currentWeek);
    final after = phase == null ? null : phaseAt(plan.phases, phase.toWeek + 1);

    String when(PlanDay d) {
      final name = weekdayName(d.session.dayOfWeek, lang), min = d.session.estimatedMin;
      if (done.contains(d.session.id)) return l.planDayDone(name);
      if (min == null) return name;
      return d.session.dayOfWeek == weekday ? l.planTodayAbout(min) : l.planDayAbout(name, min);
    }

    return ListView(padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.paddingOf(context).bottom + 24), children: [
      HeroCard(
        child: Builder(
          builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FitTitle(l.planWeekOf(plan.currentWeek, plan.weeksTotal), size: 40),
            Text(
              phase == null
                  ? plan.name
                  : after == null
                      ? phaseName(l, phase)
                      : l.planNextPhase(phaseName(l, phase), after.fromWeek, lowerFirst(phaseName(l, after))),
              style: context.t.bodyMedium,
            ),
            if (plan.phases.isNotEmpty) ...[
              const SizedBox(height: 16),
              PhaseBars(phases: plan.phases, current: plan.currentWeek),
            ],
          ]),
        ),
      ),
      _PlanNotices(planId: plan.id),
      // What changed this week and why (FR-027).
      const AdaptationCard(),
      if (week.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionTitle(l.planThisWeek),
        const SizedBox(height: 8),
        DayTimeline(days: [
          for (final (i, d) in week.indexed)
            DayStop(
              key: ValueKey('plan-day-${d.session.dayOfWeek}'),
              label: l.planDayNumber(i + 1),
              title: splitSessionName(fr ? d.session.nameFr : d.session.nameEn).$1,
              text: [splitSessionName(fr ? d.session.nameFr : d.session.nameEn).$2, when(d)].nonNulls.join('\n'),
              image: d.exercises.firstOrNull?.slot.exerciseSlug,
              mark: done.contains(d.session.id)
                  ? DayMark.done
                  : d.session.dayOfWeek == weekday
                      ? DayMark.today
                      : DayMark.planned,
              onTap: () => context.push('/workout/${d.session.id}/preview'),
            ),
        ]),
      ],
      const SizedBox(height: 24),
      SectionTitle(l.planTargetsTitle),
      const SizedBox(height: 12),
      PlanTargetsCard(targets: plan.targets, week: plan.weeksTotal, unit: unit),
      // Why this plan fits (FR-044).
      if (rationale.isNotEmpty) ...[const SizedBox(height: 20), CoachNote(text: rationale)],
      const SizedBox(height: 24),
      TekGroup(children: [
        TekRow(icon: TekIcons.questionCircle, title: l.planWhyLink, onTap: () => context.push('/plan/why')),
        TekRow(
          key: const ValueKey('browse-programs'),
          icon: TekIcons.squareStack,
          title: l.planBrowsePrograms,
          onTap: () => context.push('/plan/programs'),
        ),
      ]),
    ]);
  }
}

/// Non-blocking cards from plan generation (FR-003b fallback, free 5–7 day cap). Dismissible,
/// never modal (Constitution VI). Shown for the plan just created during onboarding.
class _PlanNotices extends ConsumerStatefulWidget {
  const _PlanNotices({required this.planId});
  final String planId;

  @override
  ConsumerState<_PlanNotices> createState() => _PlanNoticesState();
}

class _PlanNoticesState extends ConsumerState<_PlanNotices> {
  final _dismissed = <String>{};

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(onboardingControllerProvider).result;
    if (result == null || result.planId != widget.planId) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final messages = <String, String>{
      if (result.fallbackNotice) 'fallback': l10n.planFallbackNotice,
      if (result.notices.contains('free_plan_days_capped')) 'days': l10n.freePlanDaysCapped,
      if (result.notices.contains('pro_plan_days_capped')) 'rest': l10n.proPlanDaysCapped,
      if (result.notices.contains('training_days_adjusted')) 'moved': l10n.trainingDaysAdjusted,
    }..removeWhere((key, _) => _dismissed.contains(key));

    return Column(
      children: [
        for (final MapEntry(:key, :value) in messages.entries)
          Padding(
            key: ValueKey('notice-$key'),
            padding: const EdgeInsets.only(top: 16),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(children: [
                Expanded(child: Text(value, style: context.t.bodyMedium!.copyWith(color: context.c.text))),
                IconButton(
                  icon: const TekIcon(TekIcons.xmark, size: 18),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => setState(() => _dismissed.add(key)),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
