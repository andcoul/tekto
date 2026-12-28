import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../../workout/domain/workout_providers.dart';
import '../data/progress_repository.dart';
import '../domain/progress_providers.dart';
import 'body_weight_sheet.dart';

String weightText(double kg, String unit) => '${formatWeight(kgToUnit(kg, unit))} $unit';

/// "December" or "décembre", with the year when it is not this one.
String monthName(DateTime month, String lang, DateTime now) =>
    (month.year == now.year ? DateFormat.MMMM(lang) : DateFormat.yMMMM(lang)).format(month);

/// Progress tab (FR-048, FR-039–FR-041, FR-059): the main lift first, then the monthly report,
/// weekly sets, records and the rest. Reads only the device DB, so it works offline.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(progressDataProvider);
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    return Scaffold(
      body: SafeArea(
        child: switch (data) {
          AsyncData(value: final p?) => _Body(p: p, unit: unit),
          AsyncError() =>
            EmptyState(icon: CupertinoIcons.exclamationmark_circle, title: l.progressTitle, text: l.commonLoadError),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.p, required this.unit});
  final ProgressData p;
  final String unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fr = lang == 'fr';
    final isPro = !p.limited;
    final now = ref.watch(clockProvider)();
    final months = ref.watch(reportMonthsProvider).value ?? const <DateTime>[];
    final records = [...p.records]..sort((a, b) => b.achievedAt.compareTo(a.achievedAt));
    final date = DateFormat.yMMMd(lang);

    return ListView(padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.paddingOf(context).bottom + 24), children: [
      Semantics(header: true, child: Text(l.progressTitle, style: context.t.headlineLarge)),
      const SizedBox(height: 16),
      if (p.e1rmTrend.isEmpty)
        Panel(
          child: EmptyState(icon: CupertinoIcons.chart_bar, title: l.progressEmptyTitle, text: l.progressEmptyBody),
        )
      else
        LiftCard(p: p, unit: unit),
      const SizedBox(height: 16),
      Panel(
        key: const ValueKey('report-row'),
        onTap: months.isEmpty
            ? null
            : () => isPro ? context.push('/progress/report') : showProPaywall(context, ref, PaywallFeature.general),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(months.isEmpty ? l.reportKicker : _capital(l.reportRow(monthName(months.first, lang, now))),
                  style: context.t.headlineSmall),
              const SizedBox(height: 2),
              Text(months.isEmpty ? l.reportNone : (isPro ? l.reportRowSub : l.reportRowPro),
                  style: context.t.bodyMedium),
            ]),
          ),
          if (months.isNotEmpty)
            Icon(isPro ? CupertinoIcons.chevron_right : CupertinoIcons.lock, size: 16, color: context.c.text2),
        ]),
      ),
      if (p.weeklySets.lastOrNull case final week?) ...[
        const SizedBox(height: 24),
        _WeeklySets(week: week, now: now),
      ],
      if (p.balance case final b?) ...[
        const SizedBox(height: 16),
        TekGroup(children: [TekRow(title: l.progressBalanceTitle, value: l.progressBalance(b.pushSets, b.pullSets))]),
      ],
      if (records.isNotEmpty) ...[
        const SizedBox(height: 24),
        TekGroup(header: l.progressRecordsTitle, children: [
          for (final r in records.take(3)) recordRow(l, r, unit, fr: fr, date: date),
          if (records.length > 3)
            TekRow(
                title: l.progressAllRecords,
                value: '${records.length}',
                onTap: () => context.push('/progress/records')),
        ]),
      ],
      const SizedBox(height: 24),
      TekGroup(header: l.progressMoreTitle, children: [
        TekRow(
          icon: CupertinoIcons.heart,
          title: l.progressRecovery,
          value: isPro ? null : 'Pro',
          onTap: () => isPro ? context.push('/recovery') : showProPaywall(context, ref, PaywallFeature.general),
        ),
        TekRow(
          key: const ValueKey('history-row'),
          icon: CupertinoIcons.clock,
          title: l.progressHistory,
          value: '${p.history.length}',
          onTap: () => context.push('/progress/history'),
        ),
        TekRow(
          key: const ValueKey('weight-row'),
          icon: CupertinoIcons.person_crop_circle,
          title: l.progressBodyWeight,
          value: p.bodyWeight.isEmpty ? null : weightText(p.bodyWeight.last.weightKg, unit),
          onTap: () => showBodyWeightSheet(context, ref),
        ),
      ]),
      if (p.limited) ...[
        const SizedBox(height: 16),
        Panel(
          child: Row(children: [
            Expanded(child: Text(l.progressProCard, style: context.t.bodyMedium)),
            TextButton(onPressed: () => context.push('/paywall'), child: Text(l.progressProCardAction)),
          ]),
        ),
      ],
    ]);
  }
}

String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

TekRow recordRow(AppLocalizations l, RecordEntry r, String unit, {required bool fr, required DateFormat date}) =>
    TekRow(
      photo: r.exerciseSlug,
      title: fr ? r.exerciseNameFr : r.exerciseNameEn,
      subtitle: l.progressRecordSub(date.format(r.achievedAt), weightText(r.bestE1rmKg, unit)),
      value: '${weightText(r.bestWeightKg, unit)} × ${r.bestReps}',
    );

/// The estimated max of one lift over time, with the choice of lift.
class LiftCard extends StatefulWidget {
  const LiftCard({super.key, required this.p, required this.unit});
  final ProgressData p;
  final String unit;

  @override
  State<LiftCard> createState() => _LiftCardState();
}

class _LiftCardState extends State<LiftCard> {
  String? _slug;

  /// The lift with the longest history first.
  List<String> get _lifts => widget.p.e1rmTrend.keys.toList()
    ..sort((a, b) {
      final by = widget.p.e1rmTrend[b]!.length.compareTo(widget.p.e1rmTrend[a]!.length);
      return by != 0 ? by : widget.p.e1rmTrend[b]!.last.e1rmKg.compareTo(widget.p.e1rmTrend[a]!.last.e1rmKg);
    });

  String _name(BuildContext context, String slug) => switch (widget.p.exerciseNames[slug]) {
        final n? => Localizations.localeOf(context).languageCode == 'fr' ? n.$2 : n.$1,
        null => slug.replaceAll('-', ' '),
      };

  Future<void> _choose() async {
    final slug = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SheetFrame(
        height: 0.7,
        title: AppLocalizations.of(context).progressChangeLift,
        child: ListView(children: [
          TekGroup(inset: 84, children: [
            for (final s in _lifts)
              TekRow(
                photo: s,
                title: _name(context, s),
                value: weightText(widget.p.e1rmTrend[s]!.last.e1rmKg, widget.unit),
                chevron: false,
                onTap: () => Navigator.pop(context, s),
              ),
          ]),
        ]),
      ),
    );
    if (slug != null && mounted) setState(() => _slug = slug);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), unit = widget.unit;
    final lang = Localizations.localeOf(context).languageCode;
    final slug = widget.p.e1rmTrend.containsKey(_slug) ? _slug! : _lifts.first;
    final points = widget.p.e1rmTrend[slug]!;
    final values = [for (final e in points) kgToUnit(e.e1rmKg, unit)];
    final first = points.first.day;
    final weeks = math.max(1, (points.last.day.difference(first).inDays / 7).round());
    final diff = (values.last - values.first).round();
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    final trend = points.length < 2
        ? l.progressOnePoint
        : diff > 0
            ? l.progressUp(diff, label, weeks)
            : diff < 0
                ? l.progressDown(-diff, label, weeks)
                : l.progressLevel(weeks);
    final low = values.reduce(math.min), high = values.reduce(math.max);
    final pad = math.max(2.0, (high - low) * 0.15);
    final day = DateFormat.MMMd(lang);

    return HeroCard(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      child: Builder(builder: (context) {
        final c = context.c;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l.progressLiftMax(_name(context, slug)), style: context.t.bodyLarge)),
            if (_lifts.length > 1) TextButton(onPressed: _choose, child: Text(l.progressChangeLift)),
          ]),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${values.last.round()} $label', style: AppText.hero(68, color: c.text)),
          ),
          const SizedBox(height: 4),
          Text(trend, style: context.t.titleMedium),
          if (points.length > 1) ...[
            const SizedBox(height: 16),
            Semantics(
              label: l.progressChartLabel(values.first.round(), values.last.round(), label),
              excludeSemantics: true,
              child: SizedBox(
                height: 110,
                child: LineChart(LineChartData(
                  minX: 0,
                  maxX: math.max(1, points.last.day.difference(first).inDays).toDouble(),
                  minY: low - pad,
                  maxY: high + pad,
                  borderData: FlBorderData(show: false),
                  lineTouchData: const LineTouchData(enabled: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: (high - low + 2 * pad) / 3,
                    getDrawingHorizontalLine: (_) => FlLine(color: c.sep, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: const AxisTitles(),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 38,
                        interval: (high - low + 2 * pad) / 3,
                        // The ends of the axis sit too close to the grid lines' own numbers.
                        getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                            ? const SizedBox()
                            : Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child:
                                    Text('${v.round()}', style: context.t.bodySmall, textScaler: TextScaler.noScaling),
                              ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < points.length; i++)
                          FlSpot(points[i].day.difference(first).inDays.toDouble(), values[i]),
                      ],
                      color: c.tint,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        checkToShowDot: (spot, bar) => spot == bar.spots.last,
                        getDotPainter: (_, __, ___, ____) =>
                            FlDotCirclePainter(radius: 6, color: c.tint, strokeWidth: 0, strokeColor: c.tint),
                      ),
                    ),
                  ],
                )),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 38),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
                  Text(day.format(first), style: context.t.bodySmall),
                  Text(day.format(points.last.day), style: context.t.bodySmall),
                ]),
              ),
            ),
          ],
        ]);
      }),
    );
  }
}

/// Sets per muscle group of the newest trained week, as bars.
class _WeeklySets extends StatelessWidget {
  const _WeeklySets({required this.week, required this.now});
  final WeekVolume week;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final lang = Localizations.localeOf(context).languageCode;
    final groups = <String, int>{};
    for (final MapEntry(key: m, value: n) in week.setsByMuscle.entries) {
      final g = muscleGroupOf(m) ?? m;
      groups[g] = (groups[g] ?? 0) + n;
    }
    final rows = groups.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final most = math.max(1, rows.isEmpty ? 1 : rows.first.value);
    final current = !now.isBefore(week.weekStart) && now.difference(week.weekStart).inDays < 7;
    return TekGroup(
      header: current ? l.progressSetsWeek : l.progressSetsWeekOf(DateFormat.MMMd(lang).format(week.weekStart)),
      children: [
        for (final r in rows)
          Semantics(
            label: '${muscleGroupLabel(r.key, lang)}: ${l.progressSets(r.value)}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(children: [
                Expanded(
                    flex: 4,
                    child: Text(muscleGroupLabel(r.key, lang), style: context.t.bodyMedium!.copyWith(color: c.text))),
                Expanded(
                  flex: 6,
                  child: LinearProgressIndicator(
                    value: r.value / most,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: c.steel,
                    backgroundColor: c.fill,
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text('${r.value}',
                      textAlign: TextAlign.end,
                      style: context.t.titleMedium!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}

/// Every record, newest first.
class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final records = [...?ref.watch(progressDataProvider).value?.records]
      ..sort((a, b) => b.achievedAt.compareTo(a.achievedAt));
    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/progress'), title: Text(l.progressRecordsTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        TekGroup(inset: 84, children: [
          for (final r in records) recordRow(l, r, unit, fr: lang == 'fr', date: DateFormat.yMMMd(lang)),
        ]),
      ]),
    );
  }
}

/// Finished workouts by week (FR-039). Free accounts see four weeks (FR-040).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final p = ref.watch(progressDataProvider).value;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final now = ref.watch(clockProvider)();
    DateTime monday(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));
    final weeks = <DateTime, List<HistoryEntry>>{};
    for (final h in p?.history ?? const <HistoryEntry>[]) {
      (weeks[monday(h.finishedAt)] ??= []).add(h);
    }
    final thisWeek = monday(now), lastWeek = DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 7);
    final date = DateFormat.MMMEd(lang);

    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/progress'), title: Text(l.progressHistory)),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : p.history.isEmpty
              ? EmptyState(icon: CupertinoIcons.clock, title: l.progressNoHistory, text: l.progressEmptyBody)
              : ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  for (final MapEntry(key: w, value: items) in weeks.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: TekGroup(
                        inset: 84,
                        header: w == thisWeek
                            ? l.historyThisWeek
                            : w == lastWeek
                                ? l.historyLastWeek
                                : l.historyWeekOf(DateFormat.MMMd(lang).format(w)),
                        children: [
                          for (final h in items)
                            TekRow(
                              photo: h.photoSlug,
                              title: lang == 'fr' ? h.sessionNameFr : h.sessionNameEn,
                              subtitle: [date.format(h.finishedAt), if (h.minutes case final m?) '$m min'].join(', '),
                              value: h.totalVolumeKg > 0
                                  ? '${NumberFormat.decimalPattern(lang).format(kgToUnit(h.totalVolumeKg, unit).round())} $unit'
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  if (p.limited) Text(l.progressHistoryLimit, style: context.t.bodySmall),
                ]),
    );
  }
}
