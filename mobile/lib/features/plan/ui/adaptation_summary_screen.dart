import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/plan/domain/adaptation_provider.dart';
import 'package:tekto/features/workout/domain/workout_providers.dart';
import 'package:tekto/shared/utils/weight_units.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// What changed for next week and why (FR-027, T086): sessions completed of scheduled, each
/// exercise's old → new value in the user's unit, and the reason in the user's language.
/// Opened from the adaptation card; never shown on its own.
class AdaptationSummaryScreen extends ConsumerWidget {
  const AdaptationSummaryScreen({super.key, required this.summary});

  final AdaptationSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final names =
        ref.watch(planExerciseNamesProvider(summary.changes.map((c) => c.planExerciseId).join(','))).value ?? const {};

    final up = summary.changes.where((c) => c.newValue > c.oldValue).toList();
    final down = summary.changes.where((c) => c.newValue <= c.oldValue).toList();

    TekRow row(AdaptationChange change) {
      final n = names[change.planExerciseId];
      String v(double x) => change.isWeight ? formatWeight(kgToUnit(x, unit)) : '${x.round()}';
      final suffix = change.isWeight ? unit : l.adaptationReps;
      return TekRow(
        title: n == null ? suffix : (lang == 'fr' ? n.fr : n.en),
        subtitle: change.reason(lang),
        valueWidget: Text('${v(change.oldValue)} → ${v(change.newValue)} $suffix',
            style: context.t.titleMedium!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      );
    }

    return DockedPage(
      appBar: AppBar(leading: const TekBack(fallback: '/plan'), title: Text(l.adaptationTitle(summary.week))),
      dock: [
        ElevatedButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/plan'),
          child: Text(l.adaptationGotIt),
        ),
      ],
      children: [
        HeroCard(
          child: Builder(
            builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text(
                    up.isNotEmpty
                        ? l.adaptHeadUp
                        : down.isEmpty
                            ? l.adaptHeadSame
                            : l.adaptHeadDown,
                    style: context.t.displayMedium),
              ),
              const SizedBox(height: 8),
              Text(l.adaptationSessionsCompleted(summary.sessionsCompleted, summary.sessionsScheduled),
                  style: context.t.titleMedium),
              if (summary.summary(lang).isNotEmpty) Text(summary.summary(lang), style: context.t.bodyMedium),
            ]),
          ),
        ),
        if (summary.changes.isEmpty) Text(l.adaptationNoChanges, style: context.t.bodyLarge),
        if (up.isNotEmpty) TekGroup(header: l.adaptUp, children: [for (final c in up) row(c)]),
        if (down.isNotEmpty) TekGroup(header: l.adaptDown, children: [for (final c in down) row(c)]),
      ],
    );
  }
}
