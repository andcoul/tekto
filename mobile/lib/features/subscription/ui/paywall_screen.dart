import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators, OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/bundled_clip.dart';
import '../../../shared/services/local_db/database.dart';
import '../../../shared/widgets/tek.dart';
import '../../settings/domain/settings_service.dart';
import '../domain/pro_offers.dart';
import 'pro_offer_options.dart';

/// The Pro feature that opened the paywall; picks the value clip and copy (FR-031).
enum PaywallFeature {
  formCheck('form_check'),
  coach('coach'),
  adaptivePlan('adaptive_plan'),
  general('general');

  const PaywallFeature(this.key);

  /// Used in `/paywall?feature=<key>` and the clip file names.
  final String key;

  String get clipAsset => 'assets/video/paywall_$key.mp4';
  String captionsAsset(String language) => 'assets/video/paywall_${key}_$language.vtt';

  static PaywallFeature fromKey(String? key) =>
      values.firstWhere((f) => f.key == key, orElse: () => PaywallFeature.general);
}

/// Full-screen paywall (`/paywall?feature=…`). Never shown over a workout in progress: during
/// a workout [ProGateWidget] shows [PaywallView] in a bottom sheet instead (FR-030).
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.feature = PaywallFeature.general});
  final PaywallFeature feature;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          PaywallView(feature: feature),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: RoundButton(
                icon: CupertinoIcons.xmark,
                iconSize: 17,
                label: MaterialLocalizations.of(context).closeButtonTooltip,
                onPhoto: true,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ]),
      );
}

/// The newest scored free form check on this device, shown on the form-check paywall in place of
/// the value video (FR-031).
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

/// Paywall content shared by the full screen and the in-workout bottom sheet (T055): the user's
/// own form result or a short value clip for [feature], both store prices (annual selected by
/// default), and — always visible — cancel-anytime text and Restore purchases (FR-031, FR-032).
/// Offline, purchase and restore are disabled with a notice.
class PaywallView extends ConsumerStatefulWidget {
  const PaywallView({super.key, required this.feature, this.inSheet = false});
  final PaywallFeature feature;

  /// In the workout bottom sheet: compact clip and a "Continue workout" action.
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
    final l = AppLocalizations.of(context), c = context.c;
    // Unknown connectivity counts as offline: never start a purchase that cannot complete.
    final online = ref.watch(isOnlineProvider).value ?? false;
    final enabled = online && !_busy;
    final offer = selectedOffer(ref.watch(proOffersProvider).value, annual: _annual);
    final result = widget.feature == PaywallFeature.formCheck ? ref.watch(freeFormResultProvider).value : null;
    final (title, body) = result != null ? (l.paywallFormTitle, l.paywallFormBody) : _copy(l, widget.feature);

    return Column(
        mainAxisSize: widget.inSheet ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (!widget.inSheet && result == null)
                  _ClipHeader(feature: widget.feature, title: title, body: body)
                else ...[
                  if (!widget.inSheet) SizedBox(height: MediaQuery.paddingOf(context).top + 60),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: widget.inSheet ? context.t.headlineSmall : context.t.headlineLarge),
                      ),
                      const SizedBox(height: 8),
                      Text(body, style: context.t.bodyLarge!.copyWith(color: c.text2)),
                      const SizedBox(height: 18),
                      if (result != null)
                        _FormResultCard(check: result.check, exercise: result.exercise)
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
                          child: SizedBox(height: 180, child: PaywallValueVideo(feature: widget.feature)),
                        ),
                    ]),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ProOfferOptions(annual: _annual, onChanged: enabled ? (v) => setState(() => _annual = v) : null),
                    if (!widget.inSheet) ...[
                      const SizedBox(height: 24),
                      ProFeatureList(header: l.paywallAlso),
                      const SizedBox(height: 8),
                      Wrap(alignment: WrapAlignment.center, children: [
                        TextButton(onPressed: () => _open(kTermsUrl), child: Text(l.paywallTerms)),
                        TextButton(onPressed: () => _open(kPrivacyPolicyUrl), child: Text(l.paywallPrivacy)),
                      ]),
                    ],
                  ]),
                ),
              ]),
            ),
          ),
          // Pinned outside the scroll area so they are always visible (FR-031).
          SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!online)
                    Text(l.paywallOffline,
                        textAlign: TextAlign.center, style: context.t.bodyMedium!.copyWith(color: c.text)),
                  if (_message != null)
                    Text(_message!, style: context.t.bodyMedium!.copyWith(color: c.bad), textAlign: TextAlign.center),
                  if (offer != null) ...[
                    const SizedBox(height: 6),
                    ElevatedButton(onPressed: enabled ? () => _purchase(offer) : null, child: Text(l.paywallTrialCta)),
                  ],
                  const SizedBox(height: 6),
                  Text(offerTerms(l, offer), textAlign: TextAlign.center, style: context.t.bodySmall),
                  TextButton(onPressed: enabled ? _restore : null, child: Text(l.paywallRestore)),
                  if (widget.inSheet)
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.paywallContinueWorkout)),
                ]),
              )),
        ]);
  }

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  static (String, String) _copy(AppLocalizations l, PaywallFeature f) => switch (f) {
        PaywallFeature.formCheck => (l.paywallFormTitle, l.paywallFeatureFormCheck),
        PaywallFeature.coach => (l.paywallCoachTitle, l.paywallFeatureCoach),
        PaywallFeature.adaptivePlan => (l.paywallAdaptTitle, l.paywallFeatureAdaptivePlan),
        PaywallFeature.general => (l.paywallGeneralTitle, l.paywallFeatureGeneral),
      };
}

/// The value clip at full width with the title below the person, on the clip's own fade.
class _ClipHeader extends StatelessWidget {
  const _ClipHeader({required this.feature, required this.title, required this.body});
  final PaywallFeature feature;
  final String title, body;

  @override
  Widget build(BuildContext context) => LightStatusBar(
        child: Theme(
          data: AppTheme.hero,
          child: Builder(
            builder: (context) => ColoredBox(
              color: const Color(0xFF0D0B0A),
              child: Stack(children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 390,
                  child: Stack(fit: StackFit.expand, children: [
                    PaywallValueVideo(feature: feature),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.6, 1],
                          colors: [Color(0x000D0B0A), Color(0xFF0D0B0A)],
                        ),
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 335, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Semantics(header: true, child: Text(title, style: context.t.displaySmall)),
                      const SizedBox(height: 8),
                      Text(body, style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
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
                decoration: BoxDecoration(
                    color: flagged.contains(i) ? c.warm : c.body[2], borderRadius: BorderRadius.circular(5)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// The bundled value clip for a feature (≤ 15 s, muted, looping). Its caption is read out by the
/// screen reader; on screen the title and text beside it already say the same.
class PaywallValueVideo extends StatefulWidget {
  const PaywallValueVideo({super.key, required this.feature});
  final PaywallFeature feature;

  @override
  State<PaywallValueVideo> createState() => _PaywallValueVideoState();
}

class _PaywallValueVideoState extends State<PaywallValueVideo> {
  String _caption = '';

  @override
  Widget build(BuildContext context) => Semantics(
      image: true,
      label: _caption,
      child: BundledClip(
        asset: widget.feature.clipAsset,
        alignment: Alignment.topCenter, // portrait clip in a wider frame: the head always stays in
        captionsAsset: widget.feature.captionsAsset,
        onCaption: (text) {
          if (text.isNotEmpty && mounted) setState(() => _caption = text);
        },
        placeholder: ColoredBox(
          color: context.c.fill,
          child: Center(child: Icon(CupertinoIcons.play_rectangle, size: 44, color: context.c.text2)),
        ),
      ));
}
