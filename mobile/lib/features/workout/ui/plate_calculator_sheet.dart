import 'package:flutter/material.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/plate_calculator.dart';

/// Bottom sheet showing the plates per side for a barbell weight (FR-042, T122). Works offline;
/// weights are in the user's unit. Starts from the current set's weight and can be edited.
class PlateCalculatorSheet extends StatefulWidget {
  const PlateCalculatorSheet({super.key, required this.initialWeight, required this.unit});

  final double initialWeight;

  /// 'kg' | 'lb'.
  final String unit;

  @override
  State<PlateCalculatorSheet> createState() => _PlateCalculatorSheetState();
}

class _PlateCalculatorSheetState extends State<PlateCalculatorSheet> {
  late final TextEditingController _controller = TextEditingController(text: formatWeight(widget.initialWeight));
  late double _weight = widget.initialWeight;

  /// Plate sizes need two decimals (1.25 kg); weights use the shared one-decimal format.
  static String _format(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.c, unit = widget.unit;
    final load = plateLoad(_weight, unit: unit);
    final step = unit == 'lb' ? 5.0 : 2.5;
    final counts = <double, int>{};
    for (final p in load.perSide) {
      counts.update(p, (n) => n + 1, ifAbsent: () => 1);
    }
    void nudge(double by) => setState(() {
          _weight = (_weight + by).clamp(0, 999).toDouble();
          _controller.text = formatWeight(_weight);
        });

    return SheetFrame(
      title: l.platesTitle,
      subtitle: l.platesBarWeight('${_format(load.bar)} $unit'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          RoundButton(
              icon: CupertinoIcons.minus,
              size: 56,
              iconSize: 22,
              label: l.workoutLessWeight(_format(step), unit),
              onPressed: () => nudge(-step)),
          Expanded(
            child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: IntrinsicWidth(
                      child: Semantics(
                        label: l.platesWeightLabel,
                        child: TextField(
                          controller: _controller,
                          textAlign: TextAlign.center,
                          style: AppText.hero(64, color: c.text),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                              filled: false,
                              isCollapsed: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none),
                          onChanged: (v) => setState(() => _weight = parseWeight(v) ?? 0),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(unit, style: context.t.headlineSmall!.copyWith(color: c.text2)),
                ]),
          ),
          RoundButton(
              icon: CupertinoIcons.plus,
              size: 56,
              iconSize: 22,
              label: l.workoutMoreWeight(_format(step), unit),
              onPressed: () => nudge(step)),
        ]),
        const SizedBox(height: 8),
        BarbellDrawing(weight: load.loadable, unit: unit, height: 90),
        const SizedBox(height: 12),
        TekGroup(children: [
          if (counts.isEmpty) TekRow(title: l.platesEmptyBar),
          for (final MapEntry(key: plate, value: n) in counts.entries)
            TekRow(title: '${_format(plate)} $unit', value: l.platesEach(n)),
        ]),
        if (!load.exact && _weight > load.bar) ...[
          const SizedBox(height: 12),
          Text(l.platesNotExact('${_format(_weight)} $unit', '${_format(load.loadable)} $unit'),
              style: context.t.bodyMedium!.copyWith(color: c.text)),
        ],
        const SizedBox(height: 16),
        ElevatedButton(onPressed: () => Navigator.pop(context, unitToKg(_weight, unit)), child: Text(l.doneButton)),
      ]),
    );
  }
}
