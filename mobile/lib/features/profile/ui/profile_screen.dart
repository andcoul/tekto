// Profile tab and milestones (FR-053). Everything but friends is read from the device DB.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../onboarding/ui/quiz_steps.dart';
import '../../plan/domain/plan_provider.dart';
import '../../progress/ui/body_weight_sheet.dart';
import '../../recovery/data/local_training_history.dart';
import '../../social/data/social_api.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../workout/domain/workout_providers.dart';
import '../domain/profile_stats.dart';
import 'profile_photo_editor.dart';

class ProfileData {
  const ProfileData({
    required this.name,
    required this.workouts,
    required this.streak,
    required this.perWeek,
    required this.thisWeek,
    required this.weightKg,
    required this.levels,
    required this.badges,
    required this.focus,
    required this.stats,
    this.goal,
    this.trainingDays = const [],
    this.limitations = const [],
  });
  final String name;
  final List<WorkoutDay> workouts;
  final int streak;
  final int perWeek;
  final int thisWeek;
  final double? weightKg;
  final Map<DateTime, int> levels;
  final List<BadgeDef> badges;
  final List<String> focus;
  final BadgeStats stats;
  final String? goal;
  final List<int> trainingDays;
  final List<String> limitations;
}

final profileDataProvider = FutureProvider.autoDispose<ProfileData>((ref) async {
  final userId = ref.watch(currentUserIdProvider) ?? '';
  final h = ref.watch(localTrainingHistoryProvider);
  final now = ref.watch(clockProvider)();
  final user = await h.user(userId);
  final workouts = await h.finishedWorkouts(userId);
  final perWeek = user?.daysPerWeek ?? 3;
  final friends = ref.watch(leaderboardProvider).value?.length ?? 1;
  final weekStart = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
  // Best streak = the longest run ending at any week; computed by replaying "now" at each week end.
  var best = streakWeeks(workouts, perWeek, now);
  for (final w in workouts) {
    final s = streakWeeks(workouts, perWeek, w.finishedAt);
    if (s > best) best = s;
  }
  final stats = BadgeStats(
    workouts: workouts.length,
    bestStreakWeeks: best,
    recordLifts: await h.recordLifts(userId),
    friends: friends - 1,
    totalVolumeKg: workouts.fold(0.0, (s, w) => s + w.volumeKg),
  );
  return ProfileData(
    name: user?.displayName ?? '',
    workouts: workouts,
    streak: streakWeeks(workouts, perWeek, now),
    perWeek: perWeek,
    thisWeek: workouts.where((w) => !w.finishedAt.isBefore(weekStart)).length,
    weightKg: await h.latestBodyWeightKg(userId),
    levels: {...heatmapLevels(workouts, now.year - 1), ...heatmapLevels(workouts, now.year)},
    badges: earnedBadges(stats),
    focus: user == null ? const [] : (jsonDecode(user.focusMuscles) as List).cast<String>(),
    stats: stats,
    goal: user?.goal,
    trainingDays: (jsonDecode(user?.trainingDays ?? '[]') as List).cast<int>(),
    limitations: (jsonDecode(user?.limitations ?? '[]') as List).cast<String>(),
  );
});

String _liftName(AppLocalizations l, String? lift) => switch (lift) {
      'squat' => l.liftSquat,
      'bench_press' => l.liftBenchPress,
      'deadlift' => l.liftDeadlift,
      'overhead_press' => l.liftOverheadPress,
      'row' => l.liftRow,
      _ => l.liftHipThrust,
    };

String badgeLabel(AppLocalizations l, BadgeDef b) => switch (b.kind) {
      BadgeKind.streak => l.badgeStreak(b.threshold.toInt()),
      BadgeKind.workouts => l.badgeWorkouts(b.threshold.toInt()),
      BadgeKind.record => l.badgeRecord(_liftName(l, b.lift).toLowerCase()),
      BadgeKind.friends => b.threshold == 1 ? l.badgeFirstFriend : l.badgeFriends(b.threshold.toInt()),
      BadgeKind.volume => l.badgeVolume((b.threshold / 1000).round()),
    };

/// The badge as a medal: a number and what it counts.
Medal badgeMedal(AppLocalizations l, BadgeDef b, BadgeStats stats, {double size = 96}) {
  final n = b.threshold.toInt();
  return Medal(
    size: size,
    record: b.kind == BadgeKind.record,
    progress: badgeProgress(b, stats),
    value: switch (b.kind) {
      BadgeKind.record => l.milestoneNew,
      BadgeKind.volume => '${n ~/ 1000}',
      _ => '$n',
    },
    label: switch (b.kind) {
      BadgeKind.streak => l.milestoneUnitWeeks(n),
      BadgeKind.workouts => l.milestoneUnitWorkouts(n),
      BadgeKind.friends => l.milestoneUnitFriends(n),
      BadgeKind.volume => l.milestoneUnitTonnes,
      BadgeKind.record => _liftName(l, b.lift).toLowerCase(),
    },
  );
}

/// Profile tab (FR-053): identity, three numbers, the training calendar, milestones, friends, the
/// training answers and help. Reads the device DB, so it works offline.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final data = ref.watch(profileDataProvider).value;
    final entitlement = ref.watch(entitlementProvider).value;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final friends = (ref.watch(leaderboardProvider).value?.length ?? 1) - 1;
    final plan = ref.watch(activePlanProvider).value;
    final now = ref.watch(clockProvider)();
    if (data == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final tier = switch (entitlement) {
      EntitlementState(isTrial: true, periodEndsAt: final end?) =>
        l.profileProTrial(DateFormat.MMMMd(lang).format(end)),
      EntitlementState(isPro: true) => l.profileProActive,
      _ => l.profileFreePlan,
    };
    final show = data.badges.reversed.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.paddingOf(context).bottom + 24), children: [
          Align(
            alignment: Alignment.centerRight,
            child: RoundButton(
                icon: CupertinoIcons.gear, label: l.settingsTitle, onPressed: () => context.push('/settings')),
          ),
          Row(children: [
            EditableAvatar(userId: ref.watch(currentUserIdProvider) ?? '', name: data.name),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(
                    header: true,
                    child: Text(data.name.isEmpty ? l.profileNoName : data.name, style: context.t.headlineMedium)),
                Text(tier, style: context.t.bodyMedium),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          Panel(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Number(data.workouts.length, l.profileStatWorkouts(data.workouts.length)),
              _Number(data.streak, l.profileStatWeeks(data.streak)),
              _Number(data.stats.recordLifts.length, l.profileStatRecords(data.stats.recordLifts.length)),
            ]),
          ),
          const SizedBox(height: 16),
          _Heatmap(levels: data.levels, workouts: data.workouts, now: now, lang: lang),
          const SizedBox(height: 24),
          SectionTitle(
            l.milestonesTitle,
            trailing: TextButton(
              key: const ValueKey('open-milestones'),
              onPressed: () => context.push('/milestones'),
              child: Text(l.profileBadgesCount(data.badges.length, kBadges.length)),
            ),
          ),
          const SizedBox(height: 8),
          if (show.isEmpty)
            Text(l.profileBadgesNone, style: context.t.bodyMedium)
          else
            Row(children: [
              for (final b in show)
                Expanded(child: Center(child: Semantics(label: badgeLabel(l, b), child: badgeMedal(l, b, data.stats)))),
              for (var i = show.length; i < 3; i++) const Spacer(),
            ]),
          const SizedBox(height: 24),
          TekGroup(children: [
            TekRow(
              key: const ValueKey('hub-friends'),
              icon: CupertinoIcons.person_2,
              title: l.friendsTitle,
              value: friends > 0 ? '$friends' : null,
              onTap: () => context.push('/friends'),
            ),
            TekRow(
              icon: CupertinoIcons.calendar,
              title: l.planTitle,
              value: plan == null ? null : l.planWeekOf(plan.currentWeek, plan.weeksTotal),
              onTap: () => context.push('/plan'),
            ),
            TekRow(
              icon: CupertinoIcons.person_crop_circle,
              title: l.progressBodyWeight,
              value: data.weightKg == null ? null : '${formatWeight(kgToUnit(data.weightKg!, unit))} $unit',
              onTap: () async {
                await showBodyWeightSheet(context, ref);
                ref.invalidate(profileDataProvider);
              },
            ),
          ]),
          const SizedBox(height: 24),
          TekGroup(header: l.profileTraining, children: [
            if (data.goal case final g?) TekRow(title: l.profileGoal, value: goalLabel(l, g)),
            TekRow(
              title: l.profileDays,
              value: data.trainingDays.isEmpty
                  ? l.profileDaysCount(data.perWeek)
                  : data.trainingDays.map((d) => weekdayShort(l)[d - 1]).join(', '),
            ),
            TekRow(
                title: l.profileFocus,
                value: data.focus.isEmpty
                    ? l.profileFocusNone
                    : data.focus.map((g) => muscleGroupLabel(g, lang)).join(', ')),
            if (data.limitations.isNotEmpty)
              TekRow(title: l.profileCareful, value: data.limitations.map((t) => limitationLabel(l, t)).join(', ')),
            TekRow(
                key: const ValueKey('edit-training'),
                title: l.profileEditTraining,
                strong: true,
                onTap: () => context.push('/settings/profile')),
          ]),
          const SizedBox(height: 24),
          TekGroup(children: [
            TekRow(
              key: const ValueKey('hub-support'),
              icon: CupertinoIcons.question_circle,
              title: l.supportTitle,
              onTap: () => context.push('/support'),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.n, this.label);
  final int n;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: MergeSemantics(
          child: Column(children: [
            Text('$n', style: AppText.number(30, color: context.c.text)),
            Text(label, textAlign: TextAlign.center, style: context.t.bodyMedium),
          ]),
        ),
      );
}

/// The last 24 weeks, one column a week: a stronger colour means more volume.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.levels, required this.workouts, required this.now, required this.lang});
  final Map<DateTime, int> levels;
  final List<WorkoutDay> workouts;
  final DateTime now;
  final String lang;

  static const _weeks = 24;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final first = DateTime(now.year, now.month, now.day - (now.weekday - 1) - 7 * (_weeks - 1));
    final month = DateFormat.MMMM(lang).format(first);
    final count = workouts.where((w) => !w.finishedAt.isBefore(first)).length;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.profileHeatTitle(month), style: context.t.titleMedium),
        const SizedBox(height: 12),
        Semantics(
          label: l.profileHeatLabel(count, month),
          image: true,
          child: Row(children: [
            for (var w = 0; w < _weeks; w++)
              Expanded(
                child: Column(children: [
                  for (var d = 0; d < 7; d++)
                    AspectRatio(
                      aspectRatio: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(1.2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              color: _color(c, DateTime(first.year, first.month, first.day + w * 7 + d)),
                              borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                    ),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }

  Color _color(TekColors c, DateTime day) {
    if (day.isAfter(now)) return Colors.transparent;
    return switch (levels[day] ?? 0) { 0 => c.fill, 1 => c.heat[0], 2 || 3 => c.heat[1], _ => c.heat[2] };
  }
}

/// All 24 milestones (FR-053): reached ones first, then progress towards the rest.
class MilestonesScreen extends ConsumerWidget {
  const MilestonesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(profileDataProvider).value;
    if (data == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final open = kBadges.where((b) => !data.badges.contains(b)).toList()
      ..sort((a, b) => badgeProgress(b, data.stats).compareTo(badgeProgress(a, data.stats)));
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/profile'), title: Text(l.milestonesTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        Semantics(header: true, child: Text(l.milestonesHead(data.badges.length), style: context.t.headlineLarge)),
        if (open.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(l.milestonesNext(badgeLabel(l, open.first)), style: context.t.bodyMedium),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, box) {
          final columns = large ? 2 : 3;
          return Wrap(runSpacing: 22, children: [
            for (final b in [...data.badges.reversed, ...open])
              SizedBox(
                key: ValueKey('milestone-${b.id}'),
                width: box.maxWidth / columns,
                child: MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(children: [
                      ExcludeSemantics(child: badgeMedal(l, b, data.stats)),
                      const SizedBox(height: 8),
                      Text(badgeLabel(l, b),
                          textAlign: TextAlign.center, style: context.t.bodyMedium!.copyWith(color: context.c.text)),
                      if (!data.badges.contains(b))
                        Text(
                            switch (badgeRemaining(b, data.stats)) {
                              final n? => l.milestonesToGo(n),
                              null => l.milestonesNotYet,
                            },
                            textAlign: TextAlign.center,
                            style: context.t.bodySmall),
                    ]),
                  ),
                ),
              ),
          ]);
        }),
      ]),
    );
  }
}
