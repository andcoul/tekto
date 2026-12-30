import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/plate_calculator.dart';

/// "2.5", "25", "1.25".
String plateText(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

/// One end of the bar with the plates to load, each with its weight on it. The full width of the
/// screen; the bar runs off both sides.
class LoadedBar extends StatelessWidget {
  const LoadedBar({super.key, required this.load, required this.unit, this.height = 118});
  final PlateLoad load;
  final String unit;
  final double height;

  /// Width, height and colour of each plate, by its place among the sizes: the biggest first.
  static final _kg = {
    25.0: (38.0, 118.0, Palette.carbon),
    20.0: (34.0, 118.0, Palette.steel),
    15.0: (30.0, 118.0, Palette.steel),
    10.0: (26.0, 96.0, Palette.carbon),
    5.0: (22.0, 74.0, Palette.steel),
    2.5: (28.0, 60.0, Palette.carbon),
    1.25: (35.0, 46.0, Palette.bumper),
  };
  static final _lb = {
    45.0: (38.0, 118.0, Palette.carbon),
    35.0: (34.0, 118.0, Palette.steel),
    25.0: (30.0, 104.0, Palette.steel),
    10.0: (26.0, 82.0, Palette.carbon),
    5.0: (22.0, 66.0, Palette.steel),
    2.5: (28.0, 46.0, Palette.bumper),
  };

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(builder: (context, box) {
            final sizes = unit == 'lb' ? _lb : _kg;
            final plates = [for (final p in load.perSide) (p, sizes[p]!)];
            final total = plates.fold(0.0, (sum, p) => sum + p.$2.$1 + 3);
            // A very heavy bar draws thinner plates, so all of them fit.
            final room = box.maxWidth - 106 - 24;
            final fit = total > room ? room / total : 1.0, tall = height / 118;
            return Row(children: [
              Container(width: 96, height: 12, color: Palette.zinc),
              Container(width: 10, height: 38 * tall, color: Palette.carbon),
              for (final (weight, (w, h, color)) in plates)
                Container(
                  width: w * fit,
                  height: h * tall,
                  margin: EdgeInsets.only(right: 3 * fit),
                  color: color,
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(plateText(weight),
                        textScaler: TextScaler.noScaling,
                        style: AppText.number(13, color: color == Palette.bumper ? Palette.carbon : Palette.chalk)),
                  ),
                ),
              const Expanded(child: SizedBox(height: 20, child: ColoredBox(color: Palette.zinc))),
            ]);
          }),
        ),
      );
}
