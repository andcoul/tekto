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
    final l = AppLocalizations.of(context), c = context.c;
    final offer = selectedOffer(ref.watch(proOffersProvider).value, annual: _annual);

    // Never a trial headline without a way to start it: with nothing on sale the page explains Pro
    // and moves on.
    final offers = ref.watch(proOffersProvider);
    final none = !offers.isLoading && offer == null;
    const photo = 250.0;

    return PhotoPage(
      photoHeight: photo,
      dock: [
        if (_error != null)
          Text(_error!, style: context.t.bodyMedium!.copyWith(color: c.bad), textAlign: TextAlign.center),
        if (offer != null) ElevatedButton(onPressed: _busy ? null : () => _purchase(offer), child: Text(l.trialStart)),
        if (none) ElevatedButton(onPressed: () => context.go('/home'), child: Text(l.continueButton)),
        Text(offerTerms(l, offer), style: context.t.bodySmall, textAlign: TextAlign.center),
      ],
      bar: Align(
        alignment: Alignment.topRight,
        child: TextButton(
          onPressed: () => context.go('/home'),
          style: TextButton.styleFrom(
              backgroundColor: const Color(0xA80D0B0A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16)),
          child: Text(l.trialSkip),
        ),
      ),
      children: [
        PhotoCard(
          image: ExercisePhoto.asset('front-squat'),
          height: 300,
          photoHeight: photo,
          radius: BorderRadius.zero,
          child: Builder(
            builder: (context) => Semantics(
                header: true, child: Text(none ? l.paywallGeneralTitle : l.trialTitle, style: context.t.displayMedium)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ProOfferOptions(annual: _annual, onChanged: _busy ? null : (v) => setState(() => _annual = v)),
            if (offer != null) ...[
              const SizedBox(height: 24),
              TekGroup(header: l.trialHow, children: [
                TekRow(title: l.trialToday, subtitle: l.trialTodayBody, strong: true),
                TekRow(title: l.trialBefore, subtitle: l.trialBeforeBody, strong: true),
                TekRow(title: l.trialDay14, subtitle: l.trialDay14Body(offer.priceString), strong: true),
              ]),
            ],
            const SizedBox(height: 24),
            ProFeatureList(header: l.trialAdds, footer: l.trialSubtitle),
            const SizedBox(height: 8),
            TextButton(onPressed: _busy ? null : _restore, child: Text(l.paywallRestore)),
          ]),
        ),
      ],
    );
  }
}
