import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/movement.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/exercise_provider.dart';

/// Gallery tab (FR-013): every exercise as a photo cut on the diagonal, two columns that never line
/// up. A tap opens the photo over the full width with its first cue and the way to its video.
class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  final _scroll = ScrollController();
  Movement? _filter;
  String? _open;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _pick(Movement? m) {
    setState(() {
      _filter = m;
      _open = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _toggle(String slug) {
    setState(() => _open = _open == slug ? null : slug);
    if (_open == null) return;
    // Brings the whole opened photo into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final layout = _layout, at = _shown.indexWhere((e) => e.slug == _open);
      if (!mounted || layout == null || at < 0 || !_scroll.hasClients) return;
      final view = _scroll.position, tile = layout.tiles[at];
      final low = tile.bottom + _Mosaic.lap + 28 - (view.viewportDimension - MediaQuery.paddingOf(context).bottom);
      final to = math.min(math.max(view.pixels, low), tile.top).clamp(0.0, view.maxScrollExtent);
      if ((to - view.pixels).abs() < 1) return;
      MediaQuery.disableAnimationsOf(context)
          ? _scroll.jumpTo(to)
          : _scroll.animateTo(to, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    });
  }

  List<ExerciseModel> _shown = const [];
  _Mosaic? _layout;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(exercisesProvider);
    _shown = [
      for (final e in all.value ?? const <ExerciseModel>[])
        if (_filter == null || isMovement(e, _filter!)) e,
    ];
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;

    return LookPage(
      title: l.navGallery,
      subtitle: all.hasValue ? l.gallerySubtitle(_shown.length) : ' ',
      action: SlantIconButton(
          icon: LookIcons.search, label: l.gallerySearch, onPressed: () => context.go('/library/all?search=1')),
      below: Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: FilterRow(children: [
          TekChip(label: l.galleryAll, selected: _filter == null, onTap: () => _pick(null)),
          for (final m in [Movement.legs, Movement.push, Movement.pull, Movement.fullBody, Movement.core])
            TekChip(
                key: ValueKey('movement-${m.name}'), label: m.label(l), selected: _filter == m, onTap: () => _pick(m)),
        ]),
      ),
      body: all.isLoading && !all.hasValue
          ? const Center(child: CircularProgressIndicator())
          : all.hasError && !all.hasValue
              ? EmptyState(
                  icon: TekIcons.exclamationmarkCircle,
                  title: l.navGallery,
                  text: l.commonLoadError,
                  action: SmallButton(label: l.commonTryAgain, onPressed: () => ref.invalidate(exercisesProvider)),
                )
              : LayoutBuilder(builder: (context, box) {
                  final layout = _layout = _Mosaic(
                    count: _shown.length,
                    open: _open == null ? -1 : _shown.indexWhere((e) => e.slug == _open),
                    width: box.maxWidth - 40,
                    // Very large text needs the full width.
                    columns: scale > 1.35 ? 1 : 2,
                    grow: scale > 1.35 ? (scale - 1) * 150 : 0,
                  );
                  return CustomScrollView(controller: _scroll, slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.paddingOf(context).bottom + 28),
                      sliver: SliverGrid.builder(
                        gridDelegate: _MosaicDelegate(layout),
                        itemCount: _shown.length,
                        itemBuilder: (context, i) {
                          final e = _shown[i], open = e.slug == _open;
                          return _Tile(
                              key: ValueKey('tile-${e.slug}'),
                              exercise: e,
                              lang: lang,
                              open: open,
                              onTap: () => _toggle(e.slug));
                        },
                      ),
                    ),
                  ]);
                }),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.exercise, required this.lang, required this.open, required this.onTap});
  final ExerciseModel exercise;
  final String lang;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), e = exercise;
    final name = lang == 'fr' ? e.nameFr : e.nameEn, cues = lang == 'fr' ? e.cuesFr : e.cuesEn;
    final level = exerciseLevel(e.slug), kit = equipmentLabels(e.equipment, l);
    return Theme(
      data: AppTheme.dark, // on a dark photo in both modes
      child: Builder(builder: (context) {
        final t = context.t, c = context.c;
        return ClipPath(
          clipper: TileCut(open ? 34 : 22),
          child: Material(
            color: Palette.rack,
            child: Stack(fit: StackFit.expand, children: [
              ExercisePhoto(e.slug),
              Shade(
                  stops: open ? const [0, .3, .68] : const [0, .45, .88],
                  shade: open ? const [0, 0, .9] : const [0, 0, .82]),
              Semantics(
                button: true,
                expanded: open,
                label: '${open ? l.galleryClose(name) : l.galleryOpen(name)}, ${levelLabel(l, level)}',
                child: InkWell(onTap: onTap),
              ),
              Positioned(
                left: open ? 18 : 12,
                right: open ? 18 : 12,
                bottom: open ? 36 : 26,
                child: open
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        IgnorePointer(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            FitTitle(name, size: 50, stackedSize: 50, maxLines: 3),
                            const SizedBox(height: 10),
                            Row(children: [
                              LevelPlates(level),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text('${levelLabel(l, level)}, ${kit[0].toLowerCase()}${kit.substring(1)}',
                                    style: t.labelLarge!.copyWith(fontSize: 14, color: c.text)),
                              ),
                            ]),
                            if (cues.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(cues.first, style: t.bodyMedium!.copyWith(color: c.text)),
                            ],
                          ]),
                        ),
                        const SizedBox(height: 10),
                        SlantButton(
                          label: l.galleryWatch,
                          icon: LookIcons.play,
                          primary: true,
                          height: 46,
                          fontSize: 18,
                          onPressed: () => context.push('/library/${e.slug}'),
                        ),
                      ])
                    : IgnorePointer(
                        child: ExcludeSemantics(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            LevelPlates(level),
                            const SizedBox(height: 6),
                            MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.6,
                              child: WordTitle(name, size: 25),
                            ),
                          ]),
                        ),
                      ),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// Where every tile goes: each one under the column that ends first, with heights that differ, and
/// the open one over the full width. Tiles lap over each other by [lap], which leaves an even
/// diagonal gap between their cut edges.
class _Mosaic {
  _Mosaic({required int count, required int open, required double width, required int columns, required double grow}) {
    const gap = 8.0;
    final column = (width - gap * (columns - 1)) / columns;
    final ends = List.filled(columns, 0.0);
    final last = List.filled(columns, -1);
    for (var i = 0; i < count; i++) {
      if (i == open) {
        // The shorter column grows to the same edge, so nothing stays empty above the open photo.
        final top = ends.reduce(math.max);
        for (var k = 0; k < columns; k++) {
          if (last[k] >= 0 && ends[k] < top) {
            final t = tiles[last[k]];
            tiles[last[k]] = Rect.fromLTRB(t.left, t.top, t.right, top);
          }
        }
        tiles.add(Rect.fromLTWH(0, top, width, 440 + grow * 1.4));
        ends.fillRange(0, columns, tiles.last.bottom);
        continue;
      }
      var k = 0;
      for (var j = 1; j < columns; j++) {
        if (ends[j] < ends[k]) k = j;
      }
      tiles.add(Rect.fromLTWH(k * (column + gap), ends[k], column, _heights[i % _heights.length] + grow));
      ends[k] = tiles.last.bottom;
      last[k] = i;
    }
    height = (ends.isEmpty ? 0.0 : ends.reduce(math.max)) + lap;
  }

  static const _heights = [250.0, 190.0, 240.0, 190.0, 250.0, 190.0, 240.0, 190.0, 240.0, 240.0, 240.0];
  static const lap = 14.0;

  /// Without the lap.
  final tiles = <Rect>[];
  late final double height;
}

class _MosaicDelegate extends SliverGridDelegate {
  const _MosaicDelegate(this.mosaic);
  final _Mosaic mosaic;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) => _MosaicLayout(mosaic);

  @override
  bool shouldRelayout(_MosaicDelegate old) => old.mosaic != mosaic;
}

class _MosaicLayout extends SliverGridLayout {
  const _MosaicLayout(this.mosaic);
  final _Mosaic mosaic;

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset) {
    final i = mosaic.tiles.indexWhere((r) => r.bottom + _Mosaic.lap > scrollOffset);
    return i < 0 ? math.max(0, mosaic.tiles.length - 1) : i;
  }

  @override
  int getMaxChildIndexForScrollOffset(double scrollOffset) =>
      math.max(0, mosaic.tiles.lastIndexWhere((r) => r.top <= scrollOffset));

  @override
  SliverGridGeometry getGeometryForChildIndex(int index) {
    final r = mosaic.tiles[math.min(index, mosaic.tiles.length - 1)];
    return SliverGridGeometry(
        scrollOffset: r.top,
        crossAxisOffset: r.left,
        mainAxisExtent: r.height + _Mosaic.lap + (r.left == 0 && r.width > mosaic.tiles.first.width * 1.5 ? 12 : 0),
        crossAxisExtent: r.width);
  }

  @override
  double computeMaxScrollOffset(int childCount) => mosaic.height;
}
