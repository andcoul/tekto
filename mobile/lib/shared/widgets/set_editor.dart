import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../utils/weight_units.dart';
import '../../core/theme/app_theme.dart';
import 'look.dart';

/// The set to log now. The weight is edited at the top of the screen and the reps in the set's own
/// row, so both read and change this one draft. Values reach the log in kg.
class SetDraft extends ChangeNotifier {
  SetDraft({required this.unit, required int repsMin, double? weightKg, int? reps})
      : field = TextEditingController(text: weightKg == null ? '' : formatWeight(kgToUnit(weightKg, unit))),
        _reps = reps ?? repsMin {
    field.addListener(notifyListeners);
  }

  /// 'kg' | 'lb' — what the user sees and types.
  final String unit;
  final TextEditingController field;
  int _reps;
  bool _saving = false;

  int get reps => _reps;
  double get step => unit == 'lb' ? 5 : 2.5;

  /// The weight shown now, in [unit].
  double get weight => parseWeight(field.text) ?? 0;

  /// Fills in a weight chosen elsewhere, such as the plate calculator.
  void setWeightKg(double kg) => field.text = formatWeight(kgToUnit(kg, unit));

  void nudge(double by) {
    HapticFeedback.selectionClick();
    field.text = formatWeight((weight + by).clamp(0, 999).toDouble());
  }

  void changeReps(int by) {
    HapticFeedback.selectionClick();
    _reps = (_reps + by).clamp(1, 999);
    notifyListeners();
  }

  /// Saves the set with [onLog]. A weight that is not a number saves nothing.
  Future<void> log(Future<void> Function(double weightKg, int reps) onLog) async {
    if (_saving) return;
    final typed = field.text.trim().isEmpty ? 0.0 : parseWeight(field.text);
    if (typed == null) return;
    _saving = true;
    try {
      await HapticFeedback.lightImpact();
      await onLog(unitToKg(typed, unit), _reps);
    } finally {
      _saving = false;
    }
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }
}

/// The weight as a very large number between a minus and a plus. Tap the number to type it.
class WeightEditor extends StatelessWidget {
  const WeightEditor({super.key, required this.draft});
  final SetDraft draft;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final unit = draft.unit == 'lb' ? l.unitLb : l.unitKg;
    final step = formatWeight(draft.step);
    Widget button(LookIcon icon, String label, double by) => SlantIconButton(
          icon: icon,
          label: label,
          width: 52,
          height: 52,
          cut: AppSizes.slantMd,
          color: c.text,
          iconColor: c.bg,
          onPressed: () => draft.nudge(by),
        );
    return Row(children: [
      button(LookIcons.minus, l.workoutLessWeight(step, unit), -draft.step),
      Expanded(
        child: SizedBox(
          height: 96,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MediaQuery.withNoTextScaling(
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const SizedBox(width: 6),
                    IntrinsicWidth(
                      child: Semantics(
                        label: l.workoutWeightLabel,
                        child: TextField(
                          key: const Key('weight-input'),
                          controller: draft.field,
                          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                          textAlign: TextAlign.center,
                          style: AppText.figure(100, color: c.text),
                          cursorColor: c.text,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: AppText.figure(100, color: c.text2),
                            filled: false,
                            isCollapsed: true,
                            contentPadding: const EdgeInsets.only(right: 6),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    Text(unit, style: AppText.unit(28, color: c.text)),
                    const SizedBox(width: 6),
                  ]),
            ),
          ),
        ),
      ),
      button(LookIcons.plus, l.workoutMoreWeight(step, unit), draft.step),
    ]);
  }
}

/// How the sets of one exercise stand.
enum SetRowState { done, now, later }

/// One set of the exercise: its number, the weight, the reps and whether it is done. The set to do
/// now carries the buttons for its reps.
class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.number,
    required this.state,
    required this.weight,
    required this.reps,
    this.record = false,
    this.effort,
    this.draft,
    this.onTap,
  });

  final int number;
  final SetRowState state;

  /// "102.5 kg"; empty for a set without weight.
  final String weight;
  final String reps;
  final bool record;

  /// "Effort 8", when it was given.
  final String? effort;

  /// Set to change the reps in the row.
  final SetDraft? draft;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final color = state == SetRowState.later ? c.text2 : c.text;
    final note = [if (record) l.workoutNewPR, if (effort != null) effort!].join(', ');
    final small = context.t.labelLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: color);
    final editing = draft != null;
    Widget step(LookIcon icon, String label, VoidCallback? onPressed) => Pressable(
          onTap: onPressed,
          label: label,
          tooltip: label,
          child: SizedBox(
            width: 40,
            height: 50,
            child: Center(child: LookGlyph(icon, size: 15, color: onPressed == null ? c.text2 : c.text)),
          ),
        );
    final name = Text(l.workoutSetN(number), style: small);
    final load = Text(weight, style: AppText.number(21, color: color));
    final repsEditor = [
      if (editing) ...[
        step(LookIcons.minus, l.workoutFewerReps, draft!.reps > 1 ? () => draft!.changeReps(-1) : null),
        Semantics(
          liveRegion: true,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: '${draft!.reps}', style: AppText.number(21, color: color)),
              TextSpan(text: ' ${l.workoutRepsWord(draft!.reps)}'),
            ]),
            key: const Key('reps-value'),
            style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ),
        step(LookIcons.plus, l.workoutMoreReps, () => draft!.changeReps(1)),
      ],
    ];
    final repsText = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(reps, style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.2, color: color)),
      if (note.isNotEmpty)
        Text(note, style: context.t.labelMedium!.copyWith(fontWeight: FontWeight.w700, color: c.text)),
    ]);
    final check = SizedBox(
      width: 34,
      child: Align(
        alignment: Alignment.centerRight,
        child: state == SetRowState.done ? LookGlyph(LookIcons.done, color: c.text) : null,
      ),
    );
    final row = Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.only(left: 14, right: editing ? 0 : 14),
      color: state == SetRowState.now ? c.fill : c.group,
      child: largeText(context)
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [name, load]),
                    if (editing)
                      Transform.translate(
                          offset: const Offset(-12, 0),
                          child: Row(mainAxisSize: MainAxisSize.min, children: repsEditor))
                    else
                      repsText,
                  ]),
                ),
                if (!editing) check,
              ]),
            )
          : Row(children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 62),
                child: Padding(padding: const EdgeInsets.only(right: 8), child: name),
              ),
              Expanded(flex: 14, child: load),
              if (editing) ...repsEditor else ...[Expanded(flex: 9, child: repsText), check],
            ]),
    );
    if (editing) return row;
    return MergeSemantics(
      child: Semantics(
        checked: state == SetRowState.done,
        child: onTap == null ? row : Pressable(onTap: onTap, center: false, child: row),
      ),
    );
  }
}
