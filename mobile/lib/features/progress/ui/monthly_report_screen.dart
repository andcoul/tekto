import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../../workout/domain/workout_providers.dart';
import '../domain/monthly_report.dart';
import '../domain/progress_providers.dart';
import 'monthly_report_pdf.dart';
import 'progress_screen.dart';

/// A report in the reader's language and unit; the screen and the PDF show the same words.
class ReportText {
  ReportText(
      {required this.r,
      required this.l,
      required this.lang,
      required this.unit,
      required this.names,
      required this.now});
  final MonthlyReport r;
  final AppLocalizations l;
  final String lang, unit;
  final Map<String, (String, String)> names;
  final DateTime now;

  String get unitLabel => unit == 'lb' ? l.unitLb : l.unitKg;
  String get month => _cap(monthName(r.month, lang, now));
  String get nextMonth => DateFormat.MMMM(lang).format(DateTime(r.month.year, r.month.month + 1));

  String get intro => [
        if (r.planned case final p?) l.reportIntroPlanned(r.finished, p) else l.reportIntro(r.finished),
        l.reportLiftsUp(r.liftsUp),
      ].where((s) => s.isNotEmpty).join(' ');

  String lift(String slug) => switch (names[slug]) {
        final n? => lang == 'fr' ? n.$2 : n.$1,
        null => slug.replaceAll('-', ' '),
      };
  String group(String g) => muscleGroupLabel(g, lang);
  String _kg(double kg) => formatWeight((kgToUnit(kg, unit) * 2).round() / 2);
  String fromTo(LiftChange c) => l.reportFromTo(_kg(c.fromKg), _kg(c.toKg), unitLabel);
  String change(LiftChange c) =>
      switch (c.percent) { 0 => l.reportLevel, > 0 => '+${c.percent}%', _ => '−${-c.percent}%' };

  (String, String) advice(Advice a) => switch (a.kind) {
        AdviceKind.addSets => (l.reportAddSets(group(a.subject!)), l.reportAddSetsBody),
        AdviceKind.keepClimbing => (l.reportKeepUp(lift(a.subject!)), l.reportKeepUpBody),
        AdviceKind.holdWeight => (l.reportHold(lift(a.subject!)), l.reportHoldBody),
        AdviceKind.showUp => (l.reportShowUp, l.reportShowUpBody),
      };

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Monthly report (FR-059, Pro): sessions, strength, muscle balance, what changes next.
class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  ConsumerState<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  DateTime? _month;
  bool _saving = false;

  Future<void> _savePdf(ReportText t) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final bytes = await buildReportPdf(t);
      final m = t.r.month;
      await Printing.sharePdf(bytes: bytes, filename: 'tekto-${m.year}-${m.month.toString().padLeft(2, '0')}.pdf');
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.l.reportPdfFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider)();
    // Opened from a link without Pro: the offer, not a locked page.
    final entitlement = ref.watch(entitlementProvider).value;
    if (entitlement != null && !entitlement.isPro) return const PaywallScreen(feature: PaywallFeature.general);

    final months = ref.watch(reportMonthsProvider).value;
    final month = _month ?? months?.firstOrNull;
    final report = month == null ? null : ref.watch(monthlyReportProvider(month));
    final r = report?.value;
    final text = r == null
        ? null
        : ReportText(
            r: r,
            l: l,
            lang: lang,
            unit: ref.watch(userPrefsProvider).value?.unit ?? 'kg',
            names: ref.watch(progressDataProvider).value?.exerciseNames ?? const {},
            now: now,
          );

    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/progress'), actions: [
        if (text != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: RoundButton(
                icon: CupertinoIcons.share, label: l.reportPdf, onPressed: _saving ? null : () => _savePdf(text)),
          ),
      ]),
      body: months != null && months.isEmpty
          ? EmptyState(icon: CupertinoIcons.doc_text, title: l.reportKicker, text: l.reportNone)
          : report?.hasError ?? false
              ? EmptyState(icon: CupertinoIcons.exclamationmark_circle, title: l.reportKicker, text: l.commonLoadError)
              : text == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
                      Text(l.reportKicker, style: context.t.bodyMedium),
                      Semantics(header: true, child: Text(text.month, style: AppText.hero(54, color: context.c.text))),
                      const SizedBox(height: 12),
                      Text(text.intro, style: context.t.bodyLarge),
                      _Part(title: l.reportStrength, subtitle: l.reportStrengthSub, children: [
                        if (r!.lifts.isEmpty)
                          Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(l.reportStrengthNone, style: context.t.bodyMedium)),
                        for (final c in r.lifts.take(8))
                          LineRow(
                            title: text.lift(c.slug),
                            subtitle: text.fromTo(c),
                            trailing: Text(text.change(c),
                                style: AppText.number(22, color: c.up ? context.c.good : context.c.text2)),
                          ),
                      ]),
                      if (r.muscles.isNotEmpty)
                        _Part(
                          title: l.reportBalance,
                          subtitle: l.reportBalanceSub(r.targetMin, r.targetMax),
                          children: [
                            const SizedBox(height: 10),
                            for (final m in r.muscles) _RangeRow(m: m, name: text.group(m.group), r: r),
                            if (r.muscles.where((m) => m.under).lastOrNull case final low?) ...[
                              const SizedBox(height: 12),
                              Text(l.reportUnder(text.group(low.group)), style: context.t.titleMedium),
                              Text(l.reportUnderBody(low.setsPerWeek.round(), r.targetMin),
                                  style: context.t.bodyMedium),
                            ],
                          ],
                        ),
                      if (r.advice.isNotEmpty)
                        _Part(title: l.reportNext(text.nextMonth), children: [
                          for (final a in r.advice.map(text.advice)) LineRow(title: a.$1, subtitle: a.$2, strong: true),
                        ]),
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        key: const ValueKey('report-pdf'),
                        onPressed: _saving ? null : () => _savePdf(text),
                        icon: const Icon(CupertinoIcons.arrow_down_doc, size: 20),
                        label: Text(l.reportPdf),
                      ),
                      const SizedBox(height: 12),
                      Text(l.reportNote, style: context.t.bodySmall),
                      if (months!.length > 1) ...[
                        const SizedBox(height: 28),
                        TekGroup(header: l.reportOther, children: [
                          for (final m in months.where((m) => m != month).take(12))
                            TekRow(
                              title: ReportText._cap(monthName(m, lang, now)),
                              onTap: () => setState(() => _month = m),
                            ),
                        ]),
                      ],
                    ]),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({required this.title, this.subtitle, required this.children});
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(title, style: context.t.headlineSmall)),
          if (subtitle != null) Text(subtitle!, style: context.t.bodyMedium),
          ...children,
        ]),
      );
}

/// The average on a scale whose band is the target.
class _RangeRow extends StatelessWidget {
  const _RangeRow({required this.m, required this.name, required this.r});
  final MuscleWork m;
  final String name;
  final MonthlyReport r;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final sets = m.setsPerWeek.round();
    final most = r.muscles.fold(r.targetMax * 1.15, (a, b) => math.max(a, b.setsPerWeek));
    return Semantics(
      label: '$name: ${AppLocalizations.of(context).progressSets(sets)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(flex: 4, child: Text(name, style: context.t.bodyMedium!.copyWith(color: c.text))),
          Expanded(
            flex: 6,
            child: SizedBox(
              height: 16,
              child: LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth;
                double x(num v) => w * v / most;
                return Stack(children: [
                  Positioned(left: 0, right: 0, top: 4, height: 8, child: _bar(c.fill)),
                  Positioned(
                      left: x(r.targetMin),
                      width: x(r.targetMax - r.targetMin),
                      top: 4,
                      height: 8,
                      child: _bar(c.steel2)),
                  Positioned(
                    left: (x(m.setsPerWeek) - 6).clamp(0, w - 12).toDouble(),
                    top: 0,
                    child: Container(
                      width: 12,
                      height: 16,
                      decoration: BoxDecoration(
                          color: m.under ? c.warm : c.text,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: c.bg, width: 2)),
                    ),
                  ),
                ]);
              }),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text('$sets',
                textAlign: TextAlign.end,
                style: (m.under ? context.t.titleMedium! : context.t.bodyMedium!)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ]),
      ),
    );
  }

  Widget _bar(Color color) =>
      DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)));
}
