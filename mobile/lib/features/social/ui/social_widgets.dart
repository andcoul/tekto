// Shared by the friends, invite and profile screens: the avatar and the sharing choice.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../profile/data/profile_photo.dart';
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
        decoration: ShapeDecoration(color: context.c.slab, shape: SlantBorder(cut: size * .16)),
        child: Text(initials,
            textScaler: TextScaler.noScaling, style: context.t.titleMedium!.copyWith(fontSize: size * 0.36, height: 1)),
      ),
    );
  }
}

/// A person's photo, or their initials when they have none (FR-049, FR-053).
class PersonAvatar extends ConsumerWidget {
  const PersonAvatar({super.key, required this.userId, required this.name, this.size = 44});
  final String userId, name;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initials = InitialsAvatar(name: name, size: size);
    final photo = ref.watch(profilePhotoProvider(userId)).value;
    if (photo == null) return initials;
    return SlantClip(
      cut: size * .16,
      child: Image.memory(photo,
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => initials),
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
