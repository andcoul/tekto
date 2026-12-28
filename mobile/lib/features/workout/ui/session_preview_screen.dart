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
import 'exercise_edit_sheet.dart';
import 'home_screen.dart' show heroPhotoFor;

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

/// Opens the customize sheet for one exercise and applies the choice, on this session only.
Future<void> editExercise(BuildContext context, WidgetRef ref, LiveSession session, LiveExercise e) async {
  final i = session.exercises.indexOf(e);
  final l = AppLocalizations.of(context);
  final r = await showModalBottomSheet<ExerciseEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ExerciseEditSheet(
      exercise: e,
      first: i == 0,
      last: i == session.exercises.length - 1,
      online: ref.read(isOnlineProvider).value ?? false,
      canRemove: session.exercises.length > 1,
    ),
  );
  if (r == null || !context.mounted) return;
  final editor = ref.read(sessionEditorProvider), id = e.planExerciseId, sid = session.sessionId;
  final messenger = ScaffoldMessenger.of(context);
  try {
    // New numbers are kept whichever button closed the sheet, except when it is removed.
    if (r.action != ExerciseEdit.remove &&
        (r.sets != e.sets || r.repsMin != e.repsMin || r.repsMax != e.repsMax || r.restSec != e.restSec)) {
      await editor.update(sid, id, sets: r.sets, repsMin: r.repsMin, repsMax: r.repsMax, restSec: r.restSec);
    }
    switch (r.action) {
      case ExerciseEdit.saved:
        break;
      case ExerciseEdit.earlier:
        await editor.move(sid, id, -1);
      case ExerciseEdit.later:
        await editor.move(sid, id, 1);
      case ExerciseEdit.remove:
        if (!await editor.remove(sid, id)) messenger.showSnackBar(SnackBar(content: Text(l.sessionEditLogged)));
      case ExerciseEdit.swap:
        if (context.mounted) {
          await swapExercise(context, ref,
              sessionId: sid,
              planExerciseId: id,
              slug: e.slug,
              name: e.name(Localizations.localeOf(context).languageCode));
        }
    }
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(l.settingsSaveFailed)));
  }
  if (context.mounted) ref.invalidate(liveSessionProvider(sid));
}

Future<void> _addExercise(BuildContext context, WidgetRef ref, LiveSession session) async {
  final l = AppLocalizations.of(context);
  final chosen = await showModalBottomSheet<ExerciseModel>(
    context: context,
    isScrollControlled: true,
    builder: (_) => AddExerciseSheet(inSession: {for (final e in session.exercises) e.slug}),
  );
  if (chosen == null || !context.mounted) return;
  try {
    await ref.read(sessionEditorProvider).add(session.sessionId, chosen.slug);
  } on Object {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.settingsSaveFailed)));
  }
  if (context.mounted) ref.invalidate(liveSessionProvider(session.sessionId));
}

/// One session before it starts: its exercises with today's work, which the user can customize,
/// swap, reorder, remove or add to (FR-006, FR-028). Reads the device cache only.
class SessionPreviewScreen extends ConsumerWidget {
  const SessionPreviewScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(liveSessionProvider(sessionId)).value;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    // Kept warm for the swap in the customize sheet.
    ref.watch(isOnlineProvider);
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
          image: heroPhotoFor(session.exercises.firstOrNull?.slug),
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
          child: TekGroup(inset: 114, footer: l.previewSwapHint, children: [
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
                  icon: Icon(CupertinoIcons.slider_horizontal_3, size: 22, color: context.c.tint),
                  tooltip: l.sessionEdit(e.name(lang)),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => editExercise(context, ref, session, e),
                ),
              ),
            TekRow(
              key: const ValueKey('session-add'),
              leading: const IconBadge(CupertinoIcons.plus),
              title: l.sessionAdd,
              color: context.c.tint,
              strong: true,
              chevron: false,
              onTap: () => _addExercise(context, ref, session),
            ),
          ]),
        ),
      ],
    );
  }
}
