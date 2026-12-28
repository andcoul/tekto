import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../features/coach/ui/coach_launcher.dart';
import 'tek.dart';

/// The four top-level tabs, in display order (FR-048); the coach is the round button beside them.
enum TektoTab {
  home('/home', 'home', CupertinoIcons.house, CupertinoIcons.house_fill),
  progress('/progress', 'progress', CupertinoIcons.chart_bar, CupertinoIcons.chart_bar_fill),
  library('/library', 'library', CupertinoIcons.square_grid_2x2, CupertinoIcons.square_grid_2x2_fill),
  profile('/profile', 'profile', CupertinoIcons.person, CupertinoIcons.person_fill);

  const TektoTab(this.path, this.coachScreen, this.icon, this.activeIcon);
  final String path;

  /// Screen name sent to the coach as `context.screen` (see CoachButton).
  final String coachScreen;
  final IconData icon;
  final IconData activeIcon;

  String label(AppLocalizations l) => switch (this) {
        TektoTab.home => l.navHome,
        TektoTab.progress => l.navProgress,
        TektoTab.library => l.navLibrary,
        TektoTab.profile => l.navProfile,
      };

  /// The tab whose root screen is [location], or null on any deeper screen
  /// (an exercise detail, for example), where the bar is hidden.
  static TektoTab? forLocation(String location) {
    for (final t in values) {
      if (location == t.path) return t;
    }
    return null;
  }
}

/// Wraps the main screens: the screen fills the page and the floating tab bar
/// sits over its bottom edge (design: frosted pill, neutral round coach button).
/// Screens that use SafeArea keep their last row clear of the bar, because the
/// bar's height is added to the bottom padding they see.
class TabShell extends StatelessWidget {
  const TabShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const double barHeight = 62;
  static const double barGap = 12;

  @override
  Widget build(BuildContext context) {
    final active = TektoTab.forLocation(location);
    if (active == null) return child;
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    final reserved = barHeight + barGap + (bottomInset > 0 ? 0 : barGap);
    return Stack(
      children: [
        MediaQuery(
          data: media.copyWith(padding: media.padding.copyWith(bottom: bottomInset + reserved)),
          child: child,
        ),
        Positioned(
          left: AppSpacing.base,
          right: AppSpacing.base,
          bottom: (bottomInset > 0 ? bottomInset : barGap),
          // Home is a dark photo in light mode too.
          child: active == TektoTab.home
              ? Theme(data: AppTheme.hero, child: TektoTabBar(active: active))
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
    return SizedBox(
      height: TabShell.barHeight,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TabShell.barHeight / 2),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.c.bar,
                    borderRadius: BorderRadius.circular(TabShell.barHeight / 2),
                    border: Border.all(color: context.c.sep),
                  ),
                  child: Material(
                    type: MaterialType.transparency, // ink needs a Material; the shell has none above the bar
                    child: Row(children: [
                      for (final t in TektoTab.values)
                        Expanded(
                          child: _TabButton(
                            tab: t,
                            label: t.label(l),
                            selected: t == active,
                            onTap: () => context.go(t.path),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Semantics(
            button: true,
            label: l.homeCoach,
            child: Material(
              color: context.c.slab,
              shape: CircleBorder(side: BorderSide(color: context.c.sep)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => openCoach(context, screen: active.coachScreen),
                child: SizedBox.square(
                  dimension: TabShell.barHeight,
                  child: Icon(CupertinoIcons.chat_bubble_fill, color: context.c.text, size: 24),
                ),
              ),
            ),
          ),
        ],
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
    final color = selected ? context.c.text : context.c.text2;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: selected ? null : onTap,
        radius: 32,
        child: Container(
          height: TabShell.barHeight - 10,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
              color: selected ? context.c.fill : null, borderRadius: BorderRadius.circular(TabShell.barHeight / 2)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? tab.activeIcon : tab.icon, color: selected ? context.c.tint : color, size: 21),
              const SizedBox(height: 2),
              MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: context.t.labelSmall!.copyWith(fontSize: 11, color: color),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
