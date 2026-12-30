import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../features/workout/domain/home_workouts.dart';
import 'look.dart';

/// The four pages of the tab bar, in display order (FR-048); the button between them starts the
/// workout that is waiting.
enum TektoTab {
  home('/home', LookIcons.home, LookIcons.homeOn),
  gallery('/library', LookIcons.gallery, LookIcons.galleryOn),
  progress('/progress', LookIcons.progress, LookIcons.progressOn),
  coach('/coach', LookIcons.coach, LookIcons.coachOn);

  const TektoTab(this.path, this.icon, this.activeIcon);
  final String path;
  final LookIcon icon, activeIcon;

  String label(AppLocalizations l) => switch (this) {
        TektoTab.home => l.navHome,
        TektoTab.gallery => l.navGallery,
        TektoTab.progress => l.navProgress,
        TektoTab.coach => l.homeCoach,
      };

  /// The tab [location] belongs to, or null on a screen without the bar. The list of all exercises
  /// is the second view of the gallery.
  static TektoTab? forLocation(String location) {
    if (location == '/library/all') return gallery;
    for (final t in values) {
      if (location == t.path) return t;
    }
    return null;
  }
}

/// Wraps the main screens: the screen fills the page and the tab bar covers its bottom edge. Screens
/// that use the bottom padding keep their last row clear of the bar, because its height is part of
/// the padding they see.
class TabShell extends StatelessWidget {
  const TabShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const double _content = 60;

  /// Height of the bar with the phone's bottom edge.
  static double barHeight(BuildContext context) => _content + (MediaQuery.viewPaddingOf(context).bottom > 0 ? 22 : 8);

  @override
  Widget build(BuildContext context) {
    final active = TektoTab.forLocation(location);
    if (active == null) return child;
    final media = MediaQuery.of(context), height = barHeight(context);
    // The keyboard covers the bar.
    final typing = media.viewInsets.bottom > 0;
    return Stack(
      children: [
        MediaQuery(
          data: typing ? media : media.copyWith(padding: media.padding.copyWith(bottom: height)),
          child: child,
        ),
        if (!typing)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height,
            // Home lies on a dark photo in light mode too.
            child: active == TektoTab.home
                ? Theme(data: AppTheme.dark, child: TektoTabBar(active: active))
                : TektoTabBar(active: active),
          ),
      ],
    );
  }
}

class TektoTabBar extends StatelessWidget {
  const TektoTabBar({super.key, required this.active});

  final TektoTab active;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget tab(TektoTab t) => Expanded(
          child: _TabButton(tab: t, label: t.label(l), selected: t == active, onTap: () => context.go(t.path)),
        );
    return Material(
      color: context.c.bar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tab(TektoTab.home),
          tab(TektoTab.gallery),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Consumer(
                builder: (context, ref, _) {
                  final path = ref.watch(startWorkoutPathProvider);
                  return SlantIconButton(
                    key: const ValueKey('tab-start'),
                    icon: LookIcons.barbell,
                    label: l.homeStartWorkout,
                    width: 64,
                    cut: AppSizes.slantMd,
                    // A workout is a screen of its own; the plan opens above the tabs.
                    onPressed: () => path == '/plan' ? context.push(path) : context.go(path),
                  );
                },
              ),
            ),
          ),
          tab(TektoTab.progress),
          tab(TektoTab.coach),
        ]),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.label, required this.selected, required this.onTap});

  final TektoTab tab;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, color = selected ? c.text : c.text2;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: selected ? null : onTap,
        radius: 36,
        child: SizedBox(
          height: TabShell._content,
          child: Column(children: [
            // The bar's own accent: a yellow edge over the open page.
            Container(width: 28, height: 4, color: selected ? c.action : null),
            const SizedBox(height: 10),
            LookGlyph(selected ? tab.activeIcon : tab.icon, color: color),
            const SizedBox(height: 4),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              // A long name gets a little smaller instead of being cut.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    style: context.t.labelSmall!
                        .copyWith(color: color, height: 1.2, fontWeight: selected ? FontWeight.w700 : FontWeight.w600)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
