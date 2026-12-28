import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/plan_phases.dart';
import '../../../shared/widgets/tek.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/domain/plan_week_provider.dart';
import '../../plan/ui/plan_targets_card.dart';
import '../../workout/domain/workout_providers.dart';
import '../domain/onboarding_controller.dart';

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
      dock: [ElevatedButton(onPressed: () => context.go('/onboarding/trial'), child: Text(l.continueButton))],
      children: [
        PhotoCard(
          image: 'assets/images/hero-session.jpg',
          height: 400,
          photoHeight: 330,
          radius: BorderRadius.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(l.planReadyMeta(plan?.weeksTotal ?? 8, days, answers.sessionLengthMin)),
            const SizedBox(height: 6),
            Builder(
              builder: (context) =>
                  Semantics(header: true, child: Text(l.planReadyTitle, style: context.t.displayLarge)),
            ),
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
                    title: lang == 'fr' ? d.session.nameFr : d.session.nameEn,
                    subtitle: l.planDayAbout(
                        weekdayName(d.session.dayOfWeek, lang), d.session.estimatedMin ?? answers.sessionLengthMin),
                    strong: true,
                  ),
              ]),
              const SizedBox(height: 24),
              TekGroup(children: [
                TekRow(icon: CupertinoIcons.doc_text, title: l.planWhyLink, onTap: () => context.push('/plan/why')),
              ]),
            ],
          ]),
        ),
      ],
    );
  }
}
