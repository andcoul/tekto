import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/domain/pro_offers.dart';
import '../../subscription/ui/pro_offer_options.dart';

/// Skippable post-plan trial offer (FR-004, T043). Never blocks the plan: "Not now" is always
/// visible. Prices come from the store (FR-032); Restore and cancel-anytime are always shown
/// (FR-031).
class TrialOfferScreen extends ConsumerStatefulWidget {
  const TrialOfferScreen({super.key});

  @override
  ConsumerState<TrialOfferScreen> createState() => _TrialOfferScreenState();
}

class _TrialOfferScreenState extends ConsumerState<TrialOfferScreen> {
  bool _annual = true;
  bool _busy = false;
  String? _error;

  Future<void> _purchase(ProOffer offer) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(proPurchaseProvider)(offer);
      // Trial started: replace the template plan with an AI plan (FR-004).
      if (mounted) context.go('/onboarding/generating?upgrade=1');
    } on Object {
      if (mounted) setState(() => _error = AppLocalizations.of(context).paywallPurchaseFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      await ref.read(proRestoreProvider)();
    } on Object {
      // Nothing to restore, or the store is unreachable; the user can continue on free.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offer = selectedOffer(ref.watch(proOffersProvider).value, annual: _annual);

    // Never a trial line without a way to start it: with nothing on sale the page explains Pro and
    // moves on.
    final offers = ref.watch(proOffersProvider);
    final none = !offers.isLoading && offer == null;

    return ProPage(
      text: none ? l.paywallFeatureGeneral : l.trialTitle,
      action:
          SlantButton(label: l.trialSkip, color: Palette.overPhoto, height: 44, onPressed: () => context.go('/home')),
      dock: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (context) => Text(_error!,
                  style: context.t.bodyMedium!.copyWith(color: context.c.bad), textAlign: TextAlign.center),
            ),
          ),
        if (offer != null)
          MainButton(label: l.trialStart, chevrons: true, onPressed: _busy ? null : () => _purchase(offer)),
        if (none) MainButton(label: l.continueButton, chevrons: true, onPressed: () => context.go('/home')),
        const SizedBox(height: 10),
        Builder(
          builder: (context) => Text(offerTerms(l, offer), style: context.t.bodyMedium, textAlign: TextAlign.center),
        ),
        Align(child: TextButton(onPressed: _busy ? null : _restore, child: Text(l.paywallRestore))),
      ],
      children: [
        const ProTable(),
        ProOfferOptions(annual: _annual, onChanged: _busy ? null : (v) => setState(() => _annual = v)),
        if (offer != null)
          TekGroup(header: l.trialHow, footer: l.trialSubtitle, children: [
            TekRow(title: l.trialToday, subtitle: l.trialTodayBody, strong: true),
            TekRow(title: l.trialBefore, subtitle: l.trialBeforeBody, strong: true),
            TekRow(title: l.trialDay14, subtitle: l.trialDay14Body(offer.priceString), strong: true),
          ]),
      ],
    );
  }
}
