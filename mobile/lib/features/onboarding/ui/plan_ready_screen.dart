import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../shared/widgets/plan_phases.dart';
import '../../../shared/widgets/tek.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/domain/plan_week_provider.dart';
import '../../plan/ui/plan_targets_card.dart';
import '../../workout/domain/workout_providers.dart';
import '../domain/onboarding_controller.dart';
import '../../../shared/utils/names.dart';

/// The plan reveal (FR-057, T221): where the plan leads, its phases and the first week, before
/// any Pro offer.
class PlanReadyScreen extends ConsumerWidget {
  const PlanReadyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final answers = ref.watch(onboardingControllerProvider);
    final plan = ref.watch(activePlanProvider).value;
    final week = plan == null
        ? const <PlanDay>[]
        : ref.watch(planWeekProvider((planId: plan.id, week: 1))).value ?? const <PlanDay>[];
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final rationale = answers.result?.rationaleFor(lang) ?? '';
    final days = week.isEmpty ? answers.daysPerWeek : week.length;

    return PhotoPage(
      photoHeight: 330,
      dock: [MainButton(label: l.continueButton, chevrons: true, onPressed: () => context.go('/onboarding/trial'))],
      children: [
        PhotoCard(
          image: LookPhoto.asset('squat'),
          height: 400,
          photoHeight: 330,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            FitTitle(l.planReadyTitle, size: 92, stackedSize: 80, maxLines: 2),
            const SizedBox(height: 10),
            Text(l.planReadyMeta(plan?.weeksTotal ?? 8, days, answers.sessionLengthMin)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (rationale.isNotEmpty) ...[
              CoachNote(key: const Key('plan-rationale'), text: rationale),
              const SizedBox(height: 24),
            ],
            if (plan != null) ...[
              SectionTitle(l.planTargetsTitle),
              const SizedBox(height: 12),
              PlanTargetsCard(targets: plan.targets, week: plan.weeksTotal, unit: unit),
              const SizedBox(height: 28),
              if (plan.phases.isNotEmpty) ...[
                SectionTitle(l.planPhasesTitle(plan.weeksTotal)),
                const SizedBox(height: 12),
                HeroCard(
                  child: Column(children: [
                    PhaseBars(phases: plan.phases, current: 1),
                    const SizedBox(height: 12),
                    PhaseRows(phases: plan.phases),
                  ]),
                ),
                const SizedBox(height: 28),
              ],
            ],
            if (week.isNotEmpty) ...[
              TekGroup(header: l.planFirstWeek, inset: 84, children: [
                for (final d in week)
                  TekRow(
                    photo: d.exercises.firstOrNull?.slot.exerciseSlug,
                    title: splitSessionName(lang == 'fr' ? d.session.nameFr : d.session.nameEn).$1,
                    subtitle: l.planDayAbout(
                        weekdayName(d.session.dayOfWeek, lang), d.session.estimatedMin ?? answers.sessionLengthMin),
                    strong: true,
                  ),
              ]),
              const SizedBox(height: 24),
              TekGroup(children: [
                TekRow(icon: TekIcons.docText, title: l.planWhyLink, onTap: () => context.push('/plan/why')),
              ]),
            ],
          ]),
        ),
      ],
    );
  }
}
