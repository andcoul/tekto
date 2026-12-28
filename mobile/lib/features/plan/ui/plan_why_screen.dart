import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../coach/ui/coach_launcher.dart';
import '../domain/plan_provider.dart';
import '../domain/plan_week_provider.dart';

/// Why each exercise of this week is in the plan (FR-058), readable offline.
class PlanWhyScreen extends ConsumerWidget {
  const PlanWhyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final plan = ref.watch(activePlanProvider).value;
    final week = plan == null
        ? const <PlanDay>[]
        : ref.watch(planWeekProvider((planId: plan.id, week: plan.currentWeek))).value ?? const <PlanDay>[];
    final hasReasons = week.any((d) => d.exercises.any((x) => (fr ? x.slot.reasonFr : x.slot.reasonEn) != null));

    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/plan')),
      body: SafeArea(
        top: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          Semantics(header: true, child: Text(l.planWhyLink, style: context.t.headlineLarge)),
          const SizedBox(height: 8),
          Text(l.planWhyBody, style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
          const SizedBox(height: 24),
          if (week.isNotEmpty && !hasReasons) ...[CoachNote(text: l.planWhyMissing), const SizedBox(height: 24)],
          for (final d in week) ...[
            TekGroup(header: fr ? d.session.nameFr : d.session.nameEn, inset: 84, children: [
              for (final x in d.exercises)
                TekRow(
                  photo: x.slot.exerciseSlug,
                  strong: true,
                  title: x.exercise == null ? x.slot.exerciseSlug : (fr ? x.exercise!.nameFr : x.exercise!.nameEn),
                  subtitle: fr ? x.slot.reasonFr : x.slot.reasonEn,
                  onTap: () => context.push('/library/${x.slot.exerciseSlug}'),
                ),
            ]),
            const SizedBox(height: 24),
          ],
          if (plan != null)
            OutlinedButton.icon(
              onPressed: () => openCoach(context, screen: 'plan_overview'),
              icon: const Icon(CupertinoIcons.chat_bubble, size: 18),
              label: Text(l.planAskCoach),
            ),
        ]),
      ),
    );
  }
}
