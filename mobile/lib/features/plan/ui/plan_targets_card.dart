import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/plan_model.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../library/domain/exercise_provider.dart';

/// Estimated one-rep-max range for the end of the plan, per known lift. Always labelled as an
/// estimate; with no known lift it says when targets come (FR-057).
class PlanTargetsCard extends ConsumerWidget {
  const PlanTargetsCard({super.key, required this.targets, required this.week, required this.unit});
  final List<StrengthTarget> targets;
  final int week;
  final String unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    if (targets.isEmpty) return CoachNote(text: l.planTargetNone);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final names = {
      for (final e in ref.watch(exercisesProvider).value ?? const <ExerciseModel>[]) e.slug: fr ? e.nameFr : e.nameEn,
    };
    String w(double kg) => kgToUnit(kg, unit).round().toString();
    return HeroCard(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Builder(
        builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final t in targets)
            LineRow(
              first: t == targets.first,
              title: names[t.exerciseSlug] ?? t.exerciseSlug.replaceAll('-', ' '),
              subtitle: l.planTargetNow(w(t.nowKg), unit),
              trailing: Text(l.planTargetRange(w(t.lowKg), w(t.highKg), unit),
                  style: AppText.number(22, color: context.c.text)),
            ),
          const SizedBox(height: 4),
          Text(l.planTargetNote(week), style: context.t.bodySmall),
        ]),
      ),
    );
  }
}
