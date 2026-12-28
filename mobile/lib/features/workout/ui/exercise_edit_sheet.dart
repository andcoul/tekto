import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/tek.dart';
import '../../library/domain/exercise_provider.dart';
import '../../plan/data/session_editor.dart';
import '../domain/live_session.dart';
import '../domain/workout_providers.dart';

final sessionEditorProvider = Provider<SessionEditor>(
    (ref) => SessionEditor(db: ref.watch(appDatabaseProvider), queue: ref.watch(syncQueueProvider)));

/// What the user chose in [ExerciseEditSheet] besides new numbers.
enum ExerciseEdit { saved, swap, earlier, later, remove }

typedef ExerciseEditResult = ({ExerciseEdit action, int sets, int repsMin, int repsMax, int restSec});

/// Customizes one exercise of a session: sets, reps, rest, its place, another exercise, or none.
class ExerciseEditSheet extends StatefulWidget {
  const ExerciseEditSheet(
      {super.key,
      required this.exercise,
      required this.first,
      required this.last,
      required this.online,
      required this.canRemove});
  final LiveExercise exercise;
  final bool first, last, online, canRemove;

  @override
  State<ExerciseEditSheet> createState() => _ExerciseEditSheetState();
}

class _ExerciseEditSheetState extends State<ExerciseEditSheet> {
  late int _sets = widget.exercise.sets;
  late int _min = widget.exercise.repsMin;
  late int _max = widget.exercise.repsMax;
  late int _rest = widget.exercise.restSec;

  void _close(ExerciseEdit action) => Navigator.pop<ExerciseEditResult>(
      context, (action: action, sets: _sets, repsMin: _min, repsMax: _max, restSec: _rest));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return SheetFrame(
      title: widget.exercise.name(lang),
      subtitle: l.sessionEditOnly,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TekGroup(children: [
          _Stepper(
              label: l.sessionEditSets,
              value: '$_sets',
              onLess: _sets > 1 ? () => setState(() => _sets--) : null,
              onMore: _sets < SessionEditor.maxSets ? () => setState(() => _sets++) : null),
          _Stepper(
              label: l.sessionEditRepsMin,
              value: '$_min',
              onLess: _min > 1 ? () => setState(() => _min--) : null,
              onMore: _min < SessionEditor.maxReps
                  ? () => setState(() {
                        _min++;
                        if (_max < _min) _max = _min;
                      })
                  : null),
          _Stepper(
              label: l.sessionEditRepsMax,
              value: '$_max',
              onLess: _max > 1
                  ? () => setState(() {
                        _max--;
                        if (_min > _max) _min = _max;
                      })
                  : null,
              onMore: _max < SessionEditor.maxReps ? () => setState(() => _max++) : null),
          _Stepper(
              label: l.sessionEditRest,
              value: '${_rest ~/ 60}:${(_rest % 60).toString().padLeft(2, '0')}',
              onLess: _rest > 0 ? () => setState(() => _rest = (_rest - 15).clamp(0, SessionEditor.maxRestSec)) : null,
              onMore: _rest < SessionEditor.maxRestSec
                  ? () => setState(() => _rest = (_rest + 15).clamp(0, SessionEditor.maxRestSec))
                  : null),
        ]),
        const SizedBox(height: 16),
        ElevatedButton(
            key: const ValueKey('session-edit-save'),
            onPressed: () => _close(ExerciseEdit.saved),
            child: Text(l.profileEditSave)),
        const SizedBox(height: 16),
        TekGroup(inset: 62, children: [
          TekRow(
              leading: const IconBadge(CupertinoIcons.arrow_2_squarepath),
              title: l.swapTitle,
              subtitle: widget.online ? null : l.swapOffline,
              onTap: widget.online ? () => _close(ExerciseEdit.swap) : null),
          if (!widget.first)
            TekRow(
                leading: const IconBadge(CupertinoIcons.arrow_up),
                title: l.sessionEditEarlier,
                chevron: false,
                onTap: () => _close(ExerciseEdit.earlier)),
          if (!widget.last)
            TekRow(
                leading: const IconBadge(CupertinoIcons.arrow_down),
                title: l.sessionEditLater,
                chevron: false,
                onTap: () => _close(ExerciseEdit.later)),
          if (widget.canRemove)
            TekRow(
                leading: IconBadge(CupertinoIcons.trash, color: context.c.bad),
                title: l.sessionEditRemove,
                color: context.c.bad,
                chevron: false,
                onTap: () => _close(ExerciseEdit.remove)),
        ]),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onLess, required this.onMore});
  final String label, value;
  final VoidCallback? onLess, onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Row(children: [
        Expanded(child: Text(label, style: context.t.bodyLarge)),
        RoundButton(icon: CupertinoIcons.minus, iconSize: 17, label: l.sessionEditLess(label), onPressed: onLess),
        SizedBox(
          width: 64,
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, textAlign: TextAlign.center, style: AppText.number(24, color: context.c.text))),
        ),
        RoundButton(icon: CupertinoIcons.plus, iconSize: 17, label: l.sessionEditMore(label), onPressed: onMore),
      ]),
    );
  }
}

/// Picks one more exercise for a session. Pops with it.
class AddExerciseSheet extends ConsumerStatefulWidget {
  const AddExerciseSheet({super.key, required this.inSession});
  final Set<String> inSession;

  @override
  ConsumerState<AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _AddExerciseSheetState extends ConsumerState<AddExerciseSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prefs = ref.watch(userPrefsProvider).value ?? const UserPrefs();
    String name(ExerciseModel e) => lang == 'fr' ? e.nameFr : e.nameEn;
    return SheetFrame(
      height: 0.85,
      title: l.sessionAdd,
      subtitle: l.sessionAddHint,
      child: ref.watch(exercisesProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => EmptyState(icon: CupertinoIcons.wifi_slash, title: l.sessionAdd, text: l.commonLoadError),
            data: (library) {
              final q = _query.trim().toLowerCase();
              final found = addableExercises(library,
                      inSession: widget.inSession, equipment: prefs.equipment, limitations: prefs.limitations)
                  .where((e) => q.isEmpty || e.nameEn.toLowerCase().contains(q) || e.nameFr.toLowerCase().contains(q))
                  .toList();
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SearchField(hint: l.librarySearchHint, onChanged: (v) => setState(() => _query = v)),
                const SizedBox(height: 12),
                Expanded(
                  child: found.isEmpty
                      ? EmptyState(icon: CupertinoIcons.search, title: l.sessionAdd, text: l.sessionAddNone)
                      : ListView.separated(
                          itemCount: found.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => Panel(
                            padding: EdgeInsets.zero,
                            child: TekRow(
                              photo: found[i].slug,
                              strong: true,
                              title: name(found[i]),
                              subtitle: {
                                for (final m in found[i].musclePrimary) muscleGroupLabel(muscleGroupOf(m) ?? m, lang)
                              }.join(', '),
                              trailing: Icon(CupertinoIcons.plus_circle_fill, size: 26, color: context.c.tint),
                              onTap: () => Navigator.pop(context, found[i]),
                            ),
                          ),
                        ),
                ),
              ]);
            },
          ),
    );
  }
}
