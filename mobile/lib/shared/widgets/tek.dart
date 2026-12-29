// Shared parts of the confirmed tour (design/app-tour/mvp.css, T218). Every screen is built from
// these, so spacing, touch targets (48 dp) and colours stay the same everywhere.
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'photo_focus.dart';

export 'package:flutter/cupertino.dart' show CupertinoIcons;

// ── Photos ─────────────────────────────────────────────────────────────────────────────────

/// Bundled photo of an exercise; a plain tile when the exercise has none yet.
class ExercisePhoto extends StatelessWidget {
  const ExercisePhoto(this.slug, {super.key, this.width, this.height, this.radius = 12});
  final String slug;
  final double? width, height;
  final double radius;

  static String asset(String slug) => 'assets/images/ex/$slug.jpg';

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: FocusPhoto(
          asset(slug),
          width: width,
          height: height,
          fallback: (context) => Container(
            width: width,
            height: height,
            color: context.c.fill,
            alignment: Alignment.center,
            child: Icon(CupertinoIcons.photo, color: context.c.text2, size: 20),
          ),
        ),
      );
}

// ── Surfaces ───────────────────────────────────────────────────────────────────────────────

/// Plain rounded panel.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.c.group,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap, child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child))),
      );
}

/// The dark hero surface: its content uses the hero palette in light and dark mode.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.radius});
  final Widget child;
  final EdgeInsets padding;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.hero,
        child: Builder(
          builder: (context) => Material(
            color: context.c.bg,
            borderRadius: radius ?? BorderRadius.circular(AppSizes.heroRadius),
            clipBehavior: Clip.antiAlias,
            child: DefaultTextStyle(
              style: context.t.bodyLarge!,
              child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child)),
            ),
          ),
        ),
      );
}

/// Photo card: the person fills the top, and the text sits below on the dark fade, never over a
/// face. Grows with its text (Home, plan library, page headers).
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.image,
    required this.child,
    this.height = 356,
    this.photoHeight,
    this.clear = 0,
    this.radius,
    this.top,
    this.fill = false,
  });

  /// The photo fills the whole card and the text sits on its dark lower part.
  final bool fill;

  /// Asset path.
  final String image;
  final double height;

  /// Height of the photo; the text starts over its faded bottom edge.
  final double? photoHeight;

  /// Space covered by the status bar.
  final double clear;
  final BorderRadius? radius;
  final Widget child;
  final Widget? top;

  static const _dark = Color(0xFF0D0B0A);

  @override
  Widget build(BuildContext context) {
    final photo = fill ? height : photoHeight ?? height * 0.74;
    return ClipRRect(
      borderRadius: radius ?? BorderRadius.circular(AppSizes.heroRadius),
      child: Theme(
        data: AppTheme.hero,
        child: ColoredBox(
          color: _dark,
          child: Stack(children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: fill ? null : photo,
              bottom: fill ? 0 : null,
              child: Stack(fit: StackFit.expand, children: [
                FocusPhoto(image, clear: clear, fallback: (_) => const ColoredBox(color: Color(0xFF1B1816))),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: fill ? const [0.38, 0.72, 1] : const [0.55, 0.8, 1],
                      colors: fill
                          ? const [Color(0x000D0B0A), Color(0xB30D0B0A), Color(0xF20D0B0A)]
                          : const [Color(0x000D0B0A), Color(0x8C0D0B0A), _dark],
                    ),
                  ),
                ),
              ]),
            ),
            if (top != null) Positioned(top: 14, left: 14, right: 14, child: top!),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Align(
                alignment: Alignment.bottomLeft,
                heightFactor: 1,
                child: Builder(
                  builder: (context) => DefaultTextStyle(
                    style: context.t.bodyLarge!,
                    child: Padding(padding: EdgeInsets.fromLTRB(20, fill ? 72 : photo - 40, 20, 20), child: child),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// White status bar text, for screens whose top is a dark photo.
class LightStatusBar extends StatelessWidget {
  const LightStatusBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: child);
}

/// Page that opens on a full-width photo. [bar] stays in place at the top; once the photo has
/// scrolled away the status bar gets its own background, so text never runs under the clock.
class PhotoPage extends StatefulWidget {
  const PhotoPage({super.key, required this.photoHeight, required this.children, this.bar, this.dock = const []});
  final double photoHeight;
  final List<Widget> children, dock;
  final Widget? bar;

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  bool _past = false;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final light = !_past || Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      bottomNavigationBar: widget.dock.isEmpty ? null : Dock(children: widget.dock),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: light ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Stack(children: [
          NotificationListener<ScrollNotification>(
            onNotification: (n) {
              final past = n.metrics.axis == Axis.vertical &&
                  n.metrics.pixels > widget.photoHeight - inset - (widget.bar == null ? 0 : 64);
              if (n.metrics.axis == Axis.vertical && past != _past) setState(() => _past = past);
              return false;
            },
            child: ListView(padding: EdgeInsets.zero, children: widget.children),
          ),
          if (_past)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: inset + (widget.bar == null ? 0 : 64),
              child: ColoredBox(color: context.c.bg),
            ),
          if (widget.bar case final bar?)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child:
                  SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: bar)),
            ),
        ]),
      ),
    );
  }
}

/// Small label on a photo, such as the day of a session.
class PhotoTag extends StatelessWidget {
  const PhotoTag(this.text, {super.key, this.icon, this.strong = false});
  final String text;
  final IconData? icon;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = TekColors.hero, color = strong ? c.on : c.text;
    return DecoratedBox(
      decoration:
          BoxDecoration(color: strong ? c.tint : const Color(0xB30D0B0A), borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 6)],
          Flexible(child: Text(text, style: context.t.labelLarge!.copyWith(color: color))),
        ]),
      ),
    );
  }
}

/// Wide card: text on the left, the photo on the right melting into it. Dark in both modes, like
/// every photo card. Grows with its text.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip(
      {super.key, required this.image, required this.child, this.height = 116, this.selected = false, this.onTap});
  final String image;
  final Widget child;
  final double height;

  /// Outlined in the accent colour (today's session).
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.hero,
        child: Builder(builder: (context) {
          final c = context.c;
          return Material(
            color: c.bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
              side: selected ? BorderSide(color: c.tint, width: 2) : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerRight,
                  widthFactor: 0.58,
                  child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
                    FocusPhoto(image, fallback: (_) => const SizedBox()),
                    // One point wider, so the photo's edge never shows as a line.
                    Positioned(
                      left: -1,
                      top: 0,
                      right: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(stops: const [0.01, 0.6], colors: [c.bg, c.bg.withValues(alpha: 0)]),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: FractionallySizedBox(
                      widthFactor: 0.66,
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                        child: DefaultTextStyle(style: context.t.bodyMedium!, child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          );
        }),
      );
}

/// One day of a [DayTimeline].
class DayStop {
  const DayStop(
      {this.key, required this.label, required this.title, required this.text, this.image, this.mark, this.onTap});
  final Key? key;
  final String label, title, text;

  /// Exercise slug.
  final String? image;

  /// Null in a plan that has not started.
  final DayMark? mark;
  final VoidCallback? onTap;
}

/// The training days of a week from top to bottom: a rail with what is done, and a photo card each.
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.days});
  final List<DayStop> days;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget rail(bool shown, bool done) =>
        Expanded(child: Container(width: 2, color: shown ? (done ? c.tint : c.track) : null));
    return Column(children: [
      for (final (i, d) in days.indexed)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 24,
                child: Column(children: [
                  rail(i > 0, i > 0 && days[i - 1].mark == DayMark.done),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: d.mark == DayMark.done ? c.tint : null,
                      border:
                          Border.all(color: d.mark == DayMark.planned || d.mark == null ? c.track : c.tint, width: 3),
                    ),
                    child: d.mark == DayMark.done ? Icon(CupertinoIcons.checkmark, size: 12, color: c.on) : null,
                  ),
                  rail(i < days.length - 1, d.mark == DayMark.done),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: PhotoStrip(
                  key: d.key,
                  image: ExercisePhoto.asset(d.image ?? ''),
                  selected: d.mark == DayMark.today,
                  onTap: d.onTap,
                  child: Builder(
                    builder: (context) =>
                        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(d.label, style: context.t.labelMedium!.copyWith(color: context.c.tint)),
                      const SizedBox(height: 2),
                      Text(d.title, style: context.t.titleLarge),
                      const SizedBox(height: 2),
                      Text(d.text),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
    ]);
  }
}

/// Back to the previous screen, or to [fallback] when this one was opened directly. Screens inside
/// the tab shell need it: a screen pushed there is alone in the shell's navigator, so the app bar
/// shows no back button by itself.
class TekBack extends StatelessWidget {
  const TekBack({super.key, this.fallback = '/home', this.onPhoto = false});
  final String fallback;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final label = MaterialLocalizations.of(context).backButtonTooltip;
    void back() => context.canPop() ? context.pop() : context.go(fallback);
    return onPhoto
        ? RoundButton(icon: CupertinoIcons.back, label: label, onPhoto: true, onPressed: back)
        : IconButton(icon: const Icon(CupertinoIcons.back), tooltip: label, onPressed: back);
  }
}

/// What the coach has to say: a chat icon and one or two short sentences.
class CoachNote extends StatelessWidget {
  const CoachNote({super.key, this.title, required this.text});
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(CupertinoIcons.chat_bubble, size: 20, color: context.c.text2),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                if (title != null) TextSpan(text: '$title ', style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: text),
              ]),
              style: context.t.bodyMedium!.copyWith(color: context.c.text),
            ),
          ),
        ]),
      );
}

// ── Grouped lists ──────────────────────────────────────────────────────────────────────────

/// Grouped list with an optional header and footnote.
class TekGroup extends StatelessWidget {
  const TekGroup({super.key, required this.children, this.header, this.footer, this.inset = 16});
  final List<Widget> children;
  final String? header, footer;

  /// Where the hairlines start; 84 for rows with a photo.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (header != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
          child: Semantics(header: true, child: Text(header!, style: context.t.labelLarge!.copyWith(color: c.text2))),
        ),
      Material(
        color: c.group,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(padding: EdgeInsets.only(left: inset), child: Divider(height: 1, thickness: 1, color: c.sep)),
            children[i],
          ],
        ]),
      ),
      if (footer != null)
        Padding(padding: const EdgeInsets.fromLTRB(16, 7, 16, 0), child: Text(footer!, style: context.t.bodySmall)),
    ]);
  }
}

/// A small icon on a copper-tinted square, in front of a row.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 34});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color?.withValues(alpha: 0.16) ?? context.c.soft,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, size: size * 0.53, color: color ?? context.c.tint),
      );
}

/// One row. It is a button only when it does something, and shows a chevron only when it opens
/// another screen ([chevron]).
class TekRow extends StatelessWidget {
  const TekRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.valueWidget,
    this.icon,
    this.photo,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.chevron = true,
    this.color,
    this.strong = false,
  });

  final String title;
  final String? subtitle, value;
  final Widget? valueWidget, leading, trailing;
  final IconData? icon;

  /// Exercise slug.
  final String? photo;
  final VoidCallback? onTap, onLongPress;
  final bool chevron, strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    final lead = leading ??
        (photo != null
            ? ExercisePhoto(photo!, width: 56, height: 56)
            : icon != null
                ? SizedBox(width: 24, child: Icon(icon, size: 20, color: c.text2))
                : null);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: LayoutBuilder(
              builder: (context, box) => Row(children: [
                    if (lead != null) ...[lead, const SizedBox(width: 12)],
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(title,
                                style: strong
                                    ? t.titleMedium!.copyWith(color: color)
                                    : t.bodyLarge!.copyWith(color: color)),
                            if (subtitle != null) Text(subtitle!, style: t.bodyMedium),
                          ]),
                    ),
                    if (value != null) ...[
                      const SizedBox(width: 12),
                      // As wide as it needs, up to just under half the row.
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
                        child: Text(value!,
                            textAlign: TextAlign.end,
                            style: t.bodyLarge!
                                .copyWith(color: c.text2, fontFeatures: const [FontFeature.tabularFigures()])),
                      ),
                    ],
                    if (valueWidget != null) ...[const SizedBox(width: 12), valueWidget!],
                    if (trailing != null) ...[const SizedBox(width: 12), trailing!],
                    if (trailing == null && onTap != null && chevron) ...[
                      const SizedBox(width: 8),
                      Icon(CupertinoIcons.chevron_forward, size: 15, color: c.text2),
                    ],
                  ])),
        ),
      ),
    );
  }
}

// ── Choices ────────────────────────────────────────────────────────────────────────────────

/// Full-width single choice.
class TekOption extends StatelessWidget {
  const TekOption(
      {super.key,
      required this.title,
      this.subtitle,
      required this.selected,
      required this.onTap,
      this.above,
      this.trailing});
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? above, trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.soft : c.group,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
          side: selected ? BorderSide(color: c.tint, width: 2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                if (above != null) ...[above!, const SizedBox(height: 4)],
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: subtitle == null ? t.bodyLarge : t.titleMedium),
                      if (subtitle != null) Text(subtitle!, style: t.bodyMedium),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
                  Icon(selected ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                      size: 24, color: selected ? c.tint : c.text2),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Picture tile with its name below; any number can be selected.
class TekTile extends StatelessWidget {
  const TekTile(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      required this.picture,
      this.dimmed = false});
  final String label;
  final bool selected, dimmed;
  final VoidCallback? onTap;

  /// Builds the square picture for a given side.
  final Widget Function(double side) picture;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: dimmed ? 0.45 : 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(children: [
            AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (_, box) => Stack(children: [
                  Positioned.fill(child: picture(box.maxWidth)),
                  if (selected) ...[
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(box.maxWidth * 0.21),
                          border: Border.all(color: c.tint, width: 3),
                        ),
                      ),
                    ),
                    const Positioned(top: 8, right: 8, child: Tick()),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: context.t.bodyMedium!.copyWith(color: c.text, fontWeight: selected ? FontWeight.w600 : null)),
          ]),
        ),
      ),
    );
  }
}

/// Tiles in as many columns as fit; fewer when the text is large.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.minWidth = 92, this.gap = 10, this.rowGap = 14});
  final List<Widget> children;
  final double minWidth, gap, rowGap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wanted = MediaQuery.textScalerOf(context).scale(minWidth);
        final columns = math.max(1, ((box.maxWidth + gap) / (wanted + gap)).floor());
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: rowGap,
          children: [for (final w in children) SizedBox(width: width - 0.01, child: w)],
        );
      });
}

class Tick extends StatelessWidget {
  const Tick({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: context.c.tint, shape: BoxShape.circle),
        child: Icon(CupertinoIcons.checkmark, size: 15, color: context.c.on),
      );
}

/// Pill chip; the selected one is filled with the text colour, never blue.
class TekChip extends StatelessWidget {
  const TekChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.icon,
      this.expand = false,
      this.semanticLabel});
  final String label;
  final bool selected, expand;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.on : c.text;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.tint : c.fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget, minWidth: AppSizes.minTapTarget),
            padding: EdgeInsets.symmetric(horizontal: expand ? 4 : 16),
            child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 17, color: color), const SizedBox(width: 6)],
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.t.bodyMedium!
                            .copyWith(color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
                  ),
                ]),
          ),
        ),
      ),
    );
  }
}

/// Segmented control for two to four short choices.
class TekSegments<T> extends StatelessWidget {
  const TekSegments({super.key, required this.items, required this.value, required this.onChanged, this.keyOf});
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T> onChanged;
  final Key Function(T)? keyOf;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: context.c.fill, borderRadius: BorderRadius.circular(26)),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Row(children: [
            for (final e in items.entries)
              Expanded(
                child: TekChip(
                    key: keyOf?.call(e.key),
                    label: e.value,
                    selected: e.key == value,
                    expand: true,
                    onTap: () => onChanged(e.key)),
              ),
          ]),
        ),
      );
}

// ── Buttons ────────────────────────────────────────────────────────────────────────────────

/// Compact pill button.
class SmallButton extends StatelessWidget {
  const SmallButton(
      {super.key, required this.label, required this.onPressed, this.icon, this.primary = false, this.color});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = primary ? c.on : color ?? c.text;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: primary ? c.tint : c.fill,
        foregroundColor: fg,
        minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: const StadiumBorder(),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 7)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ]),
    );
  }
}

/// Round button, 48 dp, for bars and for controls over photos.
class RoundButton extends StatelessWidget {
  const RoundButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.size = 48,
      this.iconSize = 20,
      this.onPhoto = false,
      this.color});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size, iconSize;
  final bool onPhoto;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: Size.square(size),
          minimumSize: Size.square(size),
          backgroundColor: onPhoto ? const Color(0xA80D0B0A) : color ?? context.c.fill,
          foregroundColor: onPhoto ? Colors.white : context.c.text,
          disabledBackgroundColor: color ?? context.c.fill.withValues(alpha: 0.5),
        ),
        icon: Icon(icon, size: iconSize),
      );
}

/// Page with one docked main action at the bottom that content scrolls under.
class DockedPage extends StatelessWidget {
  const DockedPage(
      {super.key,
      this.appBar,
      required this.children,
      required this.dock,
      this.padding,
      this.gap = 20,
      this.behindAppBar = false});
  final PreferredSizeWidget? appBar;
  final List<Widget> children;
  final List<Widget> dock;
  final EdgeInsets? padding;
  final double gap;
  final bool behindAppBar;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: appBar,
        extendBodyBehindAppBar: behindAppBar,
        bottomNavigationBar: dock.isEmpty ? null : Dock(children: dock),
        body: SafeArea(
          top: !behindAppBar,
          bottom: false,
          child: ListView(
            padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
            ],
          ),
        ),
      );
}

class Dock extends StatelessWidget {
  const Dock({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.c.bg,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 6), children[i]],
            ]),
          ),
        ),
      );
}

/// Heading of a section inside a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Semantics(header: true, child: Text(text, style: context.t.headlineSmall))),
        if (trailing != null) trailing!,
      ]);
}

// ── Plates, week and phases ────────────────────────────────────────────────────────────────

const _platesKg = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];

/// Plates on one side of a 20 kg bar, largest first.
List<double> platesPerSide(double kg) {
  var rest = (kg - 20) / 2;
  final out = <double>[];
  for (final p in _platesKg) {
    while (rest >= p - 1e-9) {
      out.add(p);
      rest -= p;
    }
  }
  return out;
}

/// Pound plates drawn at the size of the nearest kilo plate; 45 lb bar.
List<double> _lbShapes(double lb) {
  final shapes = {45.0: 20.0, 35.0: 15.0, 25.0: 10.0, 10.0: 5.0, 5.0: 2.5, 2.5: 1.25};
  var rest = (lb - 45) / 2;
  final out = <double>[];
  for (final MapEntry(key: plate, value: shape) in shapes.entries) {
    while (rest >= plate - 1e-9) {
      out.add(shape);
      rest -= plate;
    }
  }
  return out;
}

/// A barbell carrying the plates for a weight. Decorative: the weight is always written next to it.
class BarbellDrawing extends StatelessWidget {
  const BarbellDrawing({super.key, required this.weight, this.unit = 'kg', this.height = 74});

  /// Total weight in [unit].
  final double weight;
  final String unit;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
              painter: _BarbellPainter(unit == 'lb' ? _lbShapes(weight) : platesPerSide(weight), context.c)),
        ),
      );
}

class _BarbellPainter extends CustomPainter {
  _BarbellPainter(this.plates, this.c);
  final List<double> plates;
  final TekColors c;

  static final _h = {25.0: 70.0, 20.0: 66.0, 15.0: 58.0, 10.0: 48.0, 5.0: 36.0, 2.5: 28.0, 1.25: 22.0};
  static final _w = {25.0: 15.0, 20.0: 14.0, 15.0: 12.0, 10.0: 11.0, 5.0: 9.0, 2.5: 7.0, 1.25: 6.0};

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 353, size.height / 74);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale);
    void box(double x, double w, double h, Color color, [double r = 2]) => canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, -h / 2, w, h), Radius.circular(r)), Paint()..color = color);
    box(-110.5, 221, 4, c.text2);
    for (final side in [1.0, -1.0]) {
      canvas
        ..save()
        ..scale(side, 1);
      box(116, 58, 7, c.track);
      box(110, 6, 16, c.text2);
      var x = 118.0;
      for (final p in plates) {
        if (x > 170) break; // more plates than the sleeve shows
        box(
            x,
            _w[p]!,
            _h[p]!,
            p >= 20
                ? c.steel
                : p >= 5
                    ? c.steel2
                    : c.text2,
            3);
        x += _w[p]! + 3;
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BarbellPainter old) => old.c != c || old.plates.join() != plates.join();
}

List<String> weekdayShort(AppLocalizations l) => [l.dayMon, l.dayTue, l.dayWed, l.dayThu, l.dayFri, l.daySat, l.daySun];

/// Full weekday name, 1 = Monday: "Monday", "Lundi".
String weekdayName(int weekday, String languageCode) {
  final name = DateFormat.EEEE(languageCode).format(DateTime(2024, 1, weekday)); // 1 January 2024 was a Monday
  return name[0].toUpperCase() + name.substring(1);
}

/// Mark of one day in the week bar.
enum DayMark { rest, planned, today, done }

/// The week as a loaded bar: training days are plates, rest days are gaps on the bar.
class WeekBar extends StatelessWidget {
  const WeekBar({super.key, required this.marks, required this.semanticLabel, this.onTapDay, this.selectable = false});

  /// Monday first, seven entries.
  final List<DayMark> marks;
  final String semanticLabel;

  /// Set in the day picker: called with the weekday, 1 = Monday.
  final ValueChanged<int>? onTapDay;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final days = weekdayShort(l);
    final lang = Localizations.localeOf(context).languageCode;
    final full = [for (var i = 1; i <= 7; i++) weekdayName(i, lang)];
    final row = Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        top: 21,
        child: Container(height: 6, decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(3))),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _day(context, marks[i], days[i], full[i], onTapDay == null ? null : () => onTapDay!(i + 1),
                Key('day-${i + 1}')),
          ),
      ]),
    ]);
    if (selectable) return row;
    return Semantics(label: semanticLabel, excludeSemantics: true, child: row);
  }

  Widget _day(BuildContext context, DayMark mark, String short, String full, VoidCallback? onTap, Key key) {
    final c = context.c;
    final on = mark != DayMark.rest;
    final plate = switch (mark) {
      DayMark.rest when !selectable => Container(
          width: 8, height: 20, decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(3))),
      DayMark.done => Plate(size: 42, color: c.tint, child: Icon(CupertinoIcons.checkmark, size: 18, color: c.on)),
      DayMark.today => Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle, border: Border.all(color: c.tint, width: 3)),
          child: Icon(CupertinoIcons.play_fill, size: 15, color: c.tint)),
      _ => Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: selectable ? c.group : c.bg,
              shape: BoxShape.circle,
              border: Border.all(color: c.track, width: 3))),
    };
    final content = Column(children: [
      SizedBox(height: 48, child: Center(child: plate)),
      const SizedBox(height: 2),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: Text(short,
            maxLines: 1,
            style: context.t.bodySmall!
                .copyWith(color: on ? c.text : c.text2, fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
      ),
    ]);
    if (onTap == null) return content;
    return Semantics(
      button: true,
      selected: mark == DayMark.done,
      label: full,
      excludeSemantics: true,
      child: InkResponse(key: key, onTap: onTap, radius: 30, child: content),
    );
  }
}

/// A solid weight plate with something in the middle.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.size, required this.color, required this.child});
  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Color.alphaBlend(const Color(0x26000000), color), width: math.max(3, size * 0.07)),
        ),
        child: child,
      );
}

/// Milestone or score plate: a number with a word below. Bronze only for records.
class Medal extends StatelessWidget {
  const Medal(
      {super.key, required this.value, required this.label, this.record = false, this.progress = 1, this.size = 96});
  final String value, label;
  final bool record;

  /// Below 1: not reached yet, with progress round the rim.
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reached = progress >= 1;
    final color = !reached
        ? c.text2
        : record
            ? TekColors.onBronze
            : c.text;
    final text = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(value, style: AppText.number(size * 0.3, color: color)),
            Text(label, style: context.t.labelSmall!.copyWith(color: color)),
          ]),
        ),
      ),
    );
    if (reached) return Plate(size: size, color: record ? TekColors.bronze : c.plate, child: text);
    return SizedBox.square(
      dimension: size,
      child: Stack(fit: StackFit.expand, children: [
        CircularProgressIndicator(
            value: progress, strokeWidth: 6, color: c.text2, backgroundColor: c.fill, strokeCap: StrokeCap.round),
        Center(child: text),
      ]),
    );
  }
}

/// Thin progress line.
class ProgressLine extends StatelessWidget {
  const ProgressLine(this.value, {super.key, this.height = 6, this.semanticLabel});
  final double value;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        borderRadius: BorderRadius.circular(height / 2),
        color: context.c.tint,
        backgroundColor: context.c.fill,
        semanticsLabel: semanticLabel,
      );
}

/// Row with a hairline above, for lists inside a card.
class LineRow extends StatelessWidget {
  const LineRow(
      {super.key, required this.title, this.subtitle, this.trailing, this.first = false, this.strong = false});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool first, strong;

  @override
  Widget build(BuildContext context) {
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: strong ? context.t.titleMedium : context.t.bodyLarge),
      if (subtitle != null)
        Text(subtitle!, style: context.t.bodyMedium!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
    ]);
    // Very large text: the value goes under the title instead of being squeezed beside it.
    final stacked = trailing != null && MediaQuery.textScalerOf(context).scale(10) > 14;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: context.c.sep))),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [text, const SizedBox(height: 6), trailing!])
          : LayoutBuilder(
              builder: (context, box) => Row(children: [
                Expanded(child: text),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  // A long text value wraps before it can squeeze the title.
                  trailing is Text
                      ? ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.55), child: trailing!)
                      : trailing!,
                ],
              ]),
            ),
    );
  }
}

/// Friendly full-page message: nothing here yet, or something went wrong.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.action});
  final IconData icon;
  final String title, text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 52, color: context.c.text2),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: context.t.headlineSmall),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
            if (action != null) ...[const SizedBox(height: 22), action!],
          ]),
        ),
      );
}

/// Content of a modal sheet: title, close button, then [child]. [height] is a share of the screen;
/// null takes the height of the content.
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.title, this.subtitle, required this.child, this.height});
  final String title;
  final String? subtitle;
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final body = Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + media.viewInsets.bottom),
      child: Column(
          mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(title, style: context.t.headlineSmall)),
                  if (subtitle != null) Text(subtitle!, style: context.t.bodyMedium),
                ]),
              ),
              const SizedBox(width: 12),
              RoundButton(
                  icon: CupertinoIcons.xmark,
                  iconSize: 17,
                  label: AppLocalizations.of(context).closeLabel,
                  onPressed: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 14),
            if (height == null) Flexible(child: SingleChildScrollView(child: child)) else Expanded(child: child),
          ]),
    );
    return SafeArea(
        top: false, child: height == null ? body : SizedBox(height: media.size.height * height!, child: body));
  }
}

/// Rounded search field.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged, this.controller, this.onClear});
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(CupertinoIcons.search, size: 20, color: context.c.text2),
          suffixIcon: onClear == null
              ? null
              : IconButton(
                  tooltip: AppLocalizations.of(context).libraryClearSearch,
                  icon: Icon(CupertinoIcons.xmark_circle_fill, size: 18, color: context.c.text2),
                  onPressed: onClear),
          enabledBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide(color: context.c.tint, width: 2)),
        ),
      );
}
