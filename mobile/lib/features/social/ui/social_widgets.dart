// Shared by the friends, invite and profile screens: the initials avatar and the sharing choice.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../settings/domain/settings_service.dart';
import '../../settings/ui/settings_screen.dart';

/// Initials on a plain plate: calm, the same for everyone.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 44});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty ? '?' : parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.c.slab, shape: BoxShape.circle),
        child: Text(initials,
            textScaler: TextScaler.noScaling, style: context.t.titleMedium!.copyWith(fontSize: size * 0.36, height: 1)),
      ),
    );
  }
}

/// Sharing is off until the user turns it on (FR-049, Constitution II): one explicit tap.
class ShareOptInCard extends ConsumerWidget {
  const ShareOptInCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(settingsServiceProvider);
    if (service == null) return const SizedBox.shrink();
    final s = ref.watch(userSettingsProvider(service)).value;
    if (s == null || s.shareWorkouts) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Padding(
      key: const ValueKey('share-opt-in'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.shareOptInTitle, style: context.t.headlineSmall),
          const SizedBox(height: 6),
          Text(l.shareOptInBody, style: context.t.bodyMedium),
          const SizedBox(height: 14),
          SmallButton(label: l.shareOptInButton, primary: true, onPressed: () => service.setShareWorkouts(true)),
        ]),
      ),
    );
  }
}
