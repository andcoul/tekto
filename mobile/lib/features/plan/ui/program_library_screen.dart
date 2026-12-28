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
import '../domain/plan_provider.dart';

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

    return Scaffold(
      appBar: AppBar(leading: const TekBack(fallback: '/plan')),
      body: programs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            EmptyState(icon: CupertinoIcons.wifi_slash, title: l.programLibraryTitle, text: l.programLoadError),
        data: (list) {
          final shown = list.where((p) => programMatches(p, _filter)).toList();
          final best = shown.where((p) => p.daysPerWeek == perWeek).firstOrNull;
          if (best != null) {
            shown
              ..remove(best)
              ..insert(0, best);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
            Semantics(header: true, child: Text(l.programLibraryHeadline, style: context.t.headlineLarge)),
            if (current != null) ...[const SizedBox(height: 16), _CurrentPlan(plan: current)],
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
                for (final f in ProgramFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TekChip(
                      key: ValueKey('program-filter-${f.name}'),
                      label: labels[f]!,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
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
                    value: plan.currentWeek / plan.weeksTotal,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    color: c.tint,
                    backgroundColor: c.fill),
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
        Icon(CupertinoIcons.chevron_right, size: 16, color: c.text2),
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
          fill: true,
          image: ExercisePhoto.asset(p.image),
          height: MediaQuery.sizeOf(context).width * 1.12,
          top: Wrap(spacing: 8, runSpacing: 8, children: [
            if (fits) PhotoTag(l.programFits, icon: CupertinoIcons.star_fill, strong: true),
            PhotoTag(programLevelLabel(l, p.level)),
          ]),
          child: Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(p.name(lang), style: context.t.displayMedium),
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
        image: ExercisePhoto.asset(p.image),
        height: 128,
        onTap: () => context.push('/plan/programs/${p.slug}'),
        child: Builder(
          builder: (context) =>
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(p.name(lang), style: context.t.titleLarge),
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
              decoration: BoxDecoration(
                  color: days.contains(d) ? context.c.tint : context.c.track, borderRadius: BorderRadius.circular(3)),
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
      photoHeight: 460,
      dock: [
        ElevatedButton(
          key: const ValueKey('program-start'),
          onPressed: _starting ? null : () => isPro ? _start(program) : context.push('/paywall?feature=general'),
          child: _starting
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(isPro ? l.programStart : l.programUnlock),
        ),
      ],
      bar: const Align(alignment: Alignment.topLeft, child: TekBack(fallback: '/plan', onPhoto: true)),
      children: [
        PhotoCard(
          image: ExercisePhoto.asset(program.image),
          height: 520,
          fill: true,
          clear: MediaQuery.paddingOf(context).top,
          radius: BorderRadius.zero,
          child: Builder(
            builder: (context) =>
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Semantics(header: true, child: Text(program.name(lang), style: context.t.displayMedium)),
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
                  title: d.name(lang),
                  text: l.programExerciseCount(d.exerciseCount),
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
