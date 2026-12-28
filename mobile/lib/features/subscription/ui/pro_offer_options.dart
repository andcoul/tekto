import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/pro_offers.dart';

/// Both Pro prices, from the store (FR-031, FR-032). Annual first.
class ProOfferOptions extends ConsumerWidget {
  const ProOfferOptions({super.key, required this.annual, required this.onChanged});

  final bool annual;

  /// Null while a purchase runs or offline.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    Widget unavailable() => CoachNote(text: l.proUnavailableInRegion);
    return ref.watch(proOffersProvider).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => unavailable(),
          data: (list) {
            if (list == null || list.isEmpty) return unavailable();
            final selected = selectedOffer(list, annual: annual)!;
            final savings = annualSavingsPercent(list);
            return Column(children: [
              for (final o in list)
                Padding(
                  padding: EdgeInsets.only(top: o == list.first ? 0 : 10),
                  child: TekOption(
                    key: ValueKey(o.isAnnual ? 'offer-annual' : 'offer-monthly'),
                    title: o.isAnnual ? l.priceYearly(o.priceString) : l.priceMonthly(o.priceString),
                    subtitle: !o.isAnnual
                        ? l.priceMonthlySub
                        : savings == null
                            ? l.priceYearlySub
                            : '${l.priceYearlySub}. ${l.paywallSave(savings)}.',
                    selected: o == selected,
                    onTap: onChanged == null ? null : () => onChanged!(o.isAnnual),
                  ),
                ),
            ]);
          },
        );
  }
}

/// The offer that matches the choice, or the only one sold; null when nothing is sold here.
ProOffer? selectedOffer(List<ProOffer>? list, {required bool annual}) =>
    list == null || list.isEmpty ? null : list.firstWhere((o) => o.isAnnual == annual, orElse: () => list.first);

/// "14 days free, then … Cancel anytime." for the chosen offer.
String offerTerms(AppLocalizations l, ProOffer? offer) => offer == null
    ? l.paywallCancelAnytime
    : kTestStore
        ? '${l.paywallCancelAnytime}. ${l.testStoreNote}'
        : offer.isAnnual
            ? l.priceAfterTrial(offer.priceString)
            : l.priceAfterTrialMonth(offer.priceString);

/// What Pro adds, as rows.
class ProFeatureList extends StatelessWidget {
  const ProFeatureList({super.key, required this.header, this.footer});
  final String header;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TekGroup(header: header, footer: footer, inset: 62, children: [
      TekRow(leading: const IconBadge(CupertinoIcons.graph_square), title: l.proAdapt, subtitle: l.proAdaptSub),
      TekRow(leading: const IconBadge(CupertinoIcons.camera), title: l.proForm),
      TekRow(leading: const IconBadge(CupertinoIcons.chat_bubble), title: l.proCoach),
      TekRow(leading: const IconBadge(CupertinoIcons.doc_text), title: l.proReport),
      TekRow(leading: const IconBadge(CupertinoIcons.arrow_down_to_line), title: l.proOffline),
    ]);
  }
}
