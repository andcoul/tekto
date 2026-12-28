import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/onboarding_controller.dart';

/// Unskippable health disclaimer, shown before consent and the first plan (Constitution III).
/// One action only; no skip, close or back control.
class HealthDisclaimerScreen extends ConsumerWidget {
  const HealthDisclaimerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: DockedPage(
        dock: [
          ElevatedButton(
            onPressed: () {
              ref.read(onboardingControllerProvider.notifier).acceptDisclaimer();
              context.go('/onboarding/consent');
            },
            child: Text(l10n.healthDisclaimerAcknowledge),
          ),
        ],
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
        gap: 16,
        children: [
          Align(alignment: Alignment.centerLeft, child: Icon(CupertinoIcons.heart, size: 44, color: context.c.text)),
          Semantics(header: true, child: Text(l10n.healthDisclaimerTitle, style: context.t.headlineLarge)),
          Text(l10n.healthDisclaimerBody, style: context.t.bodyLarge),
        ],
      ),
    );
  }
}
