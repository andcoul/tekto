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
          MainButton(
            label: l10n.healthDisclaimerAcknowledge,
            onPressed: () {
              ref.read(onboardingControllerProvider.notifier).acceptDisclaimer();
              context.go('/onboarding/consent');
            },
          ),
        ],
        title: l10n.healthDisclaimerTitle,
        children: [
          Text(l10n.healthDisclaimerBody, style: context.t.bodyLarge!.copyWith(fontSize: 17)),
        ],
      ),
    );
  }
}
