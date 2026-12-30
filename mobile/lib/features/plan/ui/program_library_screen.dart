// Pro plan library (FR-047): pick a ready-made program, see its week, start it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/plan_model.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/tek.dart';
import '../../recovery/data/local_training_history.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../data/program_repository.dart';
import '../../workout/domain/home_workouts.dart' show equipmentPhoto;
import '../domain/plan_provider.dart';
import '../../../shared/utils/names.dart';

/// Filters shown above the list.
enum ProgramFilter { all, three, four, fivePlus, strength, home }

bool programMatches(Program p, ProgramFilter f) => switch (f) {
      ProgramFilter.all => true,
      ProgramFilter.three => p.daysPerWeek <= 3,
      ProgramFilter.four => p.daysPerWeek == 4,
      ProgramFilter.fivePlus => p.daysPerWeek >= 5,
      ProgramFilter.strength => p.goal == 'strength' || p.goal == 'muscle_strength',
      ProgramFilter.home => !p.equipmentRequired.contains('barbell') && !p.equipmentRequired.contains('machine'),
    };

String programLevelLabel(AppLocalizations l, String level) => switch (level) {
      'beginner' => l.programLevelBeginner,
      'advanced' => l.programLevelAdvanced,
      _ => l.programLevelIntermediate,
    };

class ProgramLibraryScreen extends ConsumerStatefulWidget {
  const ProgramLibraryScreen({super.key});

  @override
  ConsumerState<ProgramLibraryScreen> createState() => _ProgramLibraryScreenState();
}

class _ProgramLibraryScreenState extends ConsumerState<ProgramLibraryScreen> {
  ProgramFilter _filter = ProgramFilter.all;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final programs = ref.watch(programsProvider);
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final current = ref.watch(activePlanProvider).value;
    final labels = {
      ProgramFilter.all: l.programFilterAll,
      ProgramFilter.three: l.programFilterThree,
      ProgramFilter.four: l.programFilterFour,
      ProgramFilter.fivePlus: l.programFilterFivePlus,
      ProgramFilter.strength: l.programFilterStrength,
      ProgramFilter.home: l.programFilterHome,
    };

    final perWeek = ref.watch(planDaysProvider).value;

    return LookPage(
      leading: const TekBack(fallback: '/plan'),
      title: l.programLibraryHeadline,
      below: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: FilterRow(gap: 2, children: [
          for (final f in ProgramFilter.values)
            TekChip(
              key: ValueKey('program-filter-${f.name}'),
              label: labels[f]!,
              selected: _filter == f,
              onTap: () => setState(() => _filter = f),
            ),
        ]),
      ),
      body: programs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => EmptyState(icon: TekIcons.wifiSlash, title: l.programLibraryTitle, text: l.programLoadError),
        data: (list) {
          final shown = list.where((p) => programMatches(p, _filter)).toList();
          final best = shown.where((p) => p.daysPerWeek == perWeek).firstOrNull;
          if (best != null) {
            shown
              ..remove(best)
              ..insert(0, best);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 32), children: [
            if (current != null) ...[_CurrentPlan(plan: current), const SizedBox(height: 16)],
            if (shown.isEmpty) Text(l.programNone, style: context.t.bodyMedium),
            if (shown.isNotEmpty) _FeaturedProgram(program: shown.first, fits: shown.first == best, lang: lang),
            if (shown.length > 1) ...[
              const SizedBox(height: 28),
              SectionTitle(l.programMore),
              const SizedBox(height: 12),
              for (final p in shown.skip(1))
                Padding(padding: const EdgeInsets.only(bottom: 10), child: _ProgramStrip(program: p, lang: lang)),
            ],
            const SizedBox(height: 12),
            Text(isPro ? l.programSafetyNote : l.programFoot, style: context.t.bodySmall),
          ]);
        },
      ),
    );
  }
}

/// The equipment picture of a ready-made plan.
String programPhoto(Program p) => switch (p.slug) {
      'beginner-full-body-3x' => LookPhoto.asset('kettlebells'),
      'bro-split-5x' => LookPhoto.asset('dumbbell-rack'),
      'glutes-legs-focus-4x' => LookPhoto.asset('squat'),
      'home-dumbbell-3x' => LookPhoto.asset('dumbbells'),
      'intermediate-ppl-4x' => LookPhoto.asset('rings'),
      'pairs-split-6x' => LookPhoto.asset('plates'),
      'power-size-upper-lower-4x' => LookPhoto.asset('bar-end'),
      'push-pull-legs-6x' => LookPhoto.asset('ropes'),
      'strength-5x5-3x' => LookPhoto.asset('bar-floor'),
      'upper-lower-4x' => LookPhoto.asset('medicine-balls'),
      _ => equipmentPhoto(p.image),
    };

/// How many days the user trains, to mark the plan that fits.
final planDaysProvider = FutureProvider.autoDispose<int?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  return userId == null ? null : (await ref.watch(localTrainingHistoryProvider).user(userId))?.daysPerWeek;
});

/// The plan in use: how far along it is, and the way back to it.
class _CurrentPlan extends StatelessWidget {
  const _CurrentPlan({required this.plan});
  final PlanModel plan;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => context.go('/plan'),
      child: Row(children: [
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: 48,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.square(
                dimension: 44,
                child: CircularProgressIndicator(
                    value: plan.currentWeek / plan.weeksTotal, strokeWidth: 5, color: c.tint, backgroundColor: c.fill),
              ),
              MediaQuery.withNoTextScaling(
                  child: Text('${plan.currentWeek}', style: AppText.number(16, color: c.text))),
            ]),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.programCurrentAi, style: context.t.titleMedium),
            Text(l.planWeekOf(plan.currentWeek, plan.weeksTotal), style: context.t.bodyMedium),
          ]),
        ),
        TekIcon(TekIcons.chevronRight, size: 16, color: c.text2),
      ]),
    );
  }
}

/// The plan to look at first: a tall photo card.
class _FeaturedProgram extends StatelessWidget {
  const _FeaturedProgram({required this.program, required this.fits, required this.lang});
  final Program program;
  final bool fits;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), p = program;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: ValueKey('program-${p.slug}'),
        onTap: () => context.push('/plan/programs/${p.slug}'),
        child: PhotoCard(
          card: true,
          image: programPhoto(p),
          height: MediaQuery.sizeOf(context).width * 1.05,
          top: Wrap(spacing: 8, runSpacing: 8, children: [
            if (fits) PhotoTag(l.programFits, icon: TekIcons.starFill, strong: true),
            PhotoTag(programLevelLabel(l, p.level)),
          ]),
          child: Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              FitTitle(p.name(lang), size: 64, stackedSize: 56, maxLines: 2),
              const SizedBox(height: 6),
              Text(p.summary(lang)),
              const SizedBox(height: 14),
              _DayDots(days: p.days.map((d) => d.dayOfWeek).toSet()),
              const SizedBox(height: 10),
              Text(l.programStats(p.daysPerWeek, p.weeksTotal), style: context.t.labelLarge),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Every other plan: name, days and level at a glance, so several fit on one screen.
class _ProgramStrip extends StatelessWidget {
  const _ProgramStrip({required this.program, required this.lang});
  final Program program;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), p = program;
    return Semantics(
      button: true,
      child: PhotoStrip(
        key: ValueKey('program-${p.slug}'),
        image: programPhoto(p),
        height: 128,
        onTap: () => context.push('/plan/programs/${p.slug}'),
        child: Builder(
          builder: (context) =>
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(p.name(lang), style: context.t.headlineSmall),
            const SizedBox(height: 4),
            Text(l.programMeta(p.daysPerWeek, programLevelLabel(l, p.level).toLowerCase())),
            const SizedBox(height: 12),
            _DayDots(days: p.days.map((d) => d.dayOfWeek).toSet()),
          ]),
        ),
      ),
    );
  }
}

/// Seven small bars, the training days filled. The number of days is written next to it.
class _DayDots extends StatelessWidget {
  const _DayDots({required this.days});
  final Set<int> days;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var d = 1; d <= 7; d++)
            Container(
              width: 18,
              height: 5,
              margin: const EdgeInsets.only(right: 4),
              decoration: ShapeDecoration(
                  color: days.contains(d) ? context.c.tint : context.c.track, shape: const SlantBorder(cut: 2)),
            ),
        ]),
      );
}

class ProgramDetailScreen extends ConsumerStatefulWidget {
  const ProgramDetailScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends ConsumerState<ProgramDetailScreen> {
  bool _starting = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final program = ref.watch(programsProvider).value?.where((p) => p.slug == widget.slug).firstOrNull;
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final missing = program?.missingEquipment(ref.watch(userEquipmentProvider).value ?? const []) ?? const [];

    if (program == null) {
      return Scaffold(
          appBar: AppBar(leading: const TekBack(fallback: '/plan')),
          body: const Center(child: CircularProgressIndicator()));
    }
    final notes =
        missing.isEmpty ? l.programFitNote : l.programAdaptNote(missing.map((e) => equipmentLabel(l, e)).join(', '));

    return PhotoPage(
      photoHeight: 340,
      dock: [
        MainButton(
          key: const ValueKey('program-start'),
          label: isPro ? l.programStart : l.programUnlock,
          busy: _starting,
          chevrons: true,
          onPressed: () => isPro ? _start(program) : context.push('/paywall?feature=general'),
        ),
      ],
      bar: const Align(alignment: Alignment.topLeft, child: TekBack(fallback: '/plan', onPhoto: true)),
      children: [
        PhotoCard(
          image: programPhoto(program),
          height: 400,
          photoHeight: 340,
          overlap: 96,
          clear: MediaQuery.paddingOf(context).top,
          child: Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              FitTitle(program.name(lang), size: 80, stackedSize: 66, maxLines: 2),
              const SizedBox(height: 8),
              Text(program.rationale(lang)),
              const SizedBox(height: 12),
              Text(
                  '${l.programMeta(program.daysPerWeek, programLevelLabel(l, program.level).toLowerCase())}. '
                  '${equipmentLabels(program.equipmentRequired, l)}.',
                  style: context.t.titleMedium),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle(l.programYourWeek),
            const SizedBox(height: 8),
            DayTimeline(days: [
              for (final (i, d) in program.days.indexed)
                DayStop(
                  label: '${l.planDayNumber(i + 1)}, ${weekdayName(d.dayOfWeek, lang)}',
                  title: splitSessionName(d.name(lang)).$1,
                  text:
                      [splitSessionName(d.name(lang)).$2, l.programExerciseCount(d.exerciseCount)].nonNulls.join('\n'),
                  image: d.image ?? program.image,
                ),
            ]),
            const SizedBox(height: 20),
            CoachNote(text: notes),
          ]),
        ),
      ],
    );
  }

  Future<void> _start(Program program) async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.programConfirmTitle(program.name(lang))),
        content: Text(l.programConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancelButton)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.programStart)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _starting = true);
    String? message;
    try {
      await ref.read(programApiProvider).startProgram(program.slug);
    } on ProgramNotSuitable {
      message = l.programNotSuitable;
    } on ProgramNeedsPro {
      if (mounted) await context.push('/paywall?feature=general');
    } on Object {
      message = l.programStartFailed;
    }
    if (!mounted) return;
    setState(() => _starting = false);
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.programStarted)));
      context.go('/plan');
    }
  }
}
