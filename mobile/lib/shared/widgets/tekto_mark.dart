import 'package:flutter/material.dart';

/// The Tekto symbol: a roof beam over a post (design/brand).
class TektoMark extends StatelessWidget {
  const TektoMark({super.key, this.size = 28, this.color = const Color(0xFFF2A274)});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _MarkPainter(color)));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final beam = Path()
      ..moveTo(8, 18)
      ..lineTo(56, 10)
      ..lineTo(56, 23)
      ..lineTo(8, 27)
      ..close();
    canvas
      ..drawPath(beam, Paint()..color = color)
      ..drawPath(
          beam,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(25, 32, 14, 24), const Radius.circular(3)),
          Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}
