import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/services/form_check/body_points.dart';
import '../../../shared/services/form_check/pose_analyzer.dart';

/// Drawn over the live camera: the corners of the picture to stay in, the joints with the lines
/// between them, and the joint the lift is judged by in yellow with its level.
class BodyOverlay extends StatelessWidget {
  const BodyOverlay(
      {super.key, required this.body, required this.view, required this.liftKey, required this.aspect, this.tag});
  final BodyPoints? body;
  final BodyView view;
  final String liftKey;

  /// Height of the upright camera picture for a width of 1.
  final double aspect;

  /// "Depth good", beside the level line.
  final String? tag;

  /// Where a point of the camera picture is on a screen of [size], which the picture covers.
  static Offset place(Offset p, Size size, double aspect) {
    final width = math.max(size.width, size.height / aspect), height = width * aspect;
    return Offset((size.width - width) / 2 + p.dx * width, (size.height - height) / 2 + p.dy * height);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final keys = [
          for (final k in BodyPoints.keyJoints(liftKey))
            if (body?.at[k] case final p?) place(p, size, aspect)
        ];
        final level = keys.isEmpty ? null : keys.reduce((a, b) => a.dx > b.dx ? a : b);
        return Stack(fit: StackFit.expand, children: [
          CustomPaint(painter: _BodyPainter(body, view, liftKey, aspect, level, MediaQuery.viewPaddingOf(context))),
          if (tag != null && level != null)
            Positioned(
              right: 18,
              top: (level.dy + 10).clamp(0, size.height - 40),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 7, 14, 7),
                decoration: const ShapeDecoration(color: Palette.carbon, shape: SlantBorder(cut: 9, right: false)),
                child: Text(tag!,
                    style: context.t.labelLarge!
                        .copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: Palette.chalk)),
              ),
            ),
        ]);
      });
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.body, this.view, this.liftKey, this.aspect, this.level, this.safe);
  final BodyPoints? body;
  final BodyView view;
  final String liftKey;
  final double aspect;
  final Offset? level;
  final EdgeInsets safe;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Palette.chalk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final top = safe.top + 223, bottom = size.height - safe.bottom - 146, right = size.width - 22;
    if (bottom - top > 120) {
      canvas.drawPath(
          Path()
            ..moveTo(22, top + 34)
            ..relativeLineTo(0, -34)
            ..relativeLineTo(34, 0)
            ..moveTo(right, top + 34)
            ..relativeLineTo(0, -34)
            ..relativeLineTo(-34, 0)
            ..moveTo(22, bottom - 34)
            ..relativeLineTo(0, 34)
            ..relativeLineTo(34, 0)
            ..moveTo(right, bottom - 34)
            ..relativeLineTo(0, 34)
            ..relativeLineTo(-34, 0),
          line);
    }
    final body = this.body;
    if (body == null) return;
    if (level case final at?) {
      final dash = Paint()
        ..color = Palette.chalk
        ..strokeWidth = 2;
      for (var x = at.dx; x < size.width - 18; x += 11) {
        canvas.drawLine(Offset(x, at.dy), Offset(math.min(x + 5, size.width - 18), at.dy), dash);
      }
    }
    final limb = Paint()
      ..color = Palette.chalk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;
    final joints = <Offset>{}, keys = <Offset>{};
    final judged = BodyPoints.keyJoints(liftKey);
    for (final chain in body.lines(view)) {
      Offset? from;
      for (final (i, type) in chain.indexed) {
        final p = body.at[type];
        if (p == null) {
          from = null;
          continue;
        }
        final at = BodyOverlay.place(p, size, aspect);
        if (from != null) canvas.drawLine(from, at, limb);
        // The tip of the foot ends the line without a joint.
        if (judged.contains(type)) {
          keys.add(at);
        } else if (i < 5) {
          joints.add(at);
        }
        from = at;
      }
    }
    void joint(Offset at, double r, Color fill, Color edge) => canvas
      ..drawCircle(at, r, Paint()..color = fill)
      ..drawCircle(
          at,
          r,
          Paint()
            ..color = edge
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4);
    for (final at in joints) {
      joint(at, 7, Palette.carbon, Palette.chalk);
    }
    for (final at in keys) {
      joint(at, 10, Palette.bumper, Palette.carbon);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.body != body || old.level != level || old.aspect != aspect || old.safe != safe;
}
