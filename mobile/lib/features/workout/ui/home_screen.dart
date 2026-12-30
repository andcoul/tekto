import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/local_db/database.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/widgets/tekto_mark.dart';
import '../../plan/domain/plan_provider.dart';
import '../../plan/ui/adaptation_card.dart';
import '../../profile/data/profile_photo.dart';
import '../../profile/domain/profile_stats.dart';
import '../../recovery/data/local_training_history.dart';
import '../../recovery/domain/recovery.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../domain/home_workouts.dart';
import '../domain/workout_providers.dart';
import 'home_cards.dart';
import 'home_recovery.dart';
import '../../../shared/utils/names.dart';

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

/// First name, or null when none is set.
final homeNameProvider = FutureProvider.autoDispose<String?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final name = (await ref.watch(localTrainingHistoryProvider).user(userId))?.displayName?.trim() ?? '';
  return name.isEmpty ? null : name.split(RegExp(r'\s+')).first;
});

/// Home (FR-006): today's workout (or the next one) over the photo, one button to start it, the week
/// in plates, the first exercise and the coach's word on it. Below that the recovery of its muscles,
/// the week as a list and the plan. Everything is read from the device, so it works offline. Always
/// dark, like the photo it opens on.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => LightStatusBar(
        child: Theme(data: AppTheme.dark, child: Builder(builder: (context) => _page(context, ref))),
      );

  Widget _page(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider)();
    final active = ref.watch(activePlanProvider), plan = active.value;
    final week = ref.watch(homeWeekProvider);
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final rec = ref.watch(recoveryProvider).value ?? const <String, MuscleRecovery>{};
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final lead = week?.lead, up = lead != null && (lead.today || lead.next != null) ? lead : null;

    final (title, focus) = up == null
        ? ('', null)
        : cardTitle(splitSessionName(lang == 'fr' ? up.day.session.nameFr : up.day.session.nameEn));
    final muscles = up == null ? '' : muscleNames(l, up.groups.take(3).toList(), lang);
    final live = up == null ? null : ref.watch(liveSessionProvider(up.id)).value;
    final first = live?.exercises.firstOrNull;
    // Its muscles still recover: starting stays possible, but it is not the advice.
    final waiting = isPro && up?.next != null && up!.groups.any((g) => rec[g]?.ready == false);

    // No workout to show: no plan yet, plan finished or a problem.
    final (String, String, Widget?)? message = up != null
        ? null
        : switch (active) {
            AsyncError() => (l.homeTitle, l.commonLoadError, null),
            AsyncData(value: null) => (
                l.homeNoPlanTitle,
                l.homeNoPlanSubtitle,
                MainButton(
                    label: l.homeBuildPlan, chevrons: true, onPressed: () => context.go('/onboarding/disclaimer')),
              ),
            _ when week != null => (
                l.homeToGo(0),
                l.homeWeekDoneText,
                OutlinedButton(onPressed: () => context.push('/plan'), child: Text(l.planTitle)),
              ),
            _ => null,
          };

    final top = MediaQuery.viewPaddingOf(context).top, extra = top > 47 ? top - 47 : 0.0;
    return Scaffold(
      // The keyboard belongs to the coach sheet above; the page keeps its size.
      resizeToAvoidBottomInset: false,
      body: ListView(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 28), children: [
        _Hero(
          photo: up?.photo ?? LookPhoto.asset('bar-floor'),
          extra: extra,
          eyebrow: up == null || plan == null
              ? null
              : up.next != null
                  ? '${l.homeRestDay}. ${nextLabel(l, up.day.session.dayOfWeek, up.next!, now.weekday, lang)}'
                  : up.done
                      ? l.homeTodayDone(plan.currentWeek, plan.weeksTotal)
                      : l.homeTodayWeek(plan.currentWeek, plan.weeksTotal),
          title: message?.$1 ?? title,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (message != null) ...[
              Text(message.$2, style: t.bodyLarge),
              if (message.$3 case final button?) ...[const SizedBox(height: 18), button],
            ] else if (up != null) ...[
              Text(muscles.isNotEmpty ? muscles : focus ?? '', style: t.bodyLarge),
              Text(
                  up.day.session.estimatedMin == null
                      ? l.homeSessionCount(up.day.exercises.length)
                      : l.homeMeta(up.day.exercises.length, up.day.session.estimatedMin!),
                  style: t.bodyLarge!.copyWith(color: c.text2)),
              const SizedBox(height: 18),
              if (up.done)
                OutlinedButton(onPressed: () => context.go('/progress'), child: Text(l.homeSeeProgress))
              else if (waiting)
                OutlinedButton(onPressed: () => context.go('/workout/${up.id}'), child: Text(l.homeStartToday))
              else
                MainButton(
                  label: up.today ? l.homeStartWorkout : l.homeStartToday,
                  chevrons: true,
                  onPressed: () => context.go('/workout/${up.id}'),
                ),
            ],
            if (week != null && week.week.isNotEmpty) ...[
              const SizedBox(height: 18),
              WeekBar(
                marks: weekMarks(
                    week.week.map((w) => w.day.session),
                    {
                      for (final w in week.week)
                        if (w.done) w.id
                    },
                    now.weekday),
                today: now.weekday,
                semanticLabel: l.progressThisWeek,
                onTapDay: (d) {
                  final w = week.week.where((w) => w.day.session.dayOfWeek == d).firstOrNull;
                  if (w != null) context.push('/workout/${w.id}/preview');
                },
              ),
            ],
            if (first != null) ...[
              const SizedBox(height: 18),
              HomeFirstUp(exercise: first, unit: unit),
              const SizedBox(height: 16),
              HomeCoachLine(exercise: first, sessionId: up!.id, unit: unit),
            ],
            const AdaptationCard(),
            if (up != null) ...[
              const SizedBox(height: 30),
              SectionHead(l.homeRecoveryTitle),
              const SizedBox(height: 12),
              HomeRecovery(groups: up.groups, recovery: rec, now: now, isPro: isPro, restDay: !up.today),
            ],
            if (week != null && week.week.isNotEmpty) ...[
              const SizedBox(height: 30),
              HomeWeekList(workouts: week.week),
            ],
            if (plan != null) ...[
              const SizedBox(height: 30),
              SectionHead(l.homeMore),
              const SizedBox(height: 12),
              _Shortcuts(week: l.homeWeekLink(plan.currentWeek, plan.weeksTotal)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// The photo cut on the diagonal, the logo and the profile on it, and the workout's name across its
/// lower edge.
class _Hero extends StatelessWidget {
  const _Hero({required this.photo, required this.extra, required this.eyebrow, required this.title});
  final String photo, title;
  final String? eyebrow;

  /// More room on phones with a tall status bar.
  final double extra;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return SizedBox(
      height: 368 + extra,
      child: Stack(children: [
        CutPhoto(
          height: 352 + extra,
          share: .82,
          child: Image.asset(photo,
              fit: BoxFit.cover,
              alignment: photo.endsWith('rings.jpg') ? const Alignment(.94, 0) : Alignment.center,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Palette.rack)),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 0,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (eyebrow != null) ...[
              Text(eyebrow!, style: context.t.labelLarge!.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
            ],
            if (title.isNotEmpty) FitTitle(title, size: 112, stackedSize: 84, maxLines: 3, height: .86),
          ]),
        ),
        Positioned(
          left: 20,
          right: 20,
          top: (top > 0 ? top : 20) + 1,
          child: const Row(children: [TektoBrand(), Spacer(), _Profile()]),
        ),
      ]),
    );
  }
}

/// The way to the profile: the own photo, or the drawn person.
class _Profile extends ConsumerWidget {
  const _Profile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider) ?? '';
    final photo = ref.watch(profilePhotoProvider(userId)).value;
    return SlantIconButton(
      key: const ValueKey('home-profile'),
      icon: LookIcons.person,
      label: l.navProfile,
      width: 46,
      height: 44,
      color: Palette.overPhoto,
      onPressed: () => context.push('/profile'),
      child: photo == null
          ? null
          : SlantClip(
              cut: AppSizes.slantSm,
              child: Image.memory(photo,
                  width: 46, height: 44, cacheWidth: 160, fit: BoxFit.cover, gaplessPlayback: true)),
    );
  }
}

/// The pages about the plan that have no tab.
class _Shortcuts extends ConsumerWidget {
  const _Shortcuts({required this.week});
  final String week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final streak = ref.watch(homeStreakProvider).value ?? 0;
    return TekGroup(inset: 52, children: [
      TekRow(icon: TekIcons.calendar, title: l.planTitle, subtitle: week, onTap: () => context.push('/plan')),
      TekRow(icon: TekIcons.squareStack, title: l.programLibraryTitle, onTap: () => context.push('/plan/programs')),
      TekRow(
          key: const ValueKey('home-streak'),
          icon: TekIcons.rosette,
          title: l.milestonesTitle,
          subtitle: streak > 0 ? l.homeStreak(streak) : null,
          onTap: () => context.push('/milestones')),
      TekRow(icon: TekIcons.person2, title: l.friendsTitle, onTap: () => context.push('/friends')),
    ]);
  }
}
