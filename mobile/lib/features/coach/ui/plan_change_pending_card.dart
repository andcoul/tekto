import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/domain/coach_provider.dart';
import 'package:tekto/features/workout/domain/workout_providers.dart';
import 'package:tekto/shared/models/coach_model.dart';
import 'package:tekto/shared/services/local_db/daos/exercise_dao.dart';
import 'package:tekto/shared/utils/weight_units.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// Inline card shown when the coach has proposed a plan change (T078).
///
/// Describes the four change types (ai-services.md §2 `plan_change`) in the user's language
/// and unit — swap old → new, shortened session, deload week, new weight/reps — with the
/// coach's reason and "Apply change" / "No thanks". Nothing changes until the user applies it.
class PlanChangePendingCard extends ConsumerWidget {
  const PlanChangePendingCard({super.key, required this.message});

  final CoachMessageModel message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final change = message.planChangeProposed!;
    final rejected = ref.watch(coachControllerProvider.select((s) => s.rejectedChangeIds.contains(message.id)));

    final applied = message.planChangeApplied;

    final language = Localizations.localeOf(context).languageCode;
    final slugs = {change['old_exercise_slug'], change['new_exercise_slug']}.whereType<String>().toList()..sort();
    final names = ref.watch(_exerciseNamesProvider((slugs: slugs.join(','), language: language))).value ?? const {};
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final reason = (language == 'fr' ? change['reason_fr'] : change['reason_en']) as String? ?? '';

    final c = context.c;
    return Container(
      color: c.group,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.coachPlanChangePending, style: context.t.bodyMedium),
        const SizedBox(height: 6),
        Text(describePlanChange(change, l, names: names, unit: unit),
            style: context.t.titleMedium!.copyWith(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800)),
        if (reason.isNotEmpty) ...[const SizedBox(height: 6), Text(reason, style: context.t.bodyMedium)],
        const SizedBox(height: 14),
        if (applied || rejected)
          Semantics(
            liveRegion: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: ShapeDecoration(color: applied ? c.tint : c.fill, shape: const SlantBorder()),
              child: Text(applied ? l.coachChangeApplied : l.coachChangeDismissed,
                  textAlign: TextAlign.center, style: AppText.button(19, color: applied ? c.on : c.text2)),
            ),
          )
        else ...[
          SlantButton(
            label: l.coachApplyChange,
            primary: true,
            expand: true,
            height: 48,
            fontSize: 19,
            onPressed: () => ref.read(coachControllerProvider.notifier).confirmChange(message.id),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => ref.read(coachControllerProvider.notifier).rejectChange(message.id),
            child: Text(l.coachDeclineChange),
          ),
        ],
      ]),
    );
  }
}

/// One line describing [change]; exercise names come from [names] (slug → localized name),
/// falling back to the slug. Weights are stored in kg and shown in [unit].
String describePlanChange(
  Map<String, dynamic> change,
  AppLocalizations l, {
  required Map<String, String> names,
  required String unit,
}) {
  String name(Object? slug) => slug is String ? names[slug] ?? slug : '';
  int? asInt(Object? v) => (v as num?)?.toInt();

  switch (change['type']) {
    case 'exercise_swap':
      return l.coachChangeSwap(name(change['old_exercise_slug']), name(change['new_exercise_slug']));
    case 'session_shorten':
      return l.coachChangeShorten(asInt(change['target_duration_min']) ?? 0);
    case 'deload':
      return l.coachChangeDeload(asInt(change['week_number']) ?? 0);
    case 'weight_adjustment':
      final exercise = name(change['old_exercise_slug'] ?? change['new_exercise_slug']);
      final kg = (change['new_weight_kg'] as num?)?.toDouble();
      final repsMin = asInt(change['new_reps_min']);
      final repsMax = asInt(change['new_reps_max']) ?? repsMin;
      final unitLabel = unit == 'lb' ? l.unitLb : l.unitKg;
      final weight = kg == null ? null : formatWeight(kgToUnit(kg, unit));
      if (weight != null && repsMin != null) {
        return l.coachChangeWeightReps(exercise, weight, unitLabel, repsMin, repsMax!);
      }
      if (weight != null) return l.coachChangeWeight(exercise, weight, unitLabel);
      if (repsMin != null) return l.coachChangeReps(exercise, repsMin, repsMax!);
      return exercise;
    default:
      return l.coachPlanChangePending;
  }
}

/// Localized names for a comma-separated list of slugs, from the device's exercise library.
final _exerciseNamesProvider =
    FutureProvider.autoDispose.family<Map<String, String>, ({String slugs, String language})>((ref, key) async {
  if (key.slugs.isEmpty) return const {};
  final rows = await ExerciseDao(ref.watch(appDatabaseProvider)).getBySlugs(key.slugs.split(','));
  return {for (final e in rows) e.slug: key.language == 'fr' ? e.nameFr : e.nameEn};
});
