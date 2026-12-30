import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import 'look.dart';

/// "1:30", "0:15", "10:00".
String formatRest(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// The rest on one line: what comes after it, 15 seconds less or more, and the clock (FR-008).
/// Display only: the clock lives in the workout controller.
class RestLine extends StatelessWidget {
  const RestLine({super.key, required this.label, required this.secondsRemaining, required this.onAdjust});

  /// "Rest before set 3".
  final String label;
  final int secondsRemaining;

  /// Called with −15 or +15.
  final void Function(int deltaSec) onAdjust;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    // Read out every 30 s and at the end, not every second.
    final spoken = secondsRemaining % 30 == 0 || secondsRemaining == 10;
    Widget step(Key key, String text, String label, int by) => Pressable(
          key: key,
          onTap: () => onAdjust(by),
          label: label,
          tooltip: label,
          child: Container(
            constraints: const BoxConstraints(minHeight: 32, minWidth: 48),
            alignment: Alignment.center,
            decoration: ShapeDecoration(color: c.group, shape: const SlantBorder(cut: 7)),
            child: Text(text, style: AppText.number(14, color: c.text)),
          ),
        );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(children: [
        Expanded(child: Text(label, style: context.t.bodyMedium!.copyWith(fontSize: 15))),
        const SizedBox(width: 8),
        step(const Key('rest-less'), '−15', l.workoutRestRemove15, -15),
        step(const Key('rest-more'), '+15', l.workoutRestAdd15, 15),
        const SizedBox(width: 10),
        Semantics(
          liveRegion: spoken,
          child: Text(formatRest(secondsRemaining), style: AppText.number(18, color: c.text)),
        ),
      ]),
    );
  }
}
