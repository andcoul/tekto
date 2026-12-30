import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// One caption line over a clip. Unlike [ClosedCaption], it takes only the space it needs, so the
/// parent decides where it sits. Empty between cues.
class ClipCaption extends StatelessWidget {
  const ClipCaption({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: ColoredBox(
        color: Palette.carbon.withValues(alpha: .78),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.dark.textTheme.labelLarge!.copyWith(color: Palette.chalk),
          ),
        ),
      ),
    );
  }
}
