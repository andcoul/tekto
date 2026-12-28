import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/ui/exercise_swap_sheet.dart';
import '../domain/live_session.dart';
import '../domain/workout_providers.dart';

/// "3 × 8–10 · 60 kg" for a planned exercise.
String plannedWork(LiveExercise e, String unit) {
  final kg = e.startWeightKg ?? 0;
  final reps = e.repsMin == e.repsMax ? '${e.repsMin}' : '${e.repsMin}–${e.repsMax}';
  return ['${e.sets} × $reps', if (kg > 0) '${formatWeight(kgToUnit(kg, unit))} $unit'].join(' · ');
}

/// "Push — Chest / Shoulders" → ("Push", "Chest, shoulders"): a short title, and what it trains below.
(String, String?) splitSessionName(String name) {
  final parts = name.split(RegExp(r'\s+[—–]\s+'));
  if (parts.length != 2) return (name, null);
  final focus = parts[1].split(RegExp(r'\s*/\s*')).join(', ').toLowerCase();
  return (parts[0], focus[0].toUpperCase() + focus.substring(1));
}

/// Opens the swap sheet for a plan exercise; on success refreshes the cached plan and reloads
/// [sessionId]. Available to every tier (FR-028).
Future<void> swapExercise(BuildContext context, WidgetRef ref,
    {required String sessionId, required String planExerciseId, required String slug, String? name}) async {
  final prefs = ref.read(userPrefsProvider).value ?? const UserPrefs();
  final chosen = await showModalBottomSheet<ExerciseModel>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ExerciseSwapSheet(
      planExerciseId: planExerciseId,
      currentExerciseSlug: slug,
      currentName: name,
      userEquipment: prefs.equipment,
      userLimitations: prefs.limitations,
    ),
  );
  if (chosen == null || !context.mounted) return;
  final userId = ref.read(currentUserIdProvider);
  if (userId != null) {
    try {
      await ref.read(planRepositoryProvider).refreshActivePlan(userId);
    } on Object {
      // Swap is applied on the server; the cache catches up on the next refresh.
    }
  }
  if (context.mounted) ref.invalidate(liveSessionProvider(sessionId));
}

/// One session before it starts: its exercises with today's work, each of which can be swapped
/// (FR-006, FR-028). Reads the device cache only.
class SessionPreviewScreen extends ConsumerWidget {
  const SessionPreviewScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(liveSessionProvider(sessionId)).value;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final online = ref.watch(isOnlineProvider).value ?? false;
    if (session == null) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));

    final today = ref.watch(clockProvider)().weekday == session.dayOfWeek;
    final day = today ? l.previewToday : weekdayName(session.dayOfWeek, lang);

    final (title, focus) = splitSessionName(session.name(lang));
    return PhotoPage(
      photoHeight: 420,
      dock: [
        ElevatedButton.icon(
          onPressed: () => context.go('/workout/$sessionId'),
          icon: const Icon(CupertinoIcons.play_fill, size: 18),
          label: Text(l.homeStartWorkout),
        ),
      ],
      bar: const Align(alignment: Alignment.topLeft, child: TekBack(onPhoto: true)),
      children: [
        PhotoCard(
          image: ExercisePhoto.asset(session.exercises.firstOrNull?.slug ?? 'barbell-squat'),
          height: 470,
          fill: true,
          clear: MediaQuery.paddingOf(context).top,
          radius: BorderRadius.zero,
          child: Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Semantics(header: true, child: Text(title, style: context.t.displayMedium)),
              const SizedBox(height: 8),
              if (focus != null) Text(focus),
              Text(session.estimatedMin == null ? day : l.homeNextDay(day, session.estimatedMin!),
                  style: context.t.bodyMedium),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: TekGroup(inset: 114, footer: online ? l.previewSwapHint : l.swapOffline, children: [
            for (final (i, e) in session.exercises.indexed)
              TekRow(
                leading: Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                      width: 22,
                      child: MediaQuery.withNoTextScaling(
                          child: Text('${i + 1}', style: AppText.number(17, color: context.c.text2)))),
                  ExercisePhoto(e.slug, width: 64, height: 72),
                ]),
                strong: true,
                title: e.name(lang),
                subtitle: plannedWork(e, unit),
                onTap: () => context.push('/library/${e.slug}'),
                chevron: false,
                trailing: IconButton(
                  icon: const Icon(CupertinoIcons.arrow_2_squarepath, size: 20),
                  tooltip: l.swapTitle,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  // The swap is checked and applied by the server (Video Gate, Constitution IV).
                  onPressed: online
                      ? () => swapExercise(context, ref,
                          sessionId: sessionId, planExerciseId: e.planExerciseId, slug: e.slug, name: e.name(lang))
                      : null,
                ),
              ),
          ]),
        ),
      ],
    );
  }
}
