// The seven questions of the onboarding quiz (FR-001, FR-055, FR-056). Each step is a plain
// widget, so onboarding and Training preferences show the same question.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/equipment.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../library/domain/exercise_provider.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../domain/onboarding_controller.dart';
import 'focus_muscles_picker.dart';

String goalLabel(AppLocalizations l, String goal) => switch (goal) {
      'muscle' => l.quizGoalMuscle,
      'strength' => l.quizGoalStrength,
      'fat_loss' => l.quizGoalFatLoss,
      _ => l.quizGoalGeneral,
    };

String levelLabel(AppLocalizations l, String level) => switch (level) {
      'beginner' => l.quizLevelBeginner,
      'intermediate' => l.quizLevelIntermediate,
      _ => l.quizLevelAdvanced,
    };

String limitationLabel(AppLocalizations l, String tag) => switch (tag) {
      'knee' => l.limitationKnee,
      'lower_back' => l.limitationLowerBack,
      'shoulder' => l.limitationShoulder,
      'wrist' => l.limitationWrist,
      'elbow' => l.limitationElbow,
      'hip' => l.limitationHip,
      'ankle' => l.limitationAnkle,
      _ => l.limitationNeck,
    };

/// Title and subtitle of a step.
(String, String) quizHeading(AppLocalizations l, int step) => switch (step) {
      0 => (l.quizGoalTitle, l.quizGoalBody),
      1 => (l.quizLevelTitle, l.quizLevelBody),
      2 => (l.quizDaysTitle, l.quizDaysBody),
      3 => (l.quizEquipmentTitle, l.quizEquipmentBody),
      4 => (l.quizFocusTitle, l.quizFocusBody),
      5 => (l.quizLimitationsTitle, l.quizLimitationsBody),
      _ => (l.quizStrengthTitle, l.quizStrengthBody),
    };

class QuizStep extends ConsumerWidget {
  const QuizStep({super.key, required this.step, this.unit = 'kg'});
  final int step;

  /// Unit for the known lifts; weights are stored in kg.
  final String unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return switch (step) {
      0 => _GoalStep(selected: state.goal, onSelect: ctrl.setGoal),
      1 => _LevelStep(selected: state.level, onSelect: ctrl.setLevel),
      2 => _DaysStep(state: state, onToggle: ctrl.toggleDay, onMinutes: ctrl.setSessionLength, isPro: _isPro(ref)),
      3 => _EquipmentStep(selected: state.equipment, onToggle: ctrl.toggleEquipment, onGym: ctrl.toggleGym),
      4 => FocusMusclesPicker(selected: state.focusMuscles, onToggle: ctrl.toggleFocus, isPro: _isPro(ref)),
      5 => _LimitationsStep(state: state, ctrl: ctrl),
      _ => _LiftsStep(values: state.strength, onChanged: ctrl.setStrength, unit: unit),
    };
  }

  static bool _isPro(WidgetRef ref) => ref.watch(entitlementProvider).value?.isPro ?? false;
}

class _GoalStep extends StatelessWidget {
  const _GoalStep({required this.selected, required this.onSelect});
  final String? selected;
  final ValueChanged<String> onSelect;

  static const _photos = {
    'muscle': 'dumbbell-curl',
    'strength': 'deadlift',
    'fat_loss': 'dumbbell-lunge',
    'general_fitness': 'kettlebell-sumo-squat',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    return TileGrid(minWidth: 140, gap: 12, rowGap: 12, children: [
      for (final MapEntry(key: goal, value: photo) in _photos.entries)
        Semantics(
          button: true,
          selected: selected == goal,
          label: goalLabel(l, goal),
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => onSelect(goal),
            child: AspectRatio(
              aspectRatio: 0.82,
              child: Stack(children: [
                Positioned.fill(child: ExercisePhoto(photo, radius: 24)),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: selected == goal ? Border.all(color: c.tint, width: 3) : null,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.45, 1],
                        colors: [Color(0x000D0B0A), Color(0xE60D0B0A)],
                      ),
                    ),
                  ),
                ),
                if (selected == goal) const Positioned(top: 12, right: 12, child: Tick()),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Text(goalLabel(l, goal), style: context.t.titleMedium!.copyWith(color: Colors.white)),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep({required this.selected, required this.onSelect});
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(children: [
      for (final (level, sub, kg) in [
        ('beginner', l.quizLevelBeginnerSub, 20.0),
        ('intermediate', l.quizLevelIntermediateSub, 62.5),
        ('advanced', l.quizLevelAdvancedSub, 180.0),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TekOption(
            title: levelLabel(l, level),
            subtitle: sub,
            selected: selected == level,
            onTap: () => onSelect(level),
            above: BarbellDrawing(weight: kg, height: 52),
          ),
        ),
    ]);
  }
}

class _DaysStep extends StatefulWidget {
  const _DaysStep({required this.state, required this.onToggle, required this.onMinutes, required this.isPro});
  final OnboardingState state;
  final bool Function(int day) onToggle;
  final ValueChanged<int> onMinutes;
  final bool isPro;

  @override
  State<_DaysStep> createState() => _DaysStepState();
}

class _DaysStepState extends State<_DaysStep> {
  bool _full = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final days = widget.state.trainingDays;
    final n = days.length;
    final threeInARow = days.any((d) => days.contains(d + 1) && days.contains(d + 2));
    final note = _full
        ? l.quizDaysFull
        : n > 4 && !widget.isPro
            ? l.quizDaysPro(n)
            : n == 1
                ? l.quizDaysOne
                : threeInARow
                    ? l.quizDaysRow
                    : l.quizDaysGood;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
        child: Column(children: [
          WeekBar(
            selectable: true,
            semanticLabel: '',
            marks: [for (var d = 1; d <= 7; d++) days.contains(d) ? DayMark.done : DayMark.rest],
            onTapDay: (d) => setState(() => _full = !widget.onToggle(d) && n > 1),
          ),
          const SizedBox(height: 14),
          MergeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$n', style: context.t.displayMedium),
                const SizedBox(width: 8),
                Flexible(child: Text(l.quizDaysCount(n), style: context.t.titleMedium)),
              ],
            ),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.quizSessionTitle, style: context.t.titleMedium),
          const SizedBox(height: 12),
          TekSegments<int>(
            items: {
              for (final m in const [30, 45, 60, 90]) m: l.quizMinutes(m)
            },
            value: widget.state.sessionLengthMin,
            onChanged: widget.onMinutes,
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Semantics(liveRegion: true, child: CoachNote(text: note)),
    ]);
  }
}

class _EquipmentStep extends StatelessWidget {
  const _EquipmentStep({required this.selected, required this.onToggle, required this.onGym});
  final List<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onGym;

  static const _photos = {
    'barbell': 'bench-press',
    'dumbbell': 'dumbbell-curl',
    'cable': 'cable-fly',
    'machine': 'leg-press',
    'bands': 'band-curl',
    'pull_up_bar': 'pull-up',
    'dip_station': 'chest-dip',
    'bench': 'dumbbell-fly',
    'smith_machine': 'smith-machine-squat',
    'trap_bar': 'trap-bar-deadlift',
    'suspension': 'suspension-biceps-curl',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      'barbell': l.quizEquipmentBarbell,
      'dumbbell': l.quizEquipmentDumbbell,
      'cable': l.quizEquipmentCable,
      'machine': l.quizEquipmentMachine,
      'bands': l.quizEquipmentBands,
      'pull_up_bar': l.quizEquipmentPullUpBar,
      'dip_station': l.quizEquipmentDipStation,
      'bench': l.quizEquipmentBench,
      'smith_machine': l.quizEquipmentSmithMachine,
      'trap_bar': l.quizEquipmentTrapBar,
      'suspension': l.quizEquipmentSuspension,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TekOption(
        title: l.quizEquipmentGym,
        subtitle: l.quizEquipmentGymSub,
        selected: kEquipmentChoices.every(selected.contains),
        onTap: onGym,
      ),
      const SizedBox(height: 16),
      TileGrid(children: [
        for (final e in kEquipmentChoices)
          TekTile(
            key: ValueKey('equipment-$e'),
            label: labels[e]!,
            selected: selected.contains(e),
            onTap: () => onToggle(e),
            picture: (side) => ExercisePhoto(_photos[e]!, width: side, height: side, radius: side * 0.21),
          ),
      ]),
    ]);
  }
}

class _LimitationsStep extends StatelessWidget {
  const _LimitationsStep({required this.state, required this.ctrl});
  final OnboardingState state;
  final OnboardingController ctrl;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TileGrid(children: [
        for (final tag in kLimitationTags)
          TekTile(
            key: ValueKey('limitation-$tag'),
            label: limitationLabel(l, tag),
            selected: state.limitations.contains(tag),
            onTap: () => ctrl.toggleLimitation(tag),
            picture: (side) => BodyAreaTile(area: tag, size: side),
          ),
        TekTile(
          key: const ValueKey('limitation-none'),
          label: l.quizLimitationsNothing,
          selected: state.limitations.isEmpty,
          onTap: () => [...state.limitations].forEach(ctrl.toggleLimitation),
          picture: (side) => DecoratedBox(
            decoration: BoxDecoration(color: c.group, borderRadius: BorderRadius.circular(side * 0.21)),
            child: Center(child: Icon(CupertinoIcons.checkmark, size: 32, color: c.text2)),
          ),
        ),
      ]),
      const SizedBox(height: 20),
      TextFormField(
        initialValue: state.limitationsNote,
        onChanged: ctrl.setLimitationsNote,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(labelText: l.quizLimitationsNote),
      ),
    ]);
  }
}

/// Known lifts: any loaded exercise of the library, with weight and reps (FR-056).
class _LiftsStep extends ConsumerStatefulWidget {
  const _LiftsStep({required this.values, required this.onChanged, required this.unit});
  final Map<String, ({double weightKg, int reps})> values;
  final void Function(String slug, ({double weightKg, int reps})? value) onChanged;
  final String unit;

  @override
  ConsumerState<_LiftsStep> createState() => _LiftsStepState();
}

class _LiftsStepState extends ConsumerState<_LiftsStep> {
  /// Rows on screen, including lifts whose weight or reps are still empty.
  late final List<String> _lifts = [...widget.values.keys];

  Future<void> _add() async {
    final slug = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddLiftSheet(exclude: _lifts.toSet()),
    );
    if (slug != null && mounted) setState(() => _lifts.add(slug));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final library = {for (final e in ref.watch(exercisesProvider).value ?? const <ExerciseModel>[]) e.slug: e};
    String name(String slug) => switch (library[slug]) {
          final e? => fr ? e.nameFr : e.nameEn,
          null => _fallbackName(slug),
        };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final slug in _lifts)
        Padding(
          key: ValueKey('lift-$slug'),
          padding: const EdgeInsets.only(bottom: 10),
          child: _LiftRow(
            slug: slug,
            name: name(slug),
            unit: widget.unit,
            value: widget.values[slug],
            onChanged: (v) => widget.onChanged(slug, v),
            onRemove: () {
              setState(() => _lifts.remove(slug));
              widget.onChanged(slug, null);
            },
          ),
        ),
      Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
          side: BorderSide(color: c.track, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('add-lift'),
          onTap: _add,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(CupertinoIcons.add, size: 20, color: c.tint),
              const SizedBox(width: 8),
              Flexible(child: Text(l.quizAddLift, style: context.t.titleMedium)),
            ]),
          ),
        ),
      ),
      if (_lifts.isEmpty) ...[const SizedBox(height: 16), CoachNote(text: l.quizStrengthNone)],
    ]);
  }

  static String _fallbackName(String slug) {
    final words = slug.replaceAll('-', ' ');
    return words[0].toUpperCase() + words.substring(1);
  }
}

class _LiftRow extends StatefulWidget {
  const _LiftRow({
    required this.slug,
    required this.name,
    required this.unit,
    required this.value,
    required this.onChanged,
    required this.onRemove,
  });
  final String slug, name, unit;
  final ({double weightKg, int reps})? value;
  final ValueChanged<({double weightKg, int reps})?> onChanged;
  final VoidCallback onRemove;

  @override
  State<_LiftRow> createState() => _LiftRowState();
}

class _LiftRowState extends State<_LiftRow> {
  late final _weight = TextEditingController(
      text: widget.value == null ? '' : formatWeight(kgToUnit(widget.value!.weightKg, widget.unit)));
  late final _reps = TextEditingController(text: widget.value?.reps.toString() ?? '');

  void _emit() {
    final w = double.tryParse(_weight.text.replaceAll(',', '.'));
    final r = int.tryParse(_reps.text);
    widget.onChanged(w != null && r != null ? (weightKg: unitToKg(w, widget.unit), reps: r) : null);
  }

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(TextEditingController controller, String label, String hint, {required bool decimal}) => Expanded(
          child: Semantics(
            label: label,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.numberWithOptions(decimal: decimal),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))],
              textAlign: TextAlign.center,
              decoration: InputDecoration(hintText: hint, isDense: true),
              onChanged: (_) => _emit(),
            ),
          ),
        );
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        ExercisePhoto(widget.slug, width: 64, height: 84),
        const SizedBox(width: 12),
        Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: Text(widget.name, style: context.t.titleMedium)),
              IconButton(
                tooltip: l.quizRemoveLift(widget.name),
                onPressed: widget.onRemove,
                icon: Icon(CupertinoIcons.xmark, size: 16, color: context.c.text2),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(children: [
                field(_weight, l.quizLiftWeight(widget.name), widget.unit, decimal: true),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('${widget.unit} ×', style: context.t.bodyMedium)),
                field(_reps, l.quizLiftReps(widget.name), l.quizReps, decimal: false),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Search over every exercise that is loaded with a weight.
class AddLiftSheet extends ConsumerStatefulWidget {
  const AddLiftSheet({super.key, required this.exclude});
  final Set<String> exclude;

  static const _loads = {'barbell', 'dumbbell', 'cable', 'machine', 'smith_machine', 'trap_bar'};
  static bool isLoaded(ExerciseModel e) => e.equipment.any(_loads.contains);

  /// Shown first, before any search.
  static const popular = [
    'barbell-squat', 'bench-press', 'deadlift', 'overhead-press', 'barbell-row', 'hip-thrust', 'leg-press', //
    'lat-pulldown', 'dumbbell-bench-press', 'romanian-deadlift',
  ];

  @override
  ConsumerState<AddLiftSheet> createState() => _AddLiftSheetState();
}

class _AddLiftSheetState extends ConsumerState<AddLiftSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final exercises = ref.watch(exercisesProvider);
    return SheetFrame(
      title: l.quizAddLift,
      subtitle: l.quizAddLiftBody,
      height: 0.86,
      child: exercises.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => CoachNote(text: l.quizLiftsUnavailable),
        data: (all) {
          final q = _query.trim().toLowerCase();
          int rank(ExerciseModel e) {
            final i = AddLiftSheet.popular.indexOf(e.slug);
            return i < 0 ? 999 : i;
          }

          final list = [
            for (final e in all)
              if (AddLiftSheet.isLoaded(e) &&
                  !widget.exclude.contains(e.slug) &&
                  (q.isEmpty || e.nameEn.toLowerCase().contains(q) || e.nameFr.toLowerCase().contains(q)))
                e,
          ]..sort((a, b) {
              final byRank = rank(a).compareTo(rank(b));
              return byRank != 0 ? byRank : (fr ? a.nameFr.compareTo(b.nameFr) : a.nameEn.compareTo(b.nameEn));
            });
          return Column(children: [
            SearchField(hint: l.friendsSearch, onChanged: (v) => setState(() => _query = v)),
            const SizedBox(height: 12),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text(l.libraryEmpty, style: context.t.bodyMedium))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, i) => TekRow(
                        key: ValueKey('pick-${list[i].slug}'),
                        photo: list[i].slug,
                        title: fr ? list[i].nameFr : list[i].nameEn,
                        subtitle: equipmentLabels(list[i].equipment, l),
                        trailing: Icon(CupertinoIcons.add, size: 20, color: context.c.tint),
                        onTap: () => Navigator.pop(context, list[i].slug),
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
