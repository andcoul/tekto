import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/shared/widgets/tek.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/subscription/domain/pro_offers.dart';
import 'package:url_launcher/url_launcher.dart';

/// Subscription management screen.
///
/// Shows current tier, trial / period end dates, and deep-links to the native
/// subscription management page on App Store / Play Store.
class SubscriptionSettingsScreen extends ConsumerWidget {
  const SubscriptionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entitlement = ref.watch(entitlementProvider);

    return Scaffold(
      appBar: AppBar(
          leading: const TekBack(fallback: '/settings'),
          title: Text(AppLocalizations.of(context).settingsSubscription)),
      body: entitlement.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(AppLocalizations.of(context).commonLoadError)),
        data: (state) => _Body(state: state),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.state});
  final EntitlementState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final date = DateFormat.yMMMMd(Localizations.localeOf(context).languageCode);
    final end = state.periodEndsAt;
    final days = end?.difference(ref.watch(clockProvider)()).inHours;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      HeroCard(
        child: Builder(
          builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (state.isTrial && days != null) ...[
              Text(l.subTrialHead, style: context.t.titleMedium),
              const SizedBox(height: 6),
              Text(l.subDaysLeft((days / 24).ceil()), style: context.t.displayMedium),
            ] else
              Text(state.isPro ? l.subProHead : l.subFreeHead, style: context.t.displaySmall),
          ]),
        ),
      ),
      const SizedBox(height: 20),
      if (!state.isPro) ...[
        ElevatedButton(onPressed: () => context.push('/paywall'), child: Text(l.subSeePro)),
        const SizedBox(height: 20),
      ],
      if (end != null) ...[
        TekGroup(children: [TekRow(title: state.isTrial ? l.subEnds : l.subRenews, value: date.format(end))]),
        const SizedBox(height: 20),
      ],
      TekGroup(footer: l.subscriptionManageHint, children: [
        if (state.isPro)
          TekRow(
            title: l.subManage,
            color: context.c.tint,
            chevron: false,
            onTap: () => _openManageSubscription(Theme.of(context).platform),
          ),
        TekRow(
          title: l.subscriptionRestore,
          color: context.c.tint,
          chevron: false,
          onTap: () => _restorePurchases(context, ref),
        ),
      ]),
      const SizedBox(height: 24),
      TekGroup(header: l.subLegal, children: [
        TekRow(title: l.settingsPrivacyPolicy, onTap: () => _launchUrl(kPrivacyPolicyUrl)),
        TekRow(title: l.subscriptionTerms, onTap: () => _launchUrl(kTermsUrl)),
      ]),
    ]);
  }

  Future<void> _openManageSubscription(TargetPlatform platform) async {
    // Platform-specific subscription management URL
    const iosUrl = 'https://apps.apple.com/account/subscriptions';
    const androidUrl = 'https://play.google.com/store/account/subscriptions';
    final uri = Uri.parse(
      platform == TargetPlatform.iOS ? iosUrl : androidUrl,
    );
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _restorePurchases(BuildContext context, WidgetRef ref) async {
    final restore = ref.read(proRestoreProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    try {
      await restore();
      messenger.showSnackBar(
        SnackBar(content: Text(l.subscriptionRestored)),
      );
    } on Object {
      messenger.showSnackBar(
        SnackBar(content: Text(l.subscriptionRestoreFailed)),
      );
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}
