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
import 'package:tekto/features/subscription/ui/pro_offer_options.dart';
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

  /// Length of the free trial.
  static const _trialDays = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final date = DateFormat.yMMMMd(Localizations.localeOf(context).languageCode);
    final end = state.periodEndsAt;
    final hours = end?.difference(ref.watch(clockProvider)()).inHours;
    final trialDays = state.isTrial && hours != null ? (hours / 24).ceil().clamp(0, 365) : null;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      PhotoCard(
        image: 'assets/images/hero-curl.jpg',
        height: 380,
        fill: true,
        top: Align(
          alignment: Alignment.topLeft,
          child: PhotoTag('Tekto ${state.isPro ? l.subscriptionProBadge : l.subscriptionFreeBadge}',
              icon: state.isPro ? CupertinoIcons.star_fill : null, strong: state.isPro),
        ),
        child: Builder(
          builder: (context) =>
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (trialDays != null) ...[
              Text(l.subTrialHead, style: context.t.titleMedium!.copyWith(color: context.c.text2)),
              const SizedBox(height: 4),
              Text(l.subDaysLeft(trialDays), style: context.t.displayMedium),
              const SizedBox(height: 14),
              ExcludeSemantics(child: ProgressLine(trialDays / _trialDays)),
            ] else
              Text(state.isPro ? l.subProHead : l.subFreeHead, style: context.t.displaySmall),
            if (end != null) ...[
              const SizedBox(height: 10),
              Text(state.isTrial ? l.subUntil(date.format(end)) : l.subRenewsOn(date.format(end)),
                  style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 20),
      if (!state.isPro) ...[
        ElevatedButton(onPressed: () => context.push('/paywall'), child: Text(l.subSeePro)),
        const SizedBox(height: 20),
      ],
      ProFeatureList(header: l.subIncluded),
      const SizedBox(height: 24),
      TekGroup(inset: 62, footer: l.subscriptionManageHint, children: [
        if (state.isPro)
          TekRow(
            leading: const IconBadge(CupertinoIcons.creditcard),
            title: l.subManage,
            onTap: () => _openManageSubscription(Theme.of(context).platform),
          ),
        TekRow(
          leading: const IconBadge(CupertinoIcons.arrow_counterclockwise),
          title: l.subscriptionRestore,
          chevron: false,
          onTap: () => _restorePurchases(context, ref),
        ),
      ]),
      const SizedBox(height: 24),
      TekGroup(inset: 62, header: l.subLegal, children: [
        TekRow(
            leading: const IconBadge(CupertinoIcons.lock),
            title: l.settingsPrivacyPolicy,
            onTap: () => _launchUrl(kPrivacyPolicyUrl)),
        TekRow(
            leading: const IconBadge(CupertinoIcons.doc_text),
            title: l.subscriptionTerms,
            onTap: () => _launchUrl(kTermsUrl)),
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
