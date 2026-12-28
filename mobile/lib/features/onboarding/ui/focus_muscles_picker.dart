// Focus muscles (FR-052): pick up to 3 on the body figure. Used in onboarding and in Training
// preferences.
import 'package:flutter/material.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';

class FocusMusclesPicker extends StatelessWidget {
  const FocusMusclesPicker({super.key, required this.selected, required this.onToggle, required this.isPro});
  final List<String> selected;
  final ValueChanged<String> onToggle;

  /// Free users can still pick; the choice only shapes Pro plans, so they see a note (FR-052).
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final full = selected.length >= maxFocusMuscles;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!isPro) ...[
        Text(l.focusProNote, key: const ValueKey('focus-pro-note'), style: context.t.bodySmall),
        const SizedBox(height: 16),
      ],
      TileGrid(children: [
        for (final g in kMuscleGroups)
          TekTile(
            key: ValueKey('focus-$g'),
            label: muscleGroupLabel(g, lang),
            selected: selected.contains(g),
            dimmed: full && !selected.contains(g),
            onTap: () => onToggle(g),
            picture: (side) => MuscleTile(group: g, size: side),
          ),
      ]),
    ]);
  }
}
