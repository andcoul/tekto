import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../utils/weight_units.dart';
import 'tek.dart';

/// The set to log now: weight and reps in large digits side by side, each with a
/// plus and a minus, so the exercise stays visible above. Values reach [onLog] in kg.
class SetEditor extends StatefulWidget {
  const SetEditor({
    super.key,
    required this.setNumber,
    required this.unit,
    required this.repsMin,
    required this.onLog,
    this.weightKg,
    this.reps,
  });

  final int setNumber;

  /// 'kg' | 'lb' — what the user sees and types.
  final String unit;
  final int repsMin;
  final double? weightKg;
  final int? reps;

  final Future<void> Function(double weightKg, int reps) onLog;

  @override
  State<SetEditor> createState() => SetEditorState();
}

class SetEditorState extends State<SetEditor> {
  late final TextEditingController _weight =
      TextEditingController(text: widget.weightKg == null ? '' : formatWeight(kgToUnit(widget.weightKg!, widget.unit)));
  late int _reps = widget.reps ?? widget.repsMin;
  bool _saving = false;

  double get _step => widget.unit == 'lb' ? 5 : 2.5;
  double get _typed => parseWeight(_weight.text) ?? 0;

  /// The weight shown now, in [SetEditor.unit].
  double get weight => _typed;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  /// Fills in a weight chosen elsewhere, such as the plate calculator.
  void setWeightKg(double kg) => setState(() => _weight.text = formatWeight(kgToUnit(kg, widget.unit)));

  void _nudge(double by) {
    HapticFeedback.selectionClick();
    setState(() => _weight.text = formatWeight((_typed + by).clamp(0, 999).toDouble()));
  }

  void _changeReps(int by) {
    HapticFeedback.selectionClick();
    setState(() => _reps += by);
  }

  /// Saves the set. A weight that is not a number keeps the editor open.
  Future<void> log() async {
    if (_saving) return;
    final typed = _weight.text.trim().isEmpty ? 0.0 : parseWeight(_weight.text);
    if (typed == null) return;
    setState(() => _saving = true);
    await HapticFeedback.lightImpact();
    await widget.onLog(unitToKg(typed, widget.unit), _reps);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final unit = widget.unit == 'lb' ? l.unitLb : l.unitKg;
    final step = formatWeight(_step);
    final word = context.t.titleMedium!.copyWith(color: c.text2);
    Widget panel(Widget value, Widget less, Widget more) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
            decoration: BoxDecoration(
                color: c.group.withValues(alpha: 0.86), borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg)),
            child: Column(children: [
              SizedBox(height: 60, width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, child: value)),
              const SizedBox(height: 6),
              Row(children: [Expanded(child: less), const SizedBox(width: 8), Expanded(child: more)]),
            ]),
          ),
        );
    Widget button(IconData icon, String label, VoidCallback? onPressed) => IconButton(
          icon: Icon(icon, size: 22),
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: c.fill,
            foregroundColor: c.text,
            disabledBackgroundColor: c.fill.withValues(alpha: 0.5),
            minimumSize: const Size(48, 48),
            shape: const StadiumBorder(),
          ),
        );
    return Row(children: [
      panel(
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                IntrinsicWidth(
                  child: Semantics(
                    label: l.workoutWeightLabel,
                    child: TextField(
                      key: const Key('weight-input'),
                      controller: _weight,
                      onChanged: (_) => setState(() {}),
                      textAlign: TextAlign.center,
                      style: AppText.hero(52, color: c.text),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: AppText.hero(52, color: c.text2),
                        filled: false,
                        isCollapsed: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(unit, style: word),
              ]),
        ),
        button(CupertinoIcons.minus, l.workoutLessWeight(step, unit), () => _nudge(-_step)),
        button(CupertinoIcons.plus, l.workoutMoreWeight(step, unit), () => _nudge(_step)),
      ),
      const SizedBox(width: 10),
      panel(
        MergeSemantics(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$_reps', key: const Key('reps-value'), style: AppText.hero(52, color: c.text)),
                  const SizedBox(width: 5),
                  Text(l.workoutRepsWord(_reps), style: word),
                ]),
          ),
        ),
        button(CupertinoIcons.minus, l.workoutFewerReps, _reps > 1 ? () => _changeReps(-1) : null),
        button(CupertinoIcons.plus, l.workoutMoreReps, () => _changeReps(1)),
      ),
    ]);
  }
}

/// All sets of the exercise at a glance: what was lifted, the current one outlined, the rest.
class SetStrip extends StatelessWidget {
  const SetStrip(
      {super.key,
      required this.planExerciseId,
      required this.total,
      required this.current,
      required this.unit,
      required this.logged});
  final String planExerciseId;
  final int total, current;
  final String unit;
  final List<({double weightKg, int reps, bool record})> logged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final unitLabel = unit == 'lb' ? l.unitLb : l.unitKg;
    return Row(children: [
      for (var n = 1; n <= total || n <= logged.length; n++)
        Expanded(
          child: Builder(builder: (context) {
            final s = n <= logged.length ? logged[n - 1] : null;
            final weight = s == null ? '' : formatWeight(kgToUnit(s.weightKg, unit));
            return Semantics(
              label: s == null
                  ? l.workoutSetN(n)
                  : '${l.workoutSetN(n)}: ${l.workoutSetDone(weight, unitLabel, s.reps)}${s.record ? '. ${l.workoutNewPR}' : ''}',
              excludeSemantics: true,
              child: Container(
                key: ValueKey('set-$planExerciseId-$n'),
                height: 40,
                margin: EdgeInsets.only(left: n == 1 ? 0 : 6),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: s != null
                      ? (s.record ? TekColors.bronze : c.soft)
                      : n == current
                          ? null
                          : c.fill,
                  border: s == null && n == current ? Border.all(color: c.tint, width: 2) : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(s == null ? l.workoutSetN(n) : '$weight × ${s.reps}',
                      style: context.t.labelLarge!.copyWith(
                        fontSize: 13,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: s == null ? (n == current ? c.text : c.text2) : (s.record ? TekColors.onBronze : c.tint),
                      )),
                ),
              ),
            );
          }),
        ),
    ]);
  }
}
