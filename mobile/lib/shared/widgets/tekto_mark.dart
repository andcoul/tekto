import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'look.dart';

/// The Tekto symbol: a loaded bar whose two inner plates are yellow (design/brand).
class TektoMark extends StatelessWidget {
  const TektoMark({super.key, this.width = 34, this.color, this.plates = Palette.bumper});
  final double width;

  /// The bar and the outer plates; the text colour by default.
  final Color? color;
  final Color plates;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: CustomPaint(size: Size(width, width * 24 / 34), painter: _MarkPainter(color ?? context.c.text, plates)));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color, this.plates);
  final Color color, plates;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 34)
      ..drawPath(svgPath('M0 10.5h34v3H0zM5 5h4v14H5zM25 5h4v14h-4z'), Paint()..color = color)
      ..drawPath(svgPath('M10 0h5v24h-5zM19 0h5v24h-5z'), Paint()..color = plates);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color || old.plates != plates;
}

/// The symbol with the name.
class TektoBrand extends StatelessWidget {
  const TektoBrand({super.key});

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const TektoMark(),
          const SizedBox(width: 9),
          Text('Tekto', style: AppText.button(24, color: context.c.text)),
        ]),
      );
}
