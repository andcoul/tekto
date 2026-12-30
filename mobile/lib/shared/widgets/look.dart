// The graphic language of the approved design (2026-12-30, design/README.md): slanted shapes, photos
// cut on the diagonal, plates and bars as data, and the icon set. Colours come from `context.c`.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'photo_focus.dart';

// ── Icons ──────────────────────────────────────────────────────────────────────────────────

/// One icon of the design: SVG path data on a [w] × [h] grid, filled or drawn with a line of [stroke].
class LookIcon {
  const LookIcon(this.w, this.h, this.path, {this.stroke, this.fillPath, this.circles = const []});
  final double w, h;
  final String path;

  /// Line width; null fills the shape.
  final double? stroke;

  /// A filled part beside the lines (the body of the lock).
  final String? fillPath;

  /// Circles drawn like the path: x, y, radius.
  final List<(double, double, double)> circles;
}

abstract final class LookIcons {
  static const home = LookIcon(22, 22, 'M11 2.5 2 10v10h6v-6h6v6h6V10z', stroke: 2);
  static const homeOn = LookIcon(22, 22, 'M11 1 1 9.5V21h7v-7h6v7h7V9.5z');
  static const gallery = LookIcon(22, 22, 'M2 2h8v11H2zM12 2h8v6h-8zM12 10h8v10h-8zM2 15h8v5H2z', stroke: 2);
  static const galleryOn = LookIcon(22, 22, 'M1 1h9v12H1zM12 1h9v7h-9zM12 10h9v11h-9zM1 15h9v6H1z');
  static const progress = LookIcon(22, 22, 'M2 20V13h4v7zM9 20V8h4v12zM16 20V2h4v18z', stroke: 2);
  static const progressOn = LookIcon(22, 22, 'M1 21V12h6v9zM8 21V7h6v14zM15 21V1h6v20z');
  static const coach = LookIcon(22, 22, 'M2 3h18v13h-9l-5 4v-4H2z', stroke: 2);
  static const coachOn = LookIcon(22, 22, 'M1 2h20v15H11.5L5 22v-5H1z');
  static const barbell = LookIcon(34, 22, 'M0 9.5h34v3H0zM4 5h4v12H4zM26 5h4v12h-4zM9 1h5v20H9zM20 1h5v20h-5z');
  static const chevrons = LookIcon(26, 18, 'M4 0h6l7 9-7 9H4l7-9zM13 0h6l7 9-7 9h-6l7-9z');

  /// The coach: two chevrons going up.
  static const rise = LookIcon(30, 34, 'M0 12 15 0l15 12v8L15 8 0 20zM0 26l15-12 15 12v8L15 22 0 34z');
  static const send = LookIcon(20, 20, 'M10 1 1 10v6l9-9 9 9v-6z');
  static const play = LookIcon(13, 16, 'M0 0l13 8-13 8z');
  static const back = LookIcon(18, 18, 'M12 2 5 9l7 7', stroke: 3);
  static const forward = LookIcon(18, 18, 'M6 2 13 9l-7 7', stroke: 3);
  static const search = LookIcon(20, 20, 'M13 13l5.5 5.5', stroke: 2.4, circles: [(8.5, 8.5, 6)]);
  static const grid = LookIcon(20, 20, 'M1 1h8v10H1zM11 1h8v6h-8zM11 9h8v10h-8zM1 13h8v6H1z');
  static const list = LookIcon(20, 20, 'M1 2h18v4H1zM1 8h18v4H1zM1 14h18v4H1z');
  static const camera =
      LookIcon(22, 18, 'M1.5 4h4.5l2-2.5h6L16 4h4.5v12.5h-19z', stroke: 2.2, circles: [(11, 10, 3.5)]);
  static const lock = LookIcon(14, 16, 'M3 7V5a4 4 0 0 1 8 0v2', stroke: 2.2, fillPath: 'M0 7h14v9H0z');
  static const person = LookIcon(20, 20, 'M3 18c.6-4 3.3-6 7-6s6.4 2 7 6', stroke: 2, circles: [(10, 6.5, 3.5)]);
  static const download = LookIcon(22, 22, 'M11 2v12M5.5 9 11 14.5 16.5 9M3 19.5h16', stroke: 2.6);
  static const saved = LookIcon(22, 22, 'M3 11.5 8.5 17 19 5', stroke: 2.6);
  static const done = LookIcon(24, 20, 'M2 10.5 9 17 22 3', stroke: 4);
  static const minus = LookIcon(20, 20, 'M1 8h18v4H1z');
  static const plus = LookIcon(20, 20, 'M8 1h4v7h7v4h-7v7H8v-7H1V8h7z');
  static const close = LookIcon(18, 18, 'M2.5 2.5l13 13M15.5 2.5l-13 13', stroke: 3);
  static const filter = LookIcon(20, 20, 'M1 3h18v3H1zM4 8.5h12v3H4zM7 14h6v3H7z');
}

/// Draws a [LookIcon]. Decorative: the control around it carries the label.
class LookGlyph extends StatelessWidget {
  const LookGlyph(this.icon, {super.key, this.size, this.color});
  final LookIcon icon;

  /// Width; the icon's own width by default.
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final w = size ?? icon.w;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(w, w * icon.h / icon.w),
        painter: _GlyphPainter(icon, color ?? IconTheme.of(context).color ?? context.c.text),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.icon, this.color);
  final LookIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / icon.w);
    final fill = Paint()..color = color;
    final paint = icon.stroke == null
        ? fill
        : (Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = icon.stroke!
          ..strokeJoin = StrokeJoin.miter);
    canvas.drawPath(svgPath(icon.path), paint);
    if (icon.fillPath case final d?) canvas.drawPath(svgPath(d), fill);
    for (final (x, y, r) in icon.circles) {
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.icon != icon || old.color != color;
}

final _paths = <String, Path>{};

/// Path of the SVG data [d], with the commands the design uses (M L H V C S A Z, both cases).
Path svgPath(String d) => _paths.putIfAbsent(d, () {
      final path = Path();
      final tokens = RegExp(r'[a-zA-Z]|-?(?:\d+\.\d+|\d+|\.\d+)').allMatches(d).map((m) => m.group(0)!).toList();
      var i = 0, x = 0.0, y = 0.0, sx = 0.0, sy = 0.0, cx = 0.0, cy = 0.0, op = 'M';
      double n() => double.parse(tokens[i++]);
      while (i < tokens.length) {
        if (RegExp('[a-zA-Z]').hasMatch(tokens[i])) {
          op = tokens[i++];
        } else if (op == 'M' || op == 'm') {
          op = op == 'M' ? 'L' : 'l'; // more points after a move are lines
        }
        final rel = op == op.toLowerCase(), dx = rel ? x : 0.0, dy = rel ? y : 0.0;
        switch (op.toUpperCase()) {
          case 'M':
            x = sx = n() + dx;
            y = sy = n() + dy;
            path.moveTo(x, y);
          case 'L':
            x = n() + dx;
            y = n() + dy;
            path.lineTo(x, y);
          case 'H':
            x = n() + dx;
            path.lineTo(x, y);
          case 'V':
            y = n() + dy;
            path.lineTo(x, y);
          case 'C' || 'S':
            final smooth = op.toUpperCase() == 'S';
            final x1 = smooth ? 2 * x - cx : n() + dx, y1 = smooth ? 2 * y - cy : n() + dy;
            cx = n() + dx;
            cy = n() + dy;
            x = n() + dx;
            y = n() + dy;
            path.cubicTo(x1, y1, cx, cy, x, y);
          case 'A':
            final rx = n(), ry = n(), turn = n(), large = n() == 1, sweep = n() == 1;
            x = n() + dx;
            y = n() + dy;
            path.arcToPoint(Offset(x, y),
                radius: Radius.elliptical(rx, ry), rotation: turn, largeArc: large, clockwise: sweep);
          case 'Z':
            path.close();
            x = sx;
            y = sy;
          default:
            throw FormatException('Unknown path command', op);
        }
      }
      return path;
    });

// ── Cut shapes ─────────────────────────────────────────────────────────────────────────────

/// A photo whose lower edge rises to the right: the left side is full height, the right side ends at
/// [share] of it.
class HeroCut extends CustomClipper<Path> {
  const HeroCut(this.share);
  final double share;

  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height * share)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(HeroCut old) => old.share != share;
}

/// A block whose lower edge rises to the right by [cut], whatever its height.
class BottomCut extends CustomClipper<Path> {
  const BottomCut(this.cut);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(BottomCut old) => old.cut != cut;
}

/// A tile whose top and bottom edges both rise to the right by [cut].
class TileCut extends CustomClipper<Path> {
  const TileCut([this.cut = 22]);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, cut)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(TileCut old) => old.cut != cut;
}

/// Clips [child] with a [SlantBorder].
class SlantClip extends StatelessWidget {
  const SlantClip({super.key, this.cut = AppSizes.slantMd, this.left = true, this.right = true, required this.child});
  final double cut;
  final bool left, right;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipPath(
        clipper: ShapeBorderClipper(shape: SlantBorder(cut: cut, left: left, right: right)),
        child: child,
      );
}

/// Three wide slashes in the top right corner of a page.
class SlashBackdrop extends StatelessWidget {
  const SlashBackdrop({super.key, this.height = 150});
  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: CustomPaint(size: Size(double.infinity, height), painter: _SlashPainter(context.c.group)),
        ),
      );
}

class _SlashPainter extends CustomPainter {
  _SlashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width - 390, 0)
      ..drawPath(svgPath('M390 0v46l-75-46zM390 66v34L222 0h56zM390 118v14L170 0h24z'), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.color != color;
}

/// Rows of dots that grow downwards, behind the number on a Chalk block.
class Halftone extends StatelessWidget {
  const Halftone({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child:
              CustomPaint(size: const Size(180, 150), painter: _HalftonePainter(context.c.text.withValues(alpha: .09))),
        ),
      );
}

class _HalftonePainter extends CustomPainter {
  _HalftonePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var row = 0; row < 7; row++) {
      for (var x = row.isOdd ? 11.0 : 0.0; x < size.width + 6; x += 22) {
        canvas.drawCircle(Offset(x, 6 + row * 22), 1.2 + row * .72, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HalftonePainter old) => old.color != color;
}

// ── Photos ─────────────────────────────────────────────────────────────────────────────────

/// An equipment picture of the design (assets/images/look).
class LookPhoto extends StatelessWidget {
  const LookPhoto(this.name, {super.key, this.alignment = Alignment.center});
  final String name;
  final Alignment alignment;

  static String asset(String name) => 'assets/images/look/$name.jpg';

  @override
  Widget build(BuildContext context) => Image.asset(asset(name),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      alignment: alignment,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => const ColoredBox(color: Palette.rack));
}

/// Picture filling the top of a page, cut on the diagonal, with dark ends for the text on it.
class CutPhoto extends StatelessWidget {
  const CutPhoto({
    super.key,
    required this.child,
    required this.height,
    this.share = .82,
    this.stops = const [0, .3, .62, 1],
    this.shade = const [.55, 0, 0, .82],
    this.overlay,
  });
  final Widget child;
  final double height, share;
  final List<double> stops, shade;

  /// Drawn on the picture, inside the cut.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: ClipPath(
          clipper: HeroCut(share),
          child: Stack(fit: StackFit.expand, children: [
            child,
            Shade(stops: stops, shade: shade),
            if (overlay != null) overlay!,
          ]),
        ),
      );
}

/// Carbon over a photo, from top to bottom, with the opacity [shade] at each stop.
class Shade extends StatelessWidget {
  const Shade({super.key, required this.stops, required this.shade});
  final List<double> stops, shade;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: stops,
              colors: [for (final a in shade) Palette.carbon.withValues(alpha: a)],
            ),
          ),
        ),
      );
}

/// Exercise photo in a row, its right edge cut to a slant.
class SlantPhoto extends StatelessWidget {
  const SlantPhoto(this.asset, {super.key, this.width = 92, this.height = 68, this.cut = 15});
  final String asset;
  final double width, height, cut;

  @override
  Widget build(BuildContext context) => SlantClip(
        cut: cut,
        left: false,
        child: FocusPhoto(asset,
            width: width,
            height: height,
            fallback: (context) => Container(width: width, height: height, color: context.c.fill)),
      );
}

// ── Titles ─────────────────────────────────────────────────────────────────────────────────

/// A title that is as big as its room allows: on one line, or on [maxLines] when one line would make
/// it small. Never cut off, in any language.
class FitTitle extends StatelessWidget {
  const FitTitle(this.text,
      {super.key, this.size = 72, this.stackedSize, this.maxLines = 1, this.height = .88, this.color, this.width = 62});
  final String text;

  /// The size on one line, and the largest size on several.
  final double size;
  final double? stackedSize;
  final int maxLines;
  final double height, width;
  final Color? color;

  /// [words] over [lines] lines, as even as possible.
  static List<String> _split(List<String> words, int lines, double Function(String) measure) {
    if (lines == 1 || words.length < 2) return [words.join(' ')];
    var best = [words.join(' ')], width = double.infinity;
    for (var i = 1; i < words.length; i++) {
      final option = [words.take(i).join(' '), ..._split(words.sublist(i), lines - 1, measure)];
      final widest = option.map(measure).reduce(math.max);
      if (widest < width) {
        width = widest;
        best = option;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        label: text,
        excludeSemantics: true,
        child: LayoutBuilder(builder: (context, box) {
          final style = AppText.title(size, color: color ?? context.c.text, height: height, width: width);
          double measure(String s) => _measure(s, style);
          final words = text.trim().split(RegExp(r'\s+'));
          var lines = [words.join(' ')], best = math.min(size, box.maxWidth / measure(lines.first) * size);
          if (best < size * .66) {
            for (var n = 2; n <= math.min(maxLines, words.length); n++) {
              final option = _split(words, n, measure);
              final fit =
                  math.min(stackedSize ?? size * .72, box.maxWidth / option.map(measure).reduce(math.max) * size);
              if (fit > best * 1.1) (lines, best) = (option, fit);
            }
          }
          return Text(lines.join('\n'),
              textScaler: TextScaler.noScaling, softWrap: false, style: style.copyWith(fontSize: best));
        }),
      );
}

/// Text so large that rows with several columns become columns with several rows.
bool largeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) > 14;

/// Text that wraps as usual, drawn smaller when its longest word would not fit on a line: a word is
/// never cut in two, also in French and with very large text.
class WholeWords extends StatelessWidget {
  const WholeWords(this.text, {super.key, this.style, this.textAlign});
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    final scaler = MediaQuery.textScalerOf(context), size = style.fontSize ?? 16;
    return LayoutBuilder(builder: (context, box) {
      final longest = text.split(RegExp(r'\s+')).map((w) => _measure(w, style)).reduce(math.max);
      final room = longest == 0 || !box.hasBoundedWidth ? 1 : box.maxWidth / (longest * scaler.scale(size) / size);
      return Text(text,
          textAlign: textAlign, style: room >= 1 ? this.style : style.copyWith(fontSize: size * room * .98));
    });
  }
}

/// A title of the page's own type, with whole words only.
class WordTitle extends StatelessWidget {
  const WordTitle(this.text, {super.key, required this.size, this.width = 68, this.height = .95, this.color});
  final String text;
  final double size, width, height;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      WholeWords(text, style: AppText.title(size, color: color ?? context.c.text, height: height, width: width));
}

/// A title over two lines, each one as wide as its room: the first words of the app.
class StackedTitle extends StatelessWidget {
  const StackedTitle(this.text, {super.key, this.size = 92, this.color});
  final String text;

  /// The largest size of a line.
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        label: text,
        excludeSemantics: true,
        child: LayoutBuilder(builder: (context, box) {
          final style = AppText.title(size, color: color ?? context.c.text, height: .86);
          double measure(String s) => _measure(s, style);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final line in FitTitle._split(text.trim().split(RegExp(r'\s+')), 2, measure))
              Text(line,
                  textScaler: TextScaler.noScaling,
                  softWrap: false,
                  style: style.copyWith(fontSize: math.min(size, box.maxWidth / measure(line) * size))),
          ]);
        }),
      );
}

double _measure(String s, TextStyle style) {
  final p = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  final w = p.width + style.fontSize! * .06; // the last letter leans out of its box
  p.dispose();
  return w;
}

/// Top of a page: a big title, one quiet line, and one square button on the right.
class PageHead extends StatelessWidget {
  const PageHead({super.key, required this.title, this.subtitle, this.action, this.leading});
  final String title;
  final String? subtitle;
  final Widget? action, leading;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (leading != null) ...[
          Row(children: [leading!, const Spacer(), if (action != null) action!]),
          const SizedBox(height: 12),
          FitTitle(title, size: 56, stackedSize: 48, maxLines: 2),
        ] else
          Row(children: [
            Expanded(child: FitTitle(title)),
            if (action != null) ...[const SizedBox(width: 12), action!],
          ]),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle!, style: context.t.bodyMedium),
        ],
      ]);
}

/// A page: slashes in the corner, a big title that stays at the top, and [body] under it. Pages
/// opened from another have [leading], the way back, over a smaller title.
class LookPage extends StatelessWidget {
  const LookPage(
      {super.key,
      required this.title,
      this.subtitle,
      this.action,
      this.leading,
      this.below,
      this.slashes = true,
      this.dock,
      required this.body});
  final String title;
  final String? subtitle;
  final Widget? action, leading;

  /// The slashes behind the title.
  final bool slashes;

  /// Filters or a field between the title and the page.
  final Widget? below;

  /// The main action, always in view at the bottom.
  final Widget? dock;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: dock,
        body: Stack(children: [
          if (slashes) const SlashBackdrop(),
          SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: PageHead(title: title, subtitle: subtitle, action: action, leading: leading),
              ),
              if (below != null) below!,
              Expanded(child: body),
            ]),
          ),
        ]),
      );
}

/// Filters in a row that scrolls sideways, starting at the page's edge.
class FilterRow extends StatelessWidget {
  const FilterRow({super.key, required this.children, this.gap = 4});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
        child: Row(children: [
          for (final (i, w) in children.indexed) ...[if (i > 0) SizedBox(width: gap), w],
        ]),
      );
}

/// Heading of a section with a quiet note on the right.
class SectionHead extends StatelessWidget {
  const SectionHead(this.text, {super.key, this.note, this.trailing, this.size = 28});
  final String text;
  final String? note;
  final Widget? trailing;
  final double size;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: FitTitle(text, size: size, maxLines: 2, stackedSize: size * .9, width: 75, height: 1)),
        if (note != null) ...[
          const SizedBox(width: 12),
          // As wide as its words, up to half of the line, so it ends at the edge of the page.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .5),
            child: Text(note!, textAlign: TextAlign.end, style: context.t.bodySmall),
          ),
        ],
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ]);
}

// ── Buttons ────────────────────────────────────────────────────────────────────────────────

/// The one yellow button of a screen; [chevrons] when it starts something.
class MainButton extends StatelessWidget {
  const MainButton({super.key, required this.label, required this.onPressed, this.chevrons = false, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool chevrons, busy;

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 3))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: WholeWords(label, textAlign: TextAlign.center)),
                if (chevrons) ...[
                  const SizedBox(width: 14),
                  LookGlyph(LookIcons.chevrons, color: onPressed == null ? context.c.text2 : context.c.onAction),
                ],
              ]),
      );
}

/// Something to press that shows [child] at its own size inside a target of at least 48 dp.
class Pressable extends StatefulWidget {
  const Pressable(
      {super.key,
      required this.child,
      required this.onTap,
      this.label,
      this.selected,
      this.tooltip,
      this.onLongPress,
      this.center = true});
  final Widget child;
  final VoidCallback? onTap, onLongPress;

  /// Read aloud instead of the text inside.
  final String? label;
  final String? tooltip;
  final bool? selected;
  final bool center;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final body = Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label == null ? null : widget.onTap,
      onLongPress: widget.label == null ? null : widget.onLongPress,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onHighlightChanged: (v) => setState(() => _down = v),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: AppSizes.minTapTarget, minHeight: AppSizes.minTapTarget),
            child: AnimatedOpacity(
              opacity: _down ? .72 : 1,
              duration: const Duration(milliseconds: 90),
              child: widget.center ? Center(widthFactor: 1, heightFactor: 1, child: widget.child) : widget.child,
            ),
          ),
        ),
      ),
    );
    return widget.tooltip == null ? body : Tooltip(message: widget.tooltip, excludeFromSemantics: true, child: body);
  }
}

/// Slanted square button with one icon, 44 or 48 high.
class SlantIconButton extends StatelessWidget {
  const SlantIconButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.width = 48,
      this.height = 48,
      this.color,
      this.iconColor,
      this.iconSize,
      this.cut = AppSizes.slantSm,
      this.child});
  final LookIcon icon;
  final String label;
  final VoidCallback? onPressed;
  final double width, height, cut;
  final Color? color, iconColor;
  final double? iconSize;

  /// Instead of the icon: a profile photo.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onPressed,
      label: label,
      tooltip: label,
      child: Container(
        width: width,
        height: height,
        decoration: ShapeDecoration(color: color ?? c.fill, shape: SlantBorder(cut: cut)),
        alignment: Alignment.center,
        child: child ?? LookGlyph(icon, size: iconSize, color: onPressed == null ? c.text2 : iconColor ?? c.text),
      ),
    );
  }
}

/// A slanted button smaller than the main one: yellow for the main action of a card, Steel otherwise.
class SlantButton extends StatelessWidget {
  const SlantButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.icon,
      this.primary = false,
      this.height = 44,
      this.fontSize = 17,
      this.expand = false,
      this.color,
      this.foreground,
      this.cut = AppSizes.slantMd,
      this.semanticLabel});
  final String label;
  final VoidCallback? onPressed;
  final LookIcon? icon;
  final bool primary, expand;
  final double height, fontSize, cut;
  final Color? color, foreground;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final off = onPressed == null;
    final fg = off ? c.text2 : foreground ?? (primary ? c.onAction : c.text);
    return Pressable(
      onTap: onPressed,
      label: semanticLabel ?? label,
      child: Container(
        width: expand ? double.infinity : null,
        constraints: BoxConstraints(minHeight: height),
        decoration:
            ShapeDecoration(color: off ? c.fill : color ?? (primary ? c.action : c.fill), shape: SlantBorder(cut: cut)),
        padding: EdgeInsets.symmetric(horizontal: cut + 10, vertical: 8),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[LookGlyph(icon!, color: fg), const SizedBox(width: 9)],
            Flexible(child: WholeWords(label, textAlign: TextAlign.center, style: AppText.button(fontSize, color: fg))),
          ],
        ),
      ),
    );
  }
}

/// Bold underlined words that open something.
class TextLink extends StatelessWidget {
  const TextLink(this.text, {super.key, required this.onTap, this.style});
  final String text;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final color = (style ?? context.t.labelLarge!).color ?? context.c.text;
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: color, width: 2))),
        child: Text(text, style: style ?? context.t.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ── Plates and bars ────────────────────────────────────────────────────────────────────────

/// How hard a move is to learn, as plates on a bar: one, two or three.
class LevelPlates extends StatelessWidget {
  const LevelPlates(this.level, {super.key, this.width = 42, this.label});
  final int level;
  final double width;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: label,
      child: CustomPaint(size: Size(width, width * 20 / 42), painter: _LevelPainter(level, c.text, c.text2, c.track)),
    );
  }
}

class _LevelPainter extends CustomPainter {
  _LevelPainter(this.level, this.on, this.bar, this.off);
  final int level;
  final Color on, bar, off;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 42);
    canvas.drawRect(const Rect.fromLTWH(0, 8.5, 42, 3), Paint()..color = bar);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(Rect.fromLTWH(10 + i * 8, 0, 6, 20), Paint()..color = i < level ? on : off);
    }
  }

  @override
  bool shouldRepaint(_LevelPainter old) => old.level != level || old.on != on || old.off != off;
}

/// One end of a loaded bar, for a card (124 × 60). [plates] in kilos, largest first.
class BarEnd extends StatelessWidget {
  const BarEnd({super.key, required this.plates, this.width = 124});
  final List<double> plates;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size(width, width * 60 / 124), painter: _BarEndPainter(plates, context.c)),
      );
}

class _BarEndPainter extends CustomPainter {
  _BarEndPainter(this.plates, this.c);
  final List<double> plates;
  final TekColors c;

  static final _size = {
    25.0: const Size(16, 60), 20.0: const Size(14, 60),
    15.0: const Size(13, 60), 10.0: const Size(11, 48), //
    5.0: const Size(9, 36), 2.5: const Size(6, 26), 1.25: const Size(8, 18),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 124);
    void box(double x, double y, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    box(0, 27, 52, 6, c.text2);
    box(52, 21, 6, 18, c.text);
    box(58, 25, 66, 10, c.text2);
    var x = 61.0;
    for (final (i, p) in plates.indexed) {
      final s = _size[p] ?? const Size(8, 18);
      if (x + s.width > 122) break; // more plates than the drawing shows
      final color = switch (i % 4) { 0 => c.text, 1 => c.text2, 2 => c.track, _ => c.fill };
      box(x, 30 - s.height / 2, s.width, s.height, color);
      x += s.width + 2;
    }
  }

  @override
  bool shouldRepaint(_BarEndPainter old) => old.c != c || old.plates.join() != plates.join();
}

/// A weight plate from the front, for a record.
class RecordPlate extends StatelessWidget {
  const RecordPlate({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _RecordPainter(context.c)));
}

class _RecordPainter extends CustomPainter {
  _RecordPainter(this.c);
  final TekColors c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 38);
    const o = Offset(19, 19);
    canvas
      ..drawCircle(o, 18, Paint()..color = c.text)
      ..drawCircle(
          o,
          12.5,
          Paint()
            ..color = c.bg
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2)
      ..drawCircle(o, 4, Paint()..color = c.bg);
  }

  @override
  bool shouldRepaint(_RecordPainter old) => old.c != c;
}

/// Five slanted blocks: how much a muscle works.
class EffortBar extends StatelessWidget {
  const EffortBar({super.key, required this.value, this.height = 10});

  /// 0–5.
  final int value;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Row(children: [
          for (var i = 0; i < 5; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: height,
                decoration: ShapeDecoration(
                    color: i < value ? context.c.text : context.c.fill, shape: SlantBorder(cut: height * .25)),
              ),
            ),
          ],
        ]),
      );
}

/// What the coach has to say on a page: the rising chevrons and one or two short sentences.
class CoachLine extends StatelessWidget {
  const CoachLine({super.key, required this.text, this.link, this.onTap});
  final String text;

  /// Bold underlined words at the end.
  final String? link;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = context.t.bodyMedium!.copyWith(color: context.c.text);
    return Pressable(
      onTap: onTap,
      center: false,
      child: Row(children: [
        LookGlyph(LookIcons.rise, color: context.c.text),
        const SizedBox(width: 12),
        Expanded(
          child: Text.rich(
              TextSpan(children: [
                TextSpan(text: link == null ? text : '$text '),
                if (link != null)
                  TextSpan(
                      text: link,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationThickness: 2)),
              ]),
              style: style),
        ),
      ]),
    );
  }
}
