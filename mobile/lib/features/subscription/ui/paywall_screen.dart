import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators, OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/local_db/database.dart';
import '../../../shared/widgets/tek.dart';
import '../../settings/domain/settings_service.dart';
import '../domain/pro_offers.dart';
import 'pro_offer_options.dart';

/// The Pro feature that opened the paywall; picks the line under the title (FR-031).
enum PaywallFeature {
  formCheck('form_check'),
  coach('coach'),
  adaptivePlan('adaptive_plan'),
  general('general');

  const PaywallFeature(this.key);

  /// Used in `/paywall?feature=<key>`.
  final String key;

  static PaywallFeature fromKey(String? key) =>
      values.firstWhere((f) => f.key == key, orElse: () => PaywallFeature.general);
}

/// Full-screen paywall (`/paywall?feature=…`). Never shown over a workout in progress: during
/// a workout [ProGateWidget] shows [PaywallView] in a bottom sheet instead (FR-030).
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.feature = PaywallFeature.general});
  final PaywallFeature feature;

  @override
  Widget build(BuildContext context) => PaywallView(feature: feature);
}

/// The newest scored free form check on this device, shown on the form-check paywall (FR-031).
final freeFormResultProvider = FutureProvider.autoDispose<({FormCheckSession check, Exercise? exercise})?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final db = ref.watch(appDatabaseProvider);
  final rows = await (db.select(db.formCheckSessions)
        ..where((s) => s.userId.equals(userId) & s.wasFreeTry.equals(true) & s.formScore.isNotNull())
        ..orderBy([(s) => OrderingTerm.desc(s.createdAt)])
        ..limit(1))
      .get();
  final check = rows.firstOrNull;
  if (check == null) return null;
  final exercise = await (db.select(db.exercises)..where((e) => e.slug.equals(check.exerciseSlug))).getSingleOrNull();
  return (check: check, exercise: exercise);
});

/// Go Pro, as a full page or in the workout's bottom sheet (T055): what free and Pro include, both
/// store prices (yearly chosen first), the user's own form result when the form check opened it, and,
/// always in view, the terms and Restore purchases (FR-031, FR-032). Offline, purchase and restore
/// are disabled with a notice.
class PaywallView extends ConsumerStatefulWidget {
  const PaywallView({super.key, required this.feature, this.inSheet = false});
  final PaywallFeature feature;

  /// In the workout bottom sheet: no photo, and a "Continue workout" action.
  final bool inSheet;

  @override
  ConsumerState<PaywallView> createState() => _PaywallViewState();
}

class _PaywallViewState extends ConsumerState<PaywallView> {
  bool _annual = true;
  bool _busy = false;
  String? _message;

  Future<void> _purchase(ProOffer offer) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref.read(proPurchaseProvider)(offer);
      if (mounted) Navigator.of(context).maybePop();
    } on Object {
      if (mounted) setState(() => _message = l.paywallPurchaseFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(proRestoreProvider)();
    } on Object {
      if (mounted) setState(() => _message = l.paywallRestoreFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Unknown connectivity counts as offline: never start a purchase that cannot complete.
    final online = ref.watch(isOnlineProvider).value ?? false;
    final enabled = online && !_busy;
    final offer = selectedOffer(ref.watch(proOffersProvider).value, annual: _annual);
    final result = widget.feature == PaywallFeature.formCheck ? ref.watch(freeFormResultProvider).value : null;
    final text = switch (widget.feature) {
      PaywallFeature.formCheck => result != null ? l.paywallFormBody : l.paywallFeatureFormCheck,
      PaywallFeature.coach => l.paywallFeatureCoach,
      PaywallFeature.adaptivePlan => l.paywallFeatureAdaptivePlan,
      PaywallFeature.general => l.paywallFeatureGeneral,
    };
    final children = [
      if (result != null) _FormResultCard(check: result.check, exercise: result.exercise),
      const ProTable(),
      ProOfferOptions(annual: _annual, onChanged: enabled ? (v) => setState(() => _annual = v) : null),
    ];
    final dock = [
      if (!online || _message != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Builder(
            builder: (context) => Text(_message ?? l.paywallOffline,
                textAlign: TextAlign.center,
                style: context.t.bodyMedium!.copyWith(color: _message == null ? context.c.text : context.c.bad)),
          ),
        ),
      if (offer != null) ...[
        MainButton(label: l.paywallTrialCta, chevrons: true, onPressed: enabled ? () => _purchase(offer) : null),
        const SizedBox(height: 10),
      ],
      Builder(
        builder: (context) => Text(offerTerms(l, offer), textAlign: TextAlign.center, style: context.t.bodyMedium),
      ),
      Wrap(alignment: WrapAlignment.center, children: [
        TextButton(onPressed: enabled ? _restore : null, child: Text(l.paywallRestore)),
        if (!widget.inSheet) ...[
          TextButton(onPressed: () => _open(kTermsUrl), child: Text(l.paywallTerms)),
          TextButton(onPressed: () => _open(kPrivacyPolicyUrl), child: Text(l.paywallPrivacy)),
        ] else
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.paywallContinueWorkout)),
      ]),
    ];

    if (!widget.inSheet) {
      return ProPage(
        text: text,
        leading: SlantIconButton(
          icon: LookIcons.back,
          label: MaterialLocalizations.of(context).backButtonTooltip,
          color: Palette.overPhoto,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        dock: dock,
        children: children,
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FitTitle(l.proTitle, size: 72),
            const SizedBox(height: 6),
            Text(text, style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
            for (final w in children) ...[const SizedBox(height: 18), w],
          ]),
        ),
      ),
      ProDock(children: dock),
    ]);
  }

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// The user's own free form check: score, lift, reps and the first thing to fix.
class _FormResultCard extends StatelessWidget {
  const _FormResultCard({required this.check, required this.exercise});
  final FormCheckSession check;
  final Exercise? exercise;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    final name =
        exercise == null ? check.exerciseSlug.replaceAll('-', ' ') : (fr ? exercise!.nameFr : exercise!.nameEn);
    final tip = (fr ? check.topTipFr : check.topTipEn) ?? '';
    final flagged = (jsonDecode(check.flaggedReps) as List).cast<int>().toSet();
    final reps = check.repCount;
    return HeroCard(
      key: const ValueKey('own-form-result'),
      child: Builder(
        builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Medal(value: '${check.formScore}', label: l.paywallOutOf, size: 88),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.paywallYourLift(name, reps), style: context.t.titleMedium),
                const SizedBox(height: 4),
                Text(tip.isEmpty ? l.formCheckGreatForm : tip, style: context.t.bodyMedium),
              ]),
            ),
          ]),
          if (reps > 0) ...[
            const SizedBox(height: 16),
            RepMarks(reps: reps, flagged: flagged),
          ],
        ]),
      ),
    );
  }
}

/// One bar per counted rep; reps to review are shorter and bronze.
class RepMarks extends StatelessWidget {
  const RepMarks({super.key, required this.reps, required this.flagged});
  final int reps;
  final Set<int> flagged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    return Semantics(
      label: flagged.isEmpty
          ? '${l.formCheckRepsCounted(reps)}. ${l.formCheckNoFlaggedReps}'
          : l.paywallRepsLabel(reps, flagged.join(', ')),
      excludeSemantics: true,
      child: SizedBox(
        height: 44,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 1; i <= reps && i <= 30; i++)
            Expanded(
              child: Container(
                height: flagged.contains(i) ? 20 : 40,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration:
                    ShapeDecoration(color: flagged.contains(i) ? c.warm : c.text, shape: const SlantBorder(cut: 3)),
              ),
            ),
        ]),
      ),
    );
  }
}
