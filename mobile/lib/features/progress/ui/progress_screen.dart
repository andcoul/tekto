import 'dart:math' as math;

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
import '../domain/lift_goal.dart';
import '../domain/progress_providers.dart';
import 'body_weight_sheet.dart';
import '../../../shared/utils/names.dart';

String weightText(double kg, String unit) => '${formatWeight(kgToUnit(kg, unit))} $unit';

/// "December" or "décembre", with the year when it is not this one.
String monthName(DateTime month, String lang, DateTime now) =>
    (month.year == now.year ? DateFormat.MMMM(lang) : DateFormat.yMMMM(lang)).format(month);

/// Progress tab (FR-048, FR-039–FR-041, FR-059): the estimated max of one lift and its line, the
/// workouts of each week as plates and the newest record; then the next goal, the monthly report, the
/// muscles trained and the rest. Reads only the device DB, so it works offline.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? _slug;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(progressDataProvider);
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final p = data.value;
    final lifts = p == null ? const <String>[] : liftsByHistory(p);
    final slug = lifts.contains(_slug) ? _slug! : lifts.firstOrNull;
    return LookPage(
      title: l.progressTitle,
      slashes: false,
      below: lifts.length < 2
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 14),
              child: FilterRow(gap: 2, children: [
                for (final s in lifts)
                  TekChip(
                    key: ValueKey('lift-$s'),
                    label: _liftName(context, p!, s),
                    selected: s == slug,
                    onTap: () => setState(() => _slug = s),
                  ),
              ]),
            ),
      body: switch (data) {
        AsyncData(value: final p?) => _Body(p: p, unit: unit, slug: slug),
        AsyncError() =>
          EmptyState(icon: TekIcons.exclamationmarkCircle, title: l.progressTitle, text: l.commonLoadError),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// The lifts with an estimated max: the longest history first.
List<String> liftsByHistory(ProgressData p) => p.e1rmTrend.keys.toList()
  ..sort((a, b) {
    final by = p.e1rmTrend[b]!.length.compareTo(p.e1rmTrend[a]!.length);
    return by != 0 ? by : p.e1rmTrend[b]!.last.e1rmKg.compareTo(p.e1rmTrend[a]!.last.e1rmKg);
  });

String _liftName(BuildContext context, ProgressData p, String slug) => switch (p.exerciseNames[slug]) {
      final n? => Localizations.localeOf(context).languageCode == 'fr' ? n.$2 : n.$1,
      null => slug.replaceAll('-', ' '),
    };

class _Body extends ConsumerWidget {
  const _Body({required this.p, required this.unit, required this.slug});
  final ProgressData p;
  final String unit;
  final String? slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final isPro = !p.limited;
    final now = ref.watch(clockProvider)();
    final months = ref.watch(reportMonthsProvider).value ?? const <DateTime>[];
    final records = [...p.records]..sort((a, b) => b.achievedAt.compareTo(a.achievedAt));
    Widget inset(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child);

    return ListView(padding: EdgeInsets.fromLTRB(0, 18, 0, MediaQuery.paddingOf(context).bottom + 24), children: [
      if (slug == null)
        inset(EmptyState(icon: TekIcons.chartBar, title: l.progressEmptyTitle, text: l.progressEmptyBody))
      else
        LiftMax(p: p, unit: unit, slug: slug!),
      if (p.history.isNotEmpty) ...[
        const SizedBox(height: 20),
        inset(WeekPlates(
          weeks: weekTotals(p.history, now, p.limited ? 4 : 8),
          goal: ref.watch(weeklyGoalProvider).value ?? 0,
          unit: unit,
        )),
      ],
      if (records.isNotEmpty) ...[
        const SizedBox(height: 20),
        inset(_NewestRecord(records.first, unit: unit, now: now)),
      ],
      if (slug != null) ...[
        const SizedBox(height: 28),
        inset(_Goal(p: p, unit: unit, slug: slug!)),
      ],
      if (months.isNotEmpty) ...[
        const SizedBox(height: 28),
        inset(TekGroup(header: l.reportKicker, children: [
          TekRow(
            key: const ValueKey('report-row'),
            title: _capital(l.reportRow(monthName(months.first, lang, now))),
            subtitle: isPro ? l.reportRowSub : l.reportRowPro,
            trailing: isPro ? null : LookGlyph(LookIcons.lock, color: context.c.text2),
            onTap: () =>
                isPro ? context.push('/progress/report') : showProPaywall(context, ref, PaywallFeature.general),
          ),
        ])),
      ],
      if (p.weeklySets.lastOrNull != null || p.balance != null) ...[
        const SizedBox(height: 28),
        inset(_Muscles(week: p.weeklySets.lastOrNull, balance: p.balance, now: now)),
      ],
      const SizedBox(height: 28),
      inset(TekGroup(header: l.progressMoreTitle, children: [
        TekRow(
          title: l.progressRecovery,
          value: isPro ? null : 'Pro',
          onTap: () => isPro ? context.push('/recovery') : showProPaywall(context, ref, PaywallFeature.general),
        ),
        TekRow(
          key: const ValueKey('history-row'),
          title: l.progressHistory,
          value: '${p.history.length}',
          onTap: () => context.push('/progress/history'),
        ),
        TekRow(
          key: const ValueKey('weight-row'),
          title: l.progressBodyWeight,
          value: p.bodyWeight.isEmpty ? null : weightText(p.bodyWeight.last.weightKg, unit),
          onTap: () => showBodyWeightSheet(context, ref),
        ),
        if (months.isEmpty) TekRow(key: const ValueKey('report-row'), title: l.reportKicker, subtitle: l.reportNone),
      ])),
      if (p.limited) ...[
        const SizedBox(height: 16),
        inset(Panel(
          child: Row(children: [
            Expanded(child: Text(l.progressProCard, style: context.t.bodyMedium)),
            const SizedBox(width: 12),
            TextLink(l.progressProCardAction, onTap: () => context.push('/paywall')),
          ]),
        )),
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

/// The estimated max of one lift: the number, how far it moved, and its line across the screen.
class LiftMax extends StatelessWidget {
  const LiftMax({super.key, required this.p, required this.unit, required this.slug});
  final ProgressData p;
  final String unit, slug;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final points = p.e1rmTrend[slug]!;
    final values = [for (final e in points) kgToUnit(e.e1rmKg, unit)];
    final first = points.first.day, days = points.last.day.difference(first).inDays;
    final weeks = math.max(1, (days / 7).round());
    final diff = (values.last - values.first).round();
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    final trend = points.length < 2
        ? null
        : diff > 0
            ? l.progressUp(diff, label, weeks)
            : diff < 0
                ? l.progressDown(-diff, label, weeks)
                : l.progressLevel(weeks);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.progressEstMax, style: context.t.bodyMedium!.copyWith(fontSize: 15)),
          const SizedBox(height: 3),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text.rich(
              TextSpan(children: [
                TextSpan(text: '${values.last.round()}'),
                TextSpan(text: ' $label', style: AppText.unit(24, color: c.text)),
              ]),
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
              style: AppText.figure(92, color: c.text, height: .88),
            ),
            const SizedBox(width: 12),
            if (trend != null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(trend,
                      textAlign: TextAlign.end,
                      style: context.t.bodyLarge!.copyWith(fontWeight: FontWeight.w700, height: 1.25)),
                ),
              ),
          ]),
        ]),
      ),
      if (points.length > 1) ...[
        const SizedBox(height: 14),
        Semantics(
          label: l.progressChartLabel(values.first.round(), values.last.round(), label),
          image: true,
          child: SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _MaxPainter(
                [
                  for (final (i, e) in points.indexed)
                    // Two sets on one day still need a line to draw.
                    (days == 0 ? i / (points.length - 1) : e.day.difference(first).inDays / days, values[i]),
                ],
                c,
                Theme.of(context).brightness == Brightness.dark ? Palette.bumper : c.text,
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

/// The line of the estimated max from edge to edge, straight between workouts, with a ring on today.
class _MaxPainter extends CustomPainter {
  _MaxPainter(this.points, this.c, this.line);

  /// Where in time (0 to 1) and how much.
  final List<(double, double)> points;
  final TekColors c;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [for (final p in points) p.$2];
    final high = values.reduce(math.max), low = values.reduce(math.min);
    // A lift that hardly moves draws a flat line, not a mountain.
    final span = math.max(high - low, high * .06), end = size.width - 28;
    Offset at((double, double) p) => Offset(p.$1 * end, size.height - 26 - (p.$2 - low) / span * (size.height - 50));
    canvas.drawRect(Rect.fromLTWH(0, size.height - 2, size.width, 2), Paint()..color = c.fill);
    final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (final p in points.skip(1)) {
      path.lineTo(at(p).dx, at(p).dy);
    }
    canvas
      ..drawPath(
          Path.from(path)
            ..lineTo(size.width, at(points.last).dy)
            ..lineTo(size.width, size.height - 1)
            ..lineTo(0, size.height - 1)
            ..close(),
          Paint()..color = c.fill.withValues(alpha: .45))
      ..drawPath(
          path,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.miter
            ..strokeWidth = 5)
      ..drawCircle(at(points.last), 8, Paint()..color = c.bg)
      ..drawCircle(
          at(points.last),
          8,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(_MaxPainter old) => old.c != c || old.line != line || old.points.join() != points.join();
}

/// The workouts of each week as plates in a stack, this week in Chalk. A tap on a week tells what
/// was lifted in it.
class WeekPlates extends StatefulWidget {
  const WeekPlates({super.key, required this.weeks, required this.goal, required this.unit});

  /// Oldest first; the last one is this week.
  final List<WeekTotal> weeks;

  /// Workouts a week in the user's plan; 0 while unknown.
  final int goal;
  final String unit;

  @override
  State<WeekPlates> createState() => _WeekPlatesState();
}

class _WeekPlatesState extends State<WeekPlates> {
  int? _shown;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final weeks = widget.weeks, last = weeks.length - 1;
    final day = DateFormat.MMMd(lang);
    final most = weeks.map((w) => w.workouts).reduce(math.max);
    // Seven and more workouts in a week still fit: the plates get thinner.
    final plate = most <= 5 ? 15.0 : math.max(5.0, (90 - (most - 1) * 3) / most);
    String title(int i) => i == last ? l.progressThisWeek : l.progressWeekOf(day.format(weeks[i].start));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(l.progressWorkouts, note: l.progressOnePlate),
      const SizedBox(height: 12),
      SizedBox(
        height: 92,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (n, week) in weeks.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: n == _shown,
                label: '${title(n)}, ${l.progressWeekMeta(week.workouts, week.minutes)}',
                excludeSemantics: true,
                onTap: () => setState(() => _shown = _shown == n ? null : n),
                child: GestureDetector(
                  key: ValueKey('week-bar-$n'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _shown = _shown == n ? null : n),
                  child: Padding(
                    padding: EdgeInsets.only(left: n == 0 ? 0 : 4.5, right: n == last ? 0 : 4.5),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      // An empty week keeps its place on the floor.
                      if (week.workouts == 0) Container(height: 3, color: c.fill),
                      for (var i = 0; i < week.workouts; i++)
                        Container(
                          height: plate,
                          margin: EdgeInsets.only(top: i == 0 ? 0 : 3),
                          color: n == last || n == _shown ? c.text : c.track,
                        ),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
        Text(l.progressWeeksAgo(last), style: t.bodySmall!.copyWith(fontSize: 13)),
        Text(l.progressThisWeek,
            style: t.bodySmall!.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: c.text)),
      ]),
      if (_shown case final i? when i <= last) ...[
        const SizedBox(height: 12),
        _week(context, l, lang, i, i == last ? null : title(i)),
      ],
    ]);
  }

  /// What was done in week [i], against the week before.
  Widget _week(BuildContext context, AppLocalizations l, String lang, int i, String? title) {
    final t = context.t;
    final weeks = widget.weeks, w = weeks[i], last = weeks.length - 1;
    final number = NumberFormat.decimalPattern(lang);
    // Someone who trains without weights compares time instead of kilos.
    final lifts = weeks.any((w) => w.kg > 0);
    int value(WeekTotal w) => lifts ? kgToUnit(w.kg, widget.unit).round() : w.minutes;
    final unit = !lifts ? 'min' : (widget.unit == 'lb' ? l.unitLb : l.unitKg);
    String amount(int n) => '${number.format(n)} $unit';
    final before = i == 0 ? 0 : value(weeks[i - 1]), diff = value(w) - before;
    final compare = before == 0
        ? null
        : diff == 0
            ? l.progressSameAs
            : diff > 0
                ? l.progressMoreThan(amount(diff))
                : i == last
                    ? l.progressToMatch(amount(-diff))
                    : l.progressLessThan(amount(-diff));
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) Text(title, style: t.titleMedium),
            Text(l.progressWeekMeta(w.workouts, w.minutes), style: t.bodyMedium),
            if (widget.goal > 0 && i == last) Text(l.progressWeekGoal(w.workouts, widget.goal), style: t.bodyMedium),
            if (compare != null) Text(compare, style: t.bodyMedium),
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(amount(value(w)), style: AppText.number(21, color: context.c.text)),
          Text(lifts ? l.progressTotalLifted : l.progressTimeTrained, style: t.bodySmall),
        ]),
      ]),
    );
  }
}

/// The newest record on one row, with the way to all of them.
class _NewestRecord extends StatelessWidget {
  const _NewestRecord(this.r, {required this.unit, required this.now});
  final RecordEntry r;
  final String unit;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), lang = Localizations.localeOf(context).languageCode;
    final name = lang == 'fr' ? r.exerciseNameFr : r.exerciseNameEn;
    final age = DateUtils.dateOnly(now).difference(DateUtils.dateOnly(r.achievedAt)).inDays;
    final day = age < 7 ? DateFormat.EEEE(lang).format(r.achievedAt) : DateFormat.MMMd(lang).format(r.achievedAt);
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    final link = TextLink(l.progressAllRecords, onTap: () => context.push('/progress/records'));
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        const RecordPlate(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(age <= 14 ? l.progressNewRecord(name) : l.progressLastRecord(name),
                style: context.t.titleMedium!.copyWith(fontSize: 17, height: 1.2, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(l.progressRecordFor(_capital(day), weightText(r.bestWeightKg, unit), r.bestReps),
                style: context.t.bodyMedium),
            if (large) link,
          ]),
        ),
        if (!large) ...[const SizedBox(width: 12), link],
      ]),
    );
  }
}

/// The next round number for the lift, the set that reaches it, and what the estimated max means in
/// the gym: the heaviest weight for common numbers of reps.
class _Goal extends StatelessWidget {
  const _Goal({required this.p, required this.unit, required this.slug});
  final ProgressData p;
  final String unit, slug;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), t = context.t, c = context.c;
    final lang = Localizations.localeOf(context).languageCode;
    final point = p.e1rmTrend[slug]!.last;
    final lb = unit == 'lb', label = lb ? l.unitLb : l.unitKg;
    final value = kgToUnit(point.e1rmKg, unit), max = value.round();
    final (:goal, :from) = nextGoal(max, lb: lb);
    final reach = setForGoal(goal, lb: lb);
    final body = p.bodyWeight.lastOrNull?.weightKg;
    final number = NumberFormat('#,##0.#', lang);
    final sets = [
      for (final reps in const [5, 8, 10, 12]) (reps, number.format(topWeight(value, reps, lb: lb)))
    ];
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(l.progressGoalHead, note: l.progressGoalLeft(goal - max, label)),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '$goal'),
              TextSpan(text: ' $label', style: AppText.unit(18, color: c.text)),
            ]),
            style: AppText.figure(48, color: c.text),
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(child: ProgressLine((max - from) / (goal - from), height: 10)),
          const SizedBox(height: 10),
          Text(l.progressGoalHow(reach.reps, '${number.format(reach.weight)} $label'),
              style: t.bodyLarge!.copyWith(height: 1.35)),
          if (body != null && body > 0)
            Text(l.progressBodyRatio(number.format(point.e1rmKg / body)), style: t.bodyMedium),
        ]),
      ),
      const SizedBox(height: 28),
      SectionHead(l.progressTopHead),
      const SizedBox(height: 4),
      Text(l.progressTopWeightsSub, style: t.bodyMedium),
      const SizedBox(height: 12),
      // Very large text: one under the other instead of four narrow columns.
      if (large)
        Panel(
          child: Column(children: [
            for (final (i, (reps, weight)) in sets.indexed)
              LineRow(
                  first: i == 0, title: l.progressReps(reps), trailing: Text('$weight $label', style: t.titleLarge)),
          ]),
        )
      else
        Row(children: [
          for (final (i, (reps, weight)) in sets.indexed)
            Expanded(
              child: Container(
                margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                color: c.group,
                child: MergeSemantics(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: weight, style: AppText.figure(34, color: c.text)),
                        TextSpan(text: ' $label', style: AppText.unit(14, color: c.text)),
                      ])),
                    ),
                    const SizedBox(height: 4),
                    Text(l.progressReps(reps), style: t.bodyMedium),
                  ]),
                ),
              ),
            ),
        ]),
    ]);
  }
}

/// The newest trained week: the sets of each muscle group as bars and, for Pro, push and pull.
class _Muscles extends StatelessWidget {
  const _Muscles({required this.week, required this.balance, required this.now});
  final WeekVolume? week;
  final MuscleBalance? balance;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final week = this.week;
    final current = week != null && !now.isBefore(week.weekStart) && now.difference(week.weekStart).inDays < 7;
    final groups = <String, int>{};
    for (final MapEntry(key: m, value: n) in (week?.setsByMuscle ?? const <String, int>{}).entries) {
      final g = muscleGroupOf(m) ?? m;
      groups[g] = (groups[g] ?? 0) + n;
    }
    final rows = groups.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final most = rows.isEmpty ? 1 : math.max(1, rows.first.value);
    final bold = t.labelLarge!.copyWith(fontSize: 15);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHead(l.progressMuscles),
      if (week != null) ...[
        const SizedBox(height: 4),
        Text(current ? l.progressMusclesSub : l.progressMusclesSubWeek(DateFormat.MMMd(lang).format(week.weekStart)),
            style: t.bodyMedium),
      ],
      const SizedBox(height: 12),
      Panel(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, r) in rows.indexed)
            Semantics(
              label: '${muscleGroupLabel(r.key, lang)}: ${l.progressSets(r.value)}',
              excludeSemantics: true,
              child: Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: Row(children: [
                  Expanded(flex: 3, child: Text(muscleGroupLabel(r.key, lang), style: bold)),
                  const SizedBox(width: 10),
                  Expanded(flex: 7, child: EffortBar(value: (r.value / most * 5).ceil().clamp(1, 5))),
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(34),
                    child: Text('${r.value}', textAlign: TextAlign.end, style: AppText.number(16, color: c.text)),
                  ),
                ]),
              ),
            ),
          if (balance case final b?) ...[
            if (rows.isNotEmpty) Divider(height: 33, color: c.sep),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
              Text(l.progressBalanceTitle, style: t.titleMedium),
              Text(l.progressBalance(b.pushSets, b.pullSets), style: t.bodyMedium!.copyWith(fontSize: 15)),
            ]),
            if (b.pushSets + b.pullSets > 0) ...[
              const SizedBox(height: 10),
              ExcludeSemantics(
                child: SizedBox(
                  height: 10,
                  child: Row(children: [
                    for (final (i, (sets, color)) in [(b.pushSets, c.text), (b.pullSets, c.track)].indexed)
                      if (sets > 0)
                        Expanded(
                          flex: sets,
                          child: Container(
                            margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                            decoration: ShapeDecoration(color: color, shape: const SlantBorder(cut: 2.5)),
                          ),
                        ),
                  ]),
                ),
              ),
            ],
          ],
        ]),
      ),
    ]);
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
    return LookPage(
      leading: const TekBack(fallback: '/progress'),
      title: l.progressRecordsTitle,
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 32), children: [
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

    return LookPage(
      leading: const TekBack(fallback: '/progress'),
      title: l.progressHistory,
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : p.history.isEmpty
              ? EmptyState(icon: TekIcons.clock, title: l.progressNoHistory, text: l.progressEmptyBody)
              : ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 32), children: [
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
                              title: splitSessionName(lang == 'fr' ? h.sessionNameFr : h.sessionNameEn).$1,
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
