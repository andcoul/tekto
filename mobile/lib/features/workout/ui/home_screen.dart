import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/services/local_db/database.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/domain/plan_week_provider.dart';
import '../../plan/ui/adaptation_card.dart';
import '../../profile/domain/profile_stats.dart';
import '../../recovery/data/local_training_history.dart';
import '../../recovery/ui/recovery_screen.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../domain/live_session.dart';
import '../domain/workout_providers.dart';
import 'session_preview_screen.dart' show splitSessionName;

/// The plan's week as day marks: done, today, planned or rest.
List<DayMark> weekMarks(Iterable<Session> sessions, Set<String> done, int weekday) => [
      for (var d = 1; d <= 7; d++)
        switch (sessions.where((s) => s.dayOfWeek == d).firstOrNull) {
          null => DayMark.rest,
          final s when done.contains(s.id) => DayMark.done,
          _ when d == weekday => DayMark.today,
          _ => DayMark.planned,
        },
    ];

/// Consecutive weeks on plan, for Home.
final homeStreakProvider = FutureProvider.autoDispose<int>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return 0;
  final h = ref.watch(localTrainingHistoryProvider);
  final user = await h.user(userId);
  return streakWeeks(await h.finishedWorkouts(userId), user?.daysPerWeek ?? 3, ref.watch(clockProvider)());
});

/// First name for the greeting, or null when none is set.
final homeNameProvider = FutureProvider.autoDispose<String?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final name = (await ref.watch(localTrainingHistoryProvider).user(userId))?.displayName?.trim() ?? '';
  return name.isEmpty ? null : name.split(RegExp(r'\s+')).first;
});

/// The hero photo closest to a session: its first exercise decides.
String heroPhotoFor(String? slug) {
  const photos = [
    ('squat|lunge|leg-|step-up|calf|hack', 'live'),
    ('deadlift|rdl|hip|glute|kettlebell|rack-pull|extension', 'session'),
    ('curl|triceps|skull|pushdown', 'curl'),
    ('shoulder|overhead|raise|arnold|push-press|z-press', 'press'),
    ('bench|push-up|fly|chest|dip|pec', 'bench'),
    ('row|pull|chin', 'row'),
  ];
  for (final (words, name) in photos) {
    if (slug != null && RegExp(words).hasMatch(slug)) return 'assets/images/hero-$name.jpg';
  }
  return 'assets/images/hero-live.jpg';
}

/// Home (FR-006): one full-screen hero with today's session as the main action. A tap on another day
/// of the week shows that day in the same place. Everything is read from the device, so it works offline.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Weekday on show; null is today.
  int? _day;

  @override
  Widget build(BuildContext context) => LightStatusBar(
        child: Theme(data: AppTheme.hero, child: Builder(builder: _hero)),
      );

  Widget _hero(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider)();
    final today = ref.watch(todayStatusProvider);
    final plan = ref.watch(activePlanProvider).value;
    final key = plan == null ? null : (planId: plan.id, week: plan.currentWeek);
    final week = key == null ? const <PlanDay>[] : ref.watch(planWeekProvider(key)).value ?? const <PlanDay>[];
    final done = key == null ? const <String>{} : ref.watch(doneSessionsProvider(key)).value ?? const <String>{};
    final weekday = _day ?? now.weekday, isToday = weekday == now.weekday;
    final other = isToday ? null : week.where((d) => d.session.dayOfWeek == weekday).firstOrNull;
    const rest = 'assets/images/hero-story-2.jpg';

    final (String photo, Widget body) = switch (today) {
      _ when other != null => (
          heroPhotoFor(other.exercises.firstOrNull?.slot.exerciseSlug),
          _HeroSession(
            id: other.session.id,
            name: lang == 'fr' ? other.session.nameFr : other.session.nameEn,
            count: other.exercises.length,
            minutes: other.session.estimatedMin,
            muscles: const [],
            action: _HeroAction.preview,
          ),
        ),
      _ when !isToday => (rest, _HeroText(title: l.homeRestTitle, text: l.homeRestDayOther)),
      AsyncData(value: final TrainingDay s) when done.contains(s.sessionId) => (
          rest,
          _HeroText(title: l.homeDoneTitle, text: l.homeDoneBody(s.name(lang))),
        ),
      AsyncData(value: final TrainingDay s) => (
          heroPhotoFor(s.exerciseSlugs.firstOrNull),
          _HeroSession(
            id: s.sessionId,
            name: s.name(lang),
            count: s.exerciseSlugs.length,
            minutes: s.estimatedMin,
            muscles: s.muscleGroups,
            action: _HeroAction.start,
          ),
        ),
      AsyncData(value: RestDay()) => (rest, _HeroText(title: l.homeRestTitle, text: l.homeRestDaySubtitle)),
      AsyncData(value: NoActivePlan()) => (
          'assets/images/hero-session.jpg',
          _HeroText(
            title: l.homeNoPlanTitle,
            text: l.homeNoPlanSubtitle,
            button: ElevatedButton(onPressed: () => context.go('/onboarding/disclaimer'), child: Text(l.homeBuildPlan)),
          ),
        ),
      AsyncError() => (rest, _HeroText(title: l.homeTitle, text: l.commonLoadError)),
      _ => (rest, const Center(child: CircularProgressIndicator())),
    };
    final tag = !isToday
        ? weekdayName(weekday, lang)
        : today.value is RestDay
            ? l.homeRestDay
            : l.homeTitle;

    return Scaffold(
      backgroundColor: heroDark,
      // The keyboard belongs to the coach sheet above; the photo keeps its size.
      resizeToAvoidBottomInset: false,
      body: Stack(fit: StackFit.expand, children: [
        Align(
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 320),
            child: _HeroPhoto(photo, key: ValueKey(photo)),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Greeting(now: now, lang: lang),
                      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const SizedBox(height: 120),
                        Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (plan != null) PhotoTag(tag, strong: isToday),
                            if (plan != null)
                              TextButton(
                                style: TextButton.styleFrom(
                                    foregroundColor: context.c.text,
                                    padding: const EdgeInsets.symmetric(horizontal: 4)),
                                onPressed: () => context.push('/plan'),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Flexible(child: Text(l.homeWeekLink(plan.currentWeek, plan.weeksTotal))),
                                  const SizedBox(width: 4),
                                  const Icon(CupertinoIcons.chevron_right, size: 14),
                                ]),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        body,
                        if (isToday) const AdaptationCard(),
                        if (week.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _WeekStrip(
                            now: now,
                            marks: weekMarks(week.map((d) => d.session), done, now.weekday),
                            selected: weekday,
                            onSelect: (d) => setState(() => _day = d == now.weekday ? null : d),
                          ),
                        ],
                        if (plan != null) ...[
                          const SizedBox(height: 6),
                          _StatusLine(
                            status: today.value,
                            toGo: week.where((d) => !done.contains(d.session.id)).length,
                          ),
                        ],
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The photo at the width of the screen, melting into the page under the text.
class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto(this.asset, {super.key});
  final String asset;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 9 / 16,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset(asset,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const ColoredBox(color: heroDark)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.16, 0.42, 0.74, 1],
                colors: [
                  heroDark.withValues(alpha: 0.7),
                  heroDark.withValues(alpha: 0),
                  heroDark.withValues(alpha: 0),
                  heroDark.withValues(alpha: 0.82),
                  heroDark,
                ],
              ),
            ),
          ),
        ]),
      );
}

class _Greeting extends ConsumerWidget {
  const _Greeting({required this.now, required this.lang});
  final DateTime now;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final name = ref.watch(homeNameProvider).value;
    final hello = now.hour < 12
        ? l.homeMorning
        : now.hour < 18
            ? l.homeAfternoon
            : l.homeEvening;
    final date = DateFormat.MMMMEEEEd(lang).format(now);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(name == null ? hello : l.homeHello(hello, name), style: context.t.headlineSmall),
          ),
          Text(date[0].toUpperCase() + date.substring(1), style: context.t.bodyMedium),
        ]),
      ),
      RoundButton(
        icon: CupertinoIcons.gear,
        label: l.settingsTitle,
        onPhoto: true,
        onPressed: () => context.push('/settings'),
      ),
    ]);
  }
}

enum _HeroAction { start, preview }

class _HeroSession extends StatelessWidget {
  const _HeroSession({
    required this.id,
    required this.name,
    required this.count,
    required this.minutes,
    required this.muscles,
    required this.action,
  });
  final String id, name;
  final int count;
  final int? minutes;
  final List<String> muscles;
  final _HeroAction action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (title, focus) = splitSessionName(name);
    final target = focus ?? sessionMuscles(muscles, Localizations.localeOf(context).languageCode);
    void preview() => context.push('/workout/$id/preview');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: context.t.displayLarge),
      const SizedBox(height: 8),
      Text(minutes == null ? l.homeSessionCount(count) : l.homeSessionMeta(count, minutes!),
          style: context.t.bodyLarge),
      if (target.isNotEmpty) Text(target, style: context.t.bodyMedium),
      const SizedBox(height: 18),
      if (action == _HeroAction.preview)
        SizedBox(width: double.infinity, child: OutlinedButton(onPressed: preview, child: Text(l.homeSeeExercises)))
      else
        Row(children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => context.go('/workout/$id'),
              icon: const Icon(CupertinoIcons.play_fill, size: 18),
              label: Text(l.homeStartWorkout),
            ),
          ),
          const SizedBox(width: 10),
          RoundButton(icon: CupertinoIcons.list_bullet, size: 52, label: l.homeSeeExercises, onPressed: preview),
        ]),
    ]);
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.title, required this.text, this.button});
  final String title, text;
  final Widget? button;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: context.t.displayLarge),
        const SizedBox(height: 8),
        Text(text, style: context.t.bodyLarge),
        if (button != null) ...[const SizedBox(height: 18), button!],
      ]);
}

/// The seven days with their dates: a check when done, a dot when a workout is planned.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.now, required this.marks, required this.selected, required this.onSelect});
  final DateTime now;
  final List<DayMark> marks;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final lang = Localizations.localeOf(context).languageCode;
    final names = weekdayShort(l);
    return Row(children: [
      for (var d = 1; d <= 7; d++)
        Expanded(
          child: Semantics(
            button: true,
            selected: d == selected,
            label: '${weekdayName(d, lang)}, ${switch (marks[d - 1]) {
              DayMark.done => l.homeDayDone,
              DayMark.rest => l.homeRestDay,
              _ => l.homeDayWorkout,
            }}',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(d),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: d == selected ? const Color(0x2EFFFFFF) : null,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(children: [
                    Text(names[d - 1], maxLines: 1, style: context.t.labelSmall!.copyWith(color: c.text2)),
                    const SizedBox(height: 2),
                    Text(
                      '${DateTime(now.year, now.month, now.day - now.weekday + d).day}',
                      style: AppText.number(18, color: d == now.weekday ? c.tint : c.text),
                    ),
                    SizedBox(
                      height: 14,
                      child: switch (marks[d - 1]) {
                        DayMark.done => Icon(CupertinoIcons.checkmark_alt, size: 14, color: c.tint),
                        DayMark.rest => null,
                        _ => Center(
                            child: Container(
                                width: 5, height: 5, decoration: BoxDecoration(color: c.tint, shape: BoxShape.circle)),
                          ),
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// "Quads, chest" for a session, without repeats.
String sessionMuscles(List<String> tags, String lang) {
  final names = {for (final t in tags) muscleGroupLabel(muscleGroupOf(t) ?? t, lang)}.join(', ');
  return names.isEmpty ? names : names[0].toUpperCase() + names.substring(1).toLowerCase();
}

/// Recovery on the left (Pro), consistency on the right, straight on the hero.
class _StatusLine extends ConsumerWidget {
  const _StatusLine({required this.status, required this.toGo});
  final TodayStatus? status;
  final int toGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final rec = ref.watch(recoveryProvider).value ?? const {};
    final tired = rec.values.where((r) => !r.ready).map((r) => r.group).toSet();
    final names =
        [for (final g in nextWorkoutGroups(status).where(tired.contains).take(2)) muscleGroupLabel(g, lang)].join(', ');
    final streak = ref.watch(homeStreakProvider).value ?? 0;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: _StatusItem(
          key: const ValueKey('recovery-card'),
          icon: isPro ? CupertinoIcons.bolt_fill : CupertinoIcons.lock_fill,
          text: !isPro
              ? l.homeRecoveryLocked
              : names.isEmpty
                  ? l.homeReady
                  : l.homeRecovering(names),
          onTap: () => isPro ? context.push('/recovery') : showProPaywall(context, ref, PaywallFeature.general),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _StatusItem(
          icon: CupertinoIcons.flame_fill,
          text: streak == 0 ? l.homeToGo(toGo) : l.homeStreak(streak),
          onTap: () => context.go('/profile'),
        ),
      ),
    ]);
  }
}

class _StatusItem extends StatelessWidget {
  const _StatusItem({super.key, required this.icon, required this.text, required this.onTap});
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: Row(children: [
              Icon(icon, size: 16, color: context.c.tint),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: context.t.bodyMedium!.copyWith(color: context.c.text))),
            ]),
          ),
        ),
      );
}
