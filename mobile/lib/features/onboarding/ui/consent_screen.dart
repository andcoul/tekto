import 'package:url_launcher/url_launcher.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/onboarding_controller.dart';
import '../domain/onboarding_gate.dart';

/// Explicit consent to health-data processing (GDPR Art. 9; Constitution II; T038).
///
/// During onboarding the consent is kept in the controller and saved with the profile.
/// With [reconsent] (an existing user who accepted an older text) it is saved immediately.
class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key, this.reconsent = false});
  final bool reconsent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: DockedPage(
        dock: [
          ElevatedButton(
            onPressed: () async {
              final now = DateTime.now().toUtc();
              ref.read(onboardingControllerProvider.notifier).giveConsent(now);
              if (reconsent) {
                final client = Supabase.instance.client;
                await client.from('users').update({
                  'consent_at': now.toIso8601String(),
                  'consent_version': kConsentVersion,
                }).eq('id', client.auth.currentUser!.id);
                if (context.mounted) context.go('/home');
                return;
              }
              if (context.mounted) context.go('/onboarding/quiz');
            },
            child: Text(l10n.consentAgree),
          ),
          // FR-038: the privacy policy is linked from onboarding.
          TextButton(
            onPressed: () => launchUrl(Uri.parse(kPrivacyPolicyUrl), mode: LaunchMode.externalApplication),
            child: Text(l10n.settingsPrivacyPolicy),
          ),
        ],
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
        gap: 16,
        children: [
          Align(alignment: Alignment.centerLeft, child: Icon(CupertinoIcons.lock, size: 44, color: context.c.text)),
          Semantics(header: true, child: Text(l10n.consentTitle, style: context.t.headlineLarge)),
          Text(l10n.consentBody, style: context.t.bodyLarge),
        ],
      ),
    );
  }
}
