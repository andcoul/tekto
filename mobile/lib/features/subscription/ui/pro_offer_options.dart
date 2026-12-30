import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/pro_offers.dart';

/// Both Pro prices, from the store (FR-031, FR-032), as two slanted blocks side by side. Yearly first.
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
            final options = [
              for (final o in list)
                ProOfferCard(
                  key: ValueKey(o.isAnnual ? 'offer-annual' : 'offer-monthly'),
                  title: o.isAnnual ? l.proYearly : l.proMonthly,
                  price: o.priceString,
                  detail: !o.isAnnual
                      ? l.proEveryMonth
                      : switch (perMonth(o)) { final p? => l.proAMonth(p), null => l.priceYearlySub },
                  saving: o.isAnnual && savings != null ? l.paywallSave(savings) : null,
                  selected: o == selected,
                  onTap: onChanged == null ? null : () => onChanged!(o.isAnnual),
                ),
            ];
            // Very large text: one under the other.
            return MediaQuery.textScalerOf(context).scale(10) > 14
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final (i, o) in options.indexed) ...[if (i > 0) const SizedBox(height: 8), o],
                  ])
                : IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final o in options) Expanded(child: o),
                    ]),
                  );
          },
        );
  }
}

/// One price: the chosen one is Chalk.
class ProOfferCard extends StatelessWidget {
  const ProOfferCard(
      {super.key,
      required this.title,
      required this.price,
      required this.detail,
      this.saving,
      required this.selected,
      required this.onTap});
  final String title, price, detail;
  final String? saving;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, color = selected ? c.on : c.text;
    final text = context.t.bodyMedium!.copyWith(color: color, fontWeight: FontWeight.w600, height: 1.25);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? c.tint : c.group,
        shape: const SlantBorder(cut: AppSizes.slant),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 15, 20, 15),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: text.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              FittedBox(
                  fit: BoxFit.scaleDown, child: Text(price, style: AppText.figure(38, color: color, height: .95))),
              const SizedBox(height: 5),
              Text(detail, style: text),
              if (saving case final s?) ...[
                const SizedBox(height: 5),
                Text(s, style: text.copyWith(fontWeight: FontWeight.w800)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// The offer that matches the choice, or the only one sold; null when nothing is sold here.
ProOffer? selectedOffer(List<ProOffer>? list, {required bool annual}) =>
    list == null || list.isEmpty ? null : list.firstWhere((o) => o.isAnnual == annual, orElse: () => list.first);

/// "Then … a year. Cancel anytime in your store." for the chosen offer.
String offerTerms(AppLocalizations l, ProOffer? offer) => offer == null
    ? l.paywallCancelAnytime
    : kTestStore
        ? '${l.paywallCancelAnytime}. ${l.testStoreNote}'
        : offer.isAnnual
            ? l.priceAfterTrial(offer.priceString)
            : l.priceAfterTrialMonth(offer.priceString);

/// What free and Pro include, side by side (FR-029).
class ProTable extends StatelessWidget {
  const ProTable({super.key, this.history = false});

  /// Adds the row about past workouts.
  final bool history;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final rows = [
      (l.proTablePlans, l.proTablePlansFree, l.proTablePlansPro),
      (l.proTableChanges, l.proTableNo, l.proTableYes),
      (l.navCoach, l.proTableCoachFree, l.proTableUnlimited),
      (l.proTableForm, l.proTableFormFree, l.proTableUnlimited),
      if (history) (l.proTableHistory, l.proTableHistoryFree, l.proTableHistoryPro),
      (l.proTableOffline, l.proTableNo, l.proTableYes),
    ];
    final base = context.t.bodyMedium!.copyWith(fontSize: 15, height: 1.3);
    final name = base.copyWith(fontWeight: FontWeight.w600, color: c.text);
    final free = base.copyWith(color: c.text2);
    final pro = base.copyWith(fontWeight: FontWeight.w800, color: c.text);
    Widget cell(String s, TextStyle style, {bool head = false, double left = 0}) =>
        Padding(padding: EdgeInsets.fromLTRB(left, head ? 0 : 9, 6, head ? 10 : 9), child: Text(s, style: style));
    // Very large text: three narrow columns would break every word.
    if (MediaQuery.textScalerOf(context).scale(10) > 14) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, (what, no, yes)) in rows.indexed)
          LineRow(first: i == 0, title: what, subtitle: '${l.proTableFree}: $no\nPro: $yes'),
      ]);
    }
    return Table(
      columnWidths: const {0: FlexColumnWidth(38), 1: FlexColumnWidth(29), 2: FlexColumnWidth(33)},
      children: [
        TableRow(children: [
          cell(l.proTableWhat, free.copyWith(fontWeight: FontWeight.w600), head: true),
          cell(l.proTableFree, free.copyWith(fontWeight: FontWeight.w600), head: true, left: 6),
          cell('Pro', pro, head: true, left: 6),
        ]),
        for (final (i, (what, no, yes)) in rows.indexed)
          TableRow(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: i == 0 ? c.track : c.fill))),
            children: [cell(what, name), cell(no, free, left: 6), cell(yes, pro, left: 6)],
          ),
      ],
    );
  }
}

/// The Go Pro page: the bar end behind the title, [children] below, [dock] always in view. Always
/// dark, like every page whose title crosses the edge of its photo.
class ProPage extends StatelessWidget {
  const ProPage({super.key, required this.text, this.leading, this.action, required this.children, required this.dock});

  /// Under the title.
  final String text;
  final Widget? leading, action;
  final List<Widget> children, dock;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.dark,
        child: LightStatusBar(
          child: Builder(builder: (context) {
            final top = MediaQuery.paddingOf(context).top;
            return Scaffold(
              body: Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Stack(children: [
                      CutPhoto(
                        height: 232 + top,
                        share: .78,
                        stops: const [0, .45, 1],
                        shade: const [.35, .55, .86],
                        child: const LookPhoto('bar-end'),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(14, top + 4, 14, 20),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final w in [
                            Row(children: [if (leading != null) leading!, const Spacer(), if (action != null) action!]),
                            const SizedBox(height: 4),
                            FitTitle(AppLocalizations.of(context).proTitle, size: 116, height: .84),
                            const SizedBox(height: 8),
                            Text(text, style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.35)),
                            const SizedBox(height: 26),
                            for (final (i, w) in children.indexed) ...[if (i > 0) const SizedBox(height: 20), w],
                          ])
                            // The slanted ends of the prices hang into the margin, so their faces line up.
                            w is ProOfferOptions
                                ? w
                                : Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: w),
                        ]),
                      ),
                    ]),
                  ),
                ),
                ProDock(children: dock),
              ]),
            );
          }),
        ),
      );
}

/// Outside the scroll area, so the button, the terms and restore are always in view (FR-031).
class ProDock extends StatelessWidget {
  const ProDock({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}
