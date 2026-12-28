import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'tek.dart';

/// "1:30", "0:15", "10:00".
String formatRest(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// The rest countdown in very large digits over a bar, and ±15 s (FR-008). Display only: the clock
/// lives in the workout controller.
class RestTimerWidget extends StatelessWidget {
  const RestTimerWidget(
      {super.key, required this.secondsRemaining, required this.totalSeconds, required this.onAdjust});

  final int secondsRemaining, totalSeconds;

  /// Called with −15 or +15.
  final void Function(int deltaSec) onAdjust;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    // Read out every 30 s and at the end, not every second.
    final spoken = secondsRemaining % 30 == 0 || secondsRemaining == 10;
    return Column(children: [
      Semantics(
        liveRegion: spoken,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Text(formatRest(secondsRemaining), style: AppText.hero(124, color: c.text)),
        ),
      ),
      const SizedBox(height: 12),
      ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            minHeight: 10,
            value: totalSeconds == 0 ? 0 : (secondsRemaining / totalSeconds).clamp(0, 1),
            color: c.tint,
            backgroundColor: c.fill,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        Tooltip(
            message: l.workoutRestRemove15,
            child: SmallButton(key: const Key('rest-less'), label: l.workoutRestLess, onPressed: () => onAdjust(-15))),
        Tooltip(
            message: l.workoutRestAdd15,
            child: SmallButton(key: const Key('rest-more'), label: l.workoutRestMore, onPressed: () => onAdjust(15))),
      ]),
    ]);
  }
}
