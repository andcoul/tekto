// Shared parts of every screen (approved design of 2026-12-30, design/README.md), so spacing, touch
// targets (48 dp), shapes and colours stay the same everywhere. The shapes are in look.dart.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'look.dart';
import 'photo_focus.dart';
import 'tek_icons.dart';

export 'look.dart';
export 'tek_icons.dart';

// ── Photos ─────────────────────────────────────────────────────────────────────────────────

/// Bundled photo of an exercise; a plain tile when the exercise has none yet.
class ExercisePhoto extends StatelessWidget {
  const ExercisePhoto(this.slug, {super.key, this.width, this.height});
  final String slug;
  final double? width, height;

  static String asset(String slug) => 'assets/images/ex/$slug.jpg';

  @override
  Widget build(BuildContext context) => FocusPhoto(
        asset(slug),
        width: width,
        height: height,
        fallback: (context) => Container(
          width: width,
          height: height,
          color: context.c.fill,
          alignment: Alignment.center,
          child: LookGlyph(LookIcons.barbell, color: context.c.text2),
        ),
      );
}

// ── Surfaces ───────────────────────────────────────────────────────────────────────────────

/// Plain Rack panel with straight corners.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.c.group,
        child: InkWell(
            onTap: onTap, child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child))),
      );
}

/// A Chalk surface with Carbon text: whatever is selected or most important on the screen.
class ChalkPanel extends StatelessWidget {
  const ChalkPanel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.chalk,
        child: Builder(
          builder: (context) => Material(
            color: context.c.bg,
            child: DefaultTextStyle(
              style: context.t.bodyLarge!,
              child: Padding(padding: padding, child: SizedBox(width: double.infinity, child: child)),
            ),
          ),
        ),
      );
}

/// The most important card of a page: Chalk, cut on the diagonal at the bottom like the photos.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.cut = 26});
  final Widget child;
  final EdgeInsets padding;

  /// How far the lower edge rises to the right.
  final double cut;

  @override
  Widget build(BuildContext context) => ClipPath(
        clipper: BottomCut(cut),
        child: ChalkPanel(padding: padding.copyWith(bottom: padding.bottom + cut * .8), child: child),
      );
}

/// A photo cut on the diagonal with a title on its lower edge: the top of a page, or a [card] in a
/// list. Grows with its text.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.image,
    required this.child,
    this.height = 356,
    this.photoHeight,
    this.clear = 0,
    this.top,
    this.card = false,
    this.overlap = 64,
  });

  /// Asset path.
  final String image;
  final double height;

  /// Height of the photo; the text starts [overlap] above its lower edge.
  final double? photoHeight;
  final double overlap;

  /// Space covered by the status bar.
  final double clear;
  final Widget child;
  final Widget? top;

  /// On its own Rack surface instead of on the page.
  final bool card;

  @override
  Widget build(BuildContext context) {
    final photo = photoHeight ?? height * 0.74;
    final content = Stack(children: [
      CutPhoto(
        height: photo,
        share: .84,
        stops: const [0, .28, .55, 1],
        shade: [card ? .3 : .5, 0, 0, .85],
        child: FocusPhoto(image, clear: clear, fallback: (_) => const ColoredBox(color: Palette.rack)),
      ),
      if (top != null) Positioned(top: 14, left: 14, right: 14, child: top!),
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, photo - overlap, 20, card ? 20 : 8),
          child: DefaultTextStyle(style: context.t.bodyLarge!, child: child),
        ),
      ),
    ]);
    // Light mode keeps the dark page under the photo's text readable.
    return card
        ? Theme(
            data: AppTheme.hero,
            child: Builder(
              builder: (context) => ColoredBox(
                color: context.c.bg,
                child: DefaultTextStyle(style: context.t.bodyLarge!, child: content),
              ),
            ),
          )
        : content;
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
    // The title crosses the edge of the photo, so the page is dark in both modes.
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => Scaffold(
          bottomNavigationBar: widget.dock.isEmpty ? null : Dock(children: widget.dock),
          body: LightStatusBar(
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
                  child: SafeArea(
                      bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: bar)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Small label on a photo, its left edge slanted, such as the day of a session.
class PhotoTag extends StatelessWidget {
  const PhotoTag(this.text, {super.key, this.icon, this.strong = false});
  final String text;
  final IconData? icon;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final color = strong ? Palette.carbon : Palette.chalk;
    return DecoratedBox(
      decoration: ShapeDecoration(
          color: strong ? Palette.chalk : Palette.carbon, shape: const SlantBorder(cut: 9, right: false)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 7, 12, 7),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[TekIcon(icon, size: 14, color: color), const SizedBox(width: 6)],
          Flexible(child: Text(text, style: context.t.labelLarge!.copyWith(color: color, fontWeight: FontWeight.w700))),
        ]),
      ),
    );
  }
}

/// Row with a photo on the left, its right edge slanted, and text beside it. Grows with its text.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip(
      {super.key,
      required this.image,
      required this.child,
      this.height = 96,
      this.photoWidth = 116,
      this.selected = false,
      this.trailing,
      this.onTap});
  final String image;
  final Widget child;
  final double height, photoWidth;

  /// Today's: a yellow edge.
  final bool selected;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.c.group,
        child: InkWell(
          onTap: onTap,
          child: Stack(children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: photoWidth,
              child: SlantClip(
                cut: 18,
                left: false,
                child: FocusPhoto(image, fallback: (_) => ColoredBox(color: context.c.fill)),
              ),
            ),
            if (selected) Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: context.c.action)),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
              child: Padding(
                padding: EdgeInsets.fromLTRB(photoWidth + 14, 12, 14, 12),
                child: Row(children: [
                  Expanded(child: DefaultTextStyle(style: context.t.bodyMedium!, child: child)),
                  if (trailing != null) ...[const SizedBox(width: 12), trailing!],
                ]),
              ),
            ),
          ]),
        ),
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

/// The training days of a week from top to bottom: the plate of the day, and a photo row each.
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.days});
  final List<DayStop> days;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, d) in days.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(children: [
            WeekPlate(d.mark ?? DayMark.planned),
            const SizedBox(width: 14),
            Expanded(
              child: PhotoStrip(
                key: d.key,
                image: ExercisePhoto.asset(d.image ?? ''),
                selected: d.mark == DayMark.today,
                onTap: d.onTap,
                child: Builder(
                  builder: (context) =>
                      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(d.label, style: context.t.labelMedium),
                    const SizedBox(height: 2),
                    Text(d.title, style: context.t.titleLarge),
                    const SizedBox(height: 2),
                    Text(d.text),
                  ]),
                ),
              ),
            ),
          ]),
        ],
      ]);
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
        ? RoundButton(icon: TekIcons.back, label: label, onPhoto: true, onPressed: back)
        : SlantIconButton(icon: LookIcons.back, label: label, onPressed: back);
  }
}

/// What the coach has to say: the rising chevrons and one or two short sentences.
class CoachNote extends StatelessWidget {
  const CoachNote({super.key, this.title, required this.text});
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 3), child: LookGlyph(LookIcons.rise, size: 26, color: context.c.text)),
        const SizedBox(width: 14),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              if (title != null) TextSpan(text: '$title\n', style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: text),
            ]),
            style: context.t.bodyMedium!.copyWith(color: context.c.text),
          ),
        ),
      ]);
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
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 10),
          child: Semantics(header: true, child: Text(header!, style: AppText.button(22, color: c.text))),
        ),
      Material(
        color: c.group,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(padding: EdgeInsets.only(left: inset), child: Divider(height: 1, thickness: 1, color: c.sep)),
            children[i],
          ],
        ]),
      ),
      if (footer != null)
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(footer!, style: context.t.bodySmall)),
    ]);
  }
}

/// A small icon on a slanted square, in front of a row.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 34});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size + 6,
        height: size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
            color: color?.withValues(alpha: 0.18) ?? context.c.fill, shape: SlantBorder(cut: size * .2)),
        child: TekIcon(icon, size: size * 0.53, color: color ?? context.c.text),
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
            ? SlantPhoto(ExercisePhoto.asset(photo!), width: 74, height: 56, cut: 12)
            : icon != null
                ? SizedBox(width: 24, child: TekIcon(icon, size: 20, color: c.text2))
                : null);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: LayoutBuilder(
              builder: (context, box) => Row(children: [
                    if (lead != null) ...[lead, const SizedBox(width: 12)],
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WholeWords(title,
                                style: strong
                                    ? t.titleLarge!.copyWith(fontSize: 17, color: color)
                                    : t.titleMedium!.copyWith(color: color)),
                            if (subtitle != null) Text(subtitle!, style: t.bodySmall),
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
                      TekIcon(TekIcons.chevronForward, size: 15, color: c.text2),
                    ],
                  ])),
        ),
      ),
    );
  }
}

// ── Choices ────────────────────────────────────────────────────────────────────────────────

/// Full-width single choice; the chosen one turns Chalk and gets a check.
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
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Theme(
          data: selected ? AppTheme.chalk : Theme.of(context),
          child: Builder(builder: (context) {
            final c = context.c, t = context.t;
            return Material(
              color: c.group,
              shape: const SlantBorder(cut: AppSizes.slantMd),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 11),
                    child:
                        Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                      if (above != null) ...[above!, const SizedBox(height: 4)],
                      Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: t.titleLarge!.copyWith(fontSize: 17)),
                            if (subtitle != null) Text(subtitle!, style: t.bodyMedium),
                          ]),
                        ),
                        const SizedBox(width: 12),
                        if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
                        SizedBox(
                            width: 24, child: selected ? LookGlyph(LookIcons.done, size: 22, color: c.text) : null),
                      ]),
                    ]),
                  ),
                ),
              ),
            );
          }),
        ),
      );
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
          child: Column(children: [
            AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (_, box) => Stack(children: [
                  Positioned.fill(child: picture(box.maxWidth)),
                  if (selected) ...[
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(border: Border.all(color: c.tint, width: 3)),
                      ),
                    ),
                    const Positioned(top: 0, right: 0, child: Tick()),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: context.t.bodyMedium!
                    .copyWith(color: c.text, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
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

/// The check of a selected tile.
class Tick extends StatelessWidget {
  const Tick({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 28,
        alignment: Alignment.center,
        decoration: ShapeDecoration(color: context.c.tint, shape: const SlantBorder(cut: 8, right: false)),
        child: Padding(
            padding: const EdgeInsets.only(left: 6), child: LookGlyph(LookIcons.done, size: 16, color: context.c.on)),
      );
}

/// Slanted filter; the chosen one is Chalk. Drawn 44 high inside a 48 dp target.
class TekChip extends StatelessWidget {
  const TekChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.icon,
      this.expand = false,
      this.fontSize = 17,
      this.onPhoto = false,
      this.semanticLabel});
  final String label;
  final bool selected, expand, onPhoto;
  final VoidCallback? onTap;
  final IconData? icon;
  final double fontSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = selected ? c.on : c.text;
    return Pressable(
      onTap: onTap,
      label: semanticLabel ?? label,
      selected: selected,
      center: !expand,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        margin: expand ? const EdgeInsets.symmetric(vertical: 2) : EdgeInsets.zero,
        padding: EdgeInsets.symmetric(horizontal: expand ? 10 : 17, vertical: 4),
        decoration: ShapeDecoration(
            color: selected ? c.tint : (onPhoto ? Palette.overPhoto : c.group),
            shape: const SlantBorder(cut: AppSizes.slantChip)),
        child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[TekIcon(icon, size: 17, color: color), const SizedBox(width: 6)],
              Flexible(
                // Side by side the chips share the width: a long word gets smaller, never cut.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1, style: AppText.chip(fontSize, color: color)),
                ),
              ),
            ]),
      ),
    );
  }
}

/// Two to four short choices side by side.
class TekSegments<T> extends StatelessWidget {
  const TekSegments({super.key, required this.items, required this.value, required this.onChanged, this.keyOf});
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T> onChanged;
  final Key Function(T)? keyOf;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, e) in items.entries.indexed) ...[
          if (i > 0) const SizedBox(width: 2),
          Expanded(
            child: TekChip(
                key: keyOf?.call(e.key),
                label: e.value,
                selected: e.key == value,
                expand: true,
                onTap: () => onChanged(e.key)),
          ),
        ],
      ]);
}

// ── Buttons ────────────────────────────────────────────────────────────────────────────────

/// Compact slanted button.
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
    final fg = onPressed == null ? c.text2 : (primary ? c.onAction : color ?? c.text);
    return Pressable(
      onTap: onPressed,
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        decoration: ShapeDecoration(
            color: primary && onPressed != null ? c.action : c.fill, shape: const SlantBorder(cut: AppSizes.slantMd)),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[TekIcon(icon, size: 17, color: fg), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center, style: AppText.button(17, color: fg))),
        ]),
      ),
    );
  }
}

/// Slanted square button with one icon, 48 dp, for bars and for controls over photos.
class RoundButton extends StatelessWidget {
  const RoundButton(
      {super.key,
      required this.icon,
      required this.label,
      required this.onPressed,
      this.size = 48,
      this.iconSize = 20,
      this.onPhoto = false,
      this.color,
      this.iconColor});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size, iconSize;
  final bool onPhoto;
  final Color? color, iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onPressed,
      label: label,
      tooltip: label,
      child: Container(
        width: size,
        height: size - 4,
        alignment: Alignment.center,
        decoration:
            ShapeDecoration(color: onPhoto ? Palette.overPhoto : color ?? c.fill, shape: SlantBorder(cut: size * .21)),
        child: TekIcon(icon,
            size: iconSize, color: onPressed == null ? c.text2 : iconColor ?? (onPhoto ? Palette.chalk : c.text)),
      ),
    );
  }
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
      this.title,
      this.leading});
  final PreferredSizeWidget? appBar;

  /// With a title the page looks like every other one: [LookPage].
  final String? title;
  final Widget? leading;
  final List<Widget> children;
  final List<Widget> dock;
  final EdgeInsets? padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final below = dock.isEmpty ? null : Dock(children: dock);
    final list = ListView(
      padding: padding ?? EdgeInsets.fromLTRB(20, title == null ? 8 : 18, 20, 24),
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
      ],
    );
    return title == null
        ? Scaffold(appBar: appBar, bottomNavigationBar: below, body: SafeArea(bottom: false, child: list))
        : LookPage(title: title!, leading: leading, dock: below, body: list);
  }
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
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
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
  Widget build(BuildContext context) => SectionHead(text, trailing: trailing);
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

/// The plates to draw for [weight] in [unit], one side of the bar.
List<double> barPlates(double weight, String unit) => unit == 'lb' ? _lbShapes(weight) : platesPerSide(weight);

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
          child: CustomPaint(painter: _BarbellPainter(barPlates(weight, unit), context.c)),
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
    void box(double x, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, -h / 2, w, h), Paint()..color = color);
    box(-110.5, 221, 5, c.text2);
    for (final side in [1.0, -1.0]) {
      canvas
        ..save()
        ..scale(side, 1);
      box(116, 58, 8, c.text2);
      box(110, 6, 20, c.text);
      var x = 118.0;
      for (final (i, p) in plates.indexed) {
        if (x > 170) break; // more plates than the sleeve shows
        box(x, _w[p]!, _h[p]!, switch (i % 3) { 0 => c.text, 1 => c.steel2, _ => c.track });
        x += _w[p]! + 2;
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

/// One day of the week as a plate: tall on a training day, a sliver on a rest day.
class WeekPlate extends StatelessWidget {
  const WeekPlate(this.mark, {super.key, this.width = 14, this.height = 34});
  final DayMark mark;
  final double width, height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: width,
      height: height,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: mark == DayMark.rest ? 6 : height,
          color: switch (mark) {
            DayMark.done => c.text,
            DayMark.today => c.action,
            DayMark.planned => c.track,
            _ => c.fill
          },
        ),
      ),
    );
  }
}

/// The week in plates: done in Chalk, today in yellow, still to come in Iron.
class WeekBar extends StatelessWidget {
  const WeekBar(
      {super.key,
      required this.marks,
      required this.semanticLabel,
      this.onTapDay,
      this.selectable = false,
      this.today});

  /// Monday first, seven entries.
  final List<DayMark> marks;
  final String semanticLabel;

  /// Called with the weekday, 1 = Monday. In the day picker every day can be tapped.
  final ValueChanged<int>? onTapDay;
  final bool selectable;

  /// Weekday whose name is written in bold.
  final int? today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final days = weekdayShort(l);
    final lang = Localizations.localeOf(context).languageCode;
    final row = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: _day(
              context,
              marks[i],
              days[i],
              weekdayName(i + 1, lang),
              i + 1 == today || marks[i] == DayMark.today,
              onTapDay == null || (!selectable && marks[i] == DayMark.rest) ? null : () => onTapDay!(i + 1),
              Key('day-${i + 1}')),
        ),
    ]);
    if (onTapDay != null) return row;
    return Semantics(label: semanticLabel, excludeSemantics: true, child: row);
  }

  Widget _day(BuildContext context, DayMark mark, String short, String full, bool bold, VoidCallback? onTap, Key key) {
    final c = context.c;
    final strong = bold || (selectable && mark == DayMark.done);
    final content = Column(mainAxisSize: MainAxisSize.min, children: [
      WeekPlate(mark, width: selectable ? 22 : 14, height: selectable ? 48 : 34),
      const SizedBox(height: 8),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Text(short,
            maxLines: 1,
            style: context.t.labelMedium!
                .copyWith(color: strong ? c.text : c.text2, fontWeight: strong ? FontWeight.w800 : FontWeight.w500)),
      ),
    ]);
    final l = AppLocalizations.of(context);
    final label = selectable
        ? full
        : '$full, ${switch (mark) {
            DayMark.done => l.homeDayDone,
            DayMark.rest => l.homeRestDay,
            _ => l.homeDayWorkout,
          }}';
    if (onTap == null) return Semantics(label: label, excludeSemantics: true, child: content);
    return Semantics(
      button: true,
      selected: selectable ? mark == DayMark.done : null,
      label: label,
      excludeSemantics: true,
      child: InkResponse(key: key, onTap: onTap, radius: 30, child: content),
    );
  }
}

/// A weight plate seen from the front, with something in the middle.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.size, required this.color, required this.child, this.ring});
  final double size;
  final Color color;
  final Color? ring;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .07),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ring ?? context.c.bg, width: math.max(1.5, size * .02))),
          child: child,
        ),
      );
}

/// Milestone or score plate: a number with a word below. Records are Chalk, the rest Steel.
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
            ? c.on
            : c.text;
    final text = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(value, style: AppText.figure(size * 0.36, color: color)),
            Text(label, style: context.t.labelSmall!.copyWith(color: color)),
          ]),
        ),
      ),
    );
    if (reached) return Plate(size: size, color: record ? c.tint : c.plate, ring: record ? c.on : c.track, child: text);
    return SizedBox.square(
      dimension: size,
      child: Stack(fit: StackFit.expand, children: [
        CircularProgressIndicator(
            value: progress, strokeWidth: 6, color: c.text2, backgroundColor: c.fill, strokeCap: StrokeCap.butt),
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
      Text(title, style: strong ? context.t.titleLarge!.copyWith(fontSize: 17) : context.t.titleMedium),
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
            TekIcon(icon, size: 48, color: context.c.text2),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: AppText.title(34, color: context.c.text, height: .95)),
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
                  Semantics(
                      header: true, child: Text(title, style: AppText.title(34, color: context.c.text, height: .95))),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!, style: context.t.bodyMedium),
                  ],
                ]),
              ),
              const SizedBox(width: 12),
              RoundButton(
                  icon: TekIcons.xmark,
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

/// Slanted search field.
class SearchField extends StatelessWidget {
  const SearchField(
      {super.key, required this.hint, required this.onChanged, this.controller, this.onClear, this.autofocus = false});
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: context.t.bodyLarge,
        decoration: InputDecoration(
          hintText: hint,
          constraints: const BoxConstraints(minHeight: 50),
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 22, right: 12),
            child: Center(widthFactor: 1, heightFactor: 1, child: LookGlyph(LookIcons.search, color: context.c.text2)),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 54, minHeight: 48),
          suffixIcon: onClear == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton(
                      tooltip: AppLocalizations.of(context).libraryClearSearch,
                      icon: TekIcon(TekIcons.xmark, size: 16, color: context.c.text2),
                      onPressed: onClear),
                ),
          border: const SlantInputBorder(cut: AppSizes.slant),
          enabledBorder: const SlantInputBorder(cut: AppSizes.slant),
          focusedBorder: SlantInputBorder(cut: AppSizes.slant, borderSide: BorderSide(color: context.c.tint, width: 2)),
        ),
      );
}
