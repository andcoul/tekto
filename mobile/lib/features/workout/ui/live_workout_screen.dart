import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/full_video.dart';
import '../../../shared/widgets/photo_focus.dart';
import '../../../shared/widgets/rest_timer_widget.dart';
import '../../../shared/widgets/set_editor.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/widgets/video_player_widget.dart';
import '../../coach/ui/coach_launcher.dart';
import '../../form_check/ui/form_check_screen.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../domain/live_session.dart';
import '../domain/plate_calculator.dart';
import '../domain/workout_controller.dart';
import '../domain/workout_providers.dart';
import 'loaded_bar.dart';
import 'plate_calculator_sheet.dart';
import 'session_preview_screen.dart';

/// Live workout (US2). Everything on this screen works offline for every user
/// (Constitution I): the session comes from the device cache and every write goes
/// through the sync queue. One primary action is visible at a time (Constitution VI):
/// the current set's "Log set", "Next exercise" or "Finish workout".
///
/// A Chalk block with the weight and the loaded bar, then the sets; dark in both modes. The rest
/// runs on the line above the button and never stands in the way of the next set.
class LiveWorkoutScreen extends StatelessWidget {
  const LiveWorkoutScreen({super.key, required this.sessionId, this.exerciseSlug});
  final String sessionId;

  /// Opens the workout at this exercise.
  final String? exerciseSlug;

  @override
  Widget build(BuildContext context) => Theme(
      data: AppTheme.dark,
      child: LightStatusBar(child: _LiveWorkout(sessionId: sessionId, exerciseSlug: exerciseSlug)));
}

class _LiveWorkout extends ConsumerStatefulWidget {
  const _LiveWorkout({required this.sessionId, this.exerciseSlug});
  final String sessionId;
  final String? exerciseSlug;

  @override
  ConsumerState<_LiveWorkout> createState() => _LiveWorkoutState();
}

class _LiveWorkoutState extends ConsumerState<_LiveWorkout> {
  /// The set being prepared, one per exercise, so moving between exercises never carries a weight
  /// over.
  final _drafts = <String, SetDraft>{};

  @override
  void dispose() {
    for (final d in _drafts.values) {
      d.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureStarted());
  }

  /// Resumes the unfinished workout for this session, or starts a new one.
  Future<void> _ensureStarted() async {
    final current = ref.read(workoutControllerProvider);
    if (current.sessionId == widget.sessionId &&
        current.workoutLogId != null &&
        current.phase != WorkoutPhase.complete) {
      if (widget.exerciseSlug != null) {
        final session = await ref.read(liveSessionProvider(widget.sessionId).future);
        final at = _asked(session);
        if (mounted && at != null) ref.read(workoutControllerProvider.notifier).goToExercise(at);
      }
      return;
    }
    final userId = ref.read(currentUserIdProvider);
    final logs = ref.read(workoutLogRepositoryProvider);
    if (userId == null || logs == null) return;

    final session = await ref.read(liveSessionProvider(widget.sessionId).future);
    final open =
        await ref.read(workoutSessionRepositoryProvider).findOpenLog(userId: userId, sessionId: widget.sessionId);
    if (!mounted) return;

    final controller = ref.read(workoutControllerProvider.notifier);
    if (open != null) {
      final counts = <String, int>{};
      for (final s in open.sets) {
        counts[s.planExerciseId] = (counts[s.planExerciseId] ?? 0) + 1;
      }
      final firstUnfinished = session.exercises.indexWhere((e) => (counts[e.planExerciseId] ?? 0) < e.sets);
      controller.startWorkout(
        workoutLogId: open.workoutLogId,
        sessionId: widget.sessionId,
        existing: open.sets,
        currentExerciseIndex: _asked(session) ?? (firstUnfinished < 0 ? session.exercises.length - 1 : firstUnfinished),
      );
    } else {
      final id = await logs.startWorkout(widget.sessionId);
      if (!mounted) return;
      controller.startWorkout(
          workoutLogId: id, sessionId: widget.sessionId, currentExerciseIndex: _asked(session) ?? 0);
    }
  }

  /// The place of the exercise this screen was opened for.
  int? _asked(LiveSession session) {
    final at = session.exercises.indexWhere((e) => e.slug == widget.exerciseSlug);
    return at < 0 ? null : at;
  }

  Future<void> _logSet(LiveSession session, LiveExercise ex, int setNumber, double kg, int reps) async {
    final state = ref.read(workoutControllerProvider);
    final logId = state.workoutLogId;
    if (logId == null) return;

    final saved = await ref.read(setLogRepositoryProvider).logSet(
          workoutLogId: logId,
          planExerciseId: ex.planExerciseId,
          exerciseSlug: ex.slug,
          setNumber: setNumber,
          weightKg: kg,
          reps: reps,
          userId: ref.read(currentUserIdProvider),
        );
    if (!mounted) return;

    // Rest after every set except the last one of the whole workout (FR-008).
    final workoutDone = session.exercises.every((e) {
      final logged = state.setsFor(e.planExerciseId).length + (e.planExerciseId == ex.planExerciseId ? 1 : 0);
      return logged >= e.sets;
    });
    ref.read(workoutControllerProvider.notifier).recordSet(saved, restSec: workoutDone ? null : ex.restSec);
  }

  /// Effort is asked after the set, during the rest (FR-007), and stays optional.
  Future<void> _setEffort(LoggedSet set, double? rpe) async {
    final saved = await ref.read(setLogRepositoryProvider).setEffort(set, rpe);
    if (mounted) ref.read(workoutControllerProvider.notifier).updateSet(saved);
  }

  void _finish() {
    final logId = ref.read(workoutControllerProvider).workoutLogId;
    ref.read(workoutControllerProvider.notifier).completeWorkout();
    if (logId == null) {
      context.go('/home');
      return;
    }
    context.go('/workout/${widget.sessionId}/summary?log=$logId');
  }

  Future<void> _confirmEnd() async {
    final l = AppLocalizations.of(context);
    final end = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.workoutEndTitle),
        content: Text(l.workoutEndBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.workoutKeepGoing)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.workoutEnd)),
        ],
      ),
    );
    if (end == true && mounted) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final sessionAsync = ref.watch(liveSessionProvider(widget.sessionId));
    final state = ref.watch(workoutControllerProvider);

    // Haptic when a rest runs out on its own.
    ref.listen(workoutControllerProvider, (prev, next) {
      if (prev?.phase == WorkoutPhase.resting && next.phase == WorkoutPhase.active && prev!.restSecondsRemaining <= 1) {
        HapticFeedback.mediumImpact();
      }
    });

    final session = sessionAsync.value;
    // Wait for the unit preference too, so weights are never pre-filled in the wrong unit.
    final prefsLoaded = ref.watch(userPrefsProvider).hasValue;
    final ready = session != null && prefsLoaded && state.sessionId == widget.sessionId && state.workoutLogId != null;

    final index =
        ready && session.exercises.isNotEmpty ? state.currentExerciseIndex.clamp(0, session.exercises.length - 1) : 0;
    final ex = ready ? session.exercises.elementAtOrNull(index) : null;
    if (ex == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l.workoutTitle),
          leading: IconButton(icon: const TekIcon(TekIcons.xmark, size: 20), tooltip: l.workoutEnd, onPressed: _leave),
        ),
        body: sessionAsync.hasError
            ? EmptyState(icon: TekIcons.exclamationmarkCircle, title: l.workoutTitle, text: l.commonLoadError)
            : const Center(child: CircularProgressIndicator()),
      );
    }

    final controller = ref.read(workoutControllerProvider.notifier);
    final resting = state.phase == WorkoutPhase.resting;
    final isLast = index == session!.exercises.length - 1;
    final logged = state.setsFor(ex.planExerciseId);
    final complete = logged.length >= ex.sets;
    final n = logged.length + 1;
    final draft = _draft(ex, logged);

    return Scaffold(
      bottomNavigationBar: ColoredBox(
        color: context.c.bg,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: resting
                      ? RestLine(
                          label: complete
                              ? l.workoutRestNext(session.exercises[index + (isLast ? 0 : 1)].name(lang))
                              : l.workoutRestBefore(n),
                          secondsRemaining: state.restSecondsRemaining,
                          onAdjust: controller.adjustRest,
                        )
                      : complete
                          ? Text(isLast ? l.workoutLastSetDone : l.workoutThen(session.exercises[index + 1].name(lang)),
                              style: context.t.bodyMedium!.copyWith(fontSize: 15))
                          : _aim(l, ex, n),
                ),
              ),
              if (complete)
                MainButton(
                  label: isLast ? l.workoutFinish : l.workoutNextExercise,
                  chevrons: !isLast,
                  onPressed: isLast ? _finish : () => controller.goToExercise(index + 1),
                )
              else
                MainButton(
                  key: const Key('log-set'),
                  label: l.workoutLogSet(n),
                  onPressed: () => draft.log((kg, reps) => _logSet(session, ex, n, kg, reps)),
                ),
            ]),
          ),
        ),
      ),
      body: SingleChildScrollView(
        key: ValueKey(ex.planExerciseId),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Theme(
              data: AppTheme.chalk,
              child: ListenableBuilder(
                listenable: draft,
                builder: (context, _) => _block(context, l, lang, session, ex, index, logged, draft, complete),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _below(l, lang, session, ex, index, logged, draft, complete),
          ),
        ]),
      ),
    );
  }

  /// Nothing to lose yet: the way back needs no question.
  void _leave() => context.canPop() ? context.pop() : context.go('/home');

  /// 7.0 → "7", 7.5 → "7.5".
  static String _rpe(num v) => v == v.roundToDouble() ? v.round().toString() : v.toString();

  static String _reps(LiveExercise ex) => ex.repsMin == ex.repsMax ? '${ex.repsMin}' : '${ex.repsMin}–${ex.repsMax}';

  String get _unit => ref.watch(userPrefsProvider).value?.unit ?? 'kg';

  /// The next set starts from what was just lifted; the first from the last workout of this
  /// exercise, or the plan's suggestion (FR-009, T136).
  SetDraft _draft(LiveExercise ex, List<LoggedSet> logged) =>
      _drafts['${ex.planExerciseId}/${ex.slug}/$_unit'] ??= SetDraft(
        unit: _unit,
        repsMin: ex.repsMin,
        weightKg: logged.lastOrNull?.weightKg ?? ex.startWeightKg ?? ex.suggestedWeightKg,
        reps: logged.lastOrNull?.reps,
      );

  /// What to aim for in this set (FR-007). RIR targets also show the RPE they correspond to.
  Widget _aim(AppLocalizations l, LiveExercise ex, int n) {
    final target = ex.rirTarget != null
        ? l.workoutTargetRir(ex.rirTarget!, _rpe(10 - ex.rirTarget!))
        : ex.rpeTarget != null
            ? l.workoutTargetRpe(_rpe(ex.rpeTarget!))
            : null;
    return Wrap(spacing: 10, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Text(
        '${l.workoutSetAim(n, ex.sets, _reps(ex))}'
        '${ex.rirTarget == null ? '' : ', ${l.workoutLeftInTank(ex.rirTarget!)}'}.',
        style: context.t.bodyMedium!.copyWith(fontSize: 15),
      ),
      if (target != null)
        Text(target,
            key: const Key('effort-target'),
            style: context.t.labelLarge!.copyWith(fontWeight: FontWeight.w800, color: context.c.text)),
    ]);
  }

  /// Plate calculator for the current set's weight, in the user's unit (FR-042). A bottom sheet,
  /// never a dialog over the set (Constitution VI).
  Future<void> _openPlates(SetDraft draft) async {
    final kg = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlateCalculatorSheet(initialWeight: draft.weight, unit: draft.unit),
    );
    if (kg != null) draft.setWeightKg(kg);
  }

  void _watch(LiveExercise ex) => openFullVideo(
        context,
        (context) => VideoPlayerWidget(
          posterSlug: ex.slug,
          isPro: ref.read(entitlementProvider).value?.isPro ?? false,
          // Unknown connectivity is treated as offline: never block on the network.
          isOnline: ref.read(isOnlineProvider).value ?? false,
          localPath: ex.localVideoPath,
          remoteUrl: ex.videoUrl,
          remoteCaptions: ex.captions,
          localCaptions: ex.localCaptions,
          topInset: MediaQuery.paddingOf(context).top + 48,
          bottomInset: MediaQuery.paddingOf(context).bottom + 12,
        ),
      );

  /// The Chalk block: where the user is, the exercise, the weight and the bar that makes it.
  Widget _block(BuildContext context, AppLocalizations l, String lang, LiveSession session, LiveExercise ex, int index,
      List<LoggedSet> logged, SetDraft draft, bool complete) {
    final c = context.c;
    final top = MediaQuery.viewPaddingOf(context).top;
    final controller = ref.read(workoutControllerProvider.notifier);
    final bold = context.t.labelLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w700);
    final last = logged.lastOrNull;
    // The weight on the bar: what was lifted when the exercise is done, else the set to do.
    final weight = complete && last != null ? kgToUnit(last.weightKg, draft.unit) : draft.weight;
    final load = plateLoad(weight, unit: draft.unit);
    final unit = draft.unit == 'lb' ? l.unitLb : l.unitKg;
    Widget turn(LookIcon icon, String label, int to) => Pressable(
          onTap: to < 0 || to >= session.exercises.length ? null : () => controller.goToExercise(to),
          label: label,
          tooltip: label,
          child: SizedBox(
            width: 40,
            height: 44,
            child: Center(
                child: LookGlyph(icon,
                    size: 16,
                    color: to < 0 || to >= session.exercises.length ? c.text.withValues(alpha: .28) : c.text)),
          ),
        );

    return ClipPath(
      clipper: const BottomCut(62),
      child: ColoredBox(
        color: c.bg,
        child: Stack(children: [
          Positioned(right: -23, top: top + 7, child: const Halftone()),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 1, 6, 0),
              child: Row(children: [
                SlantIconButton(
                    icon: LookIcons.back,
                    label: l.workoutEnd,
                    height: 44,
                    cut: AppSizes.slantMd,
                    color: c.text,
                    iconColor: c.bg,
                    onPressed: _confirmEnd),
                const Spacer(),
                turn(LookIcons.back, l.workoutPreviousExercise, index - 1),
                Flexible(
                  flex: 4,
                  child: Text(l.workoutExerciseOf(index + 1, session.exercises.length),
                      textAlign: TextAlign.center, style: bold.copyWith(fontSize: 16)),
                ),
                turn(LookIcons.forward, l.workoutNextExercise, index + 1),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    label: ex.name(lang),
                    excludeSemantics: true,
                    child: Text(ex.name(lang), style: AppText.title(30, color: c.text, width: 75, height: 1)),
                  ),
                ),
                const SizedBox(width: 10),
                SlantIconButton(
                    key: const Key('video-full'),
                    icon: LookIcons.play,
                    label: l.workoutVideoFull,
                    height: 44,
                    cut: AppSizes.slantMd,
                    color: c.text,
                    iconColor: c.bg,
                    onPressed: () => _watch(ex)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: complete && last != null
                  ? SizedBox(
                      height: 96,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: last.weightKg > 0 ? formatWeight(weight) : '${last.reps}'),
                            TextSpan(
                                text: ' ${last.weightKg > 0 ? unit : l.workoutRepsWord(last.reps)}',
                                style: AppText.unit(28, color: c.text)),
                          ]),
                          textScaler: TextScaler.noScaling,
                          style: AppText.figure(100, color: c.text),
                        ),
                      ),
                    )
                  : WeightEditor(draft: draft),
            ),
            const SizedBox(height: 12),
            if (ex.usesBarbell)
              Pressable(
                onTap: complete ? null : () => _openPlates(draft),
                label: l.platesTitle,
                tooltip: l.platesTitle,
                center: false,
                child: LoadedBar(load: load, unit: draft.unit),
              )
            else
              ExcludeSemantics(
                child: GestureDetector(
                  onTap: () => _watch(ex),
                  child: ClipPath(
                    clipper: const TileCut(20),
                    child: SizedBox(
                      height: 126,
                      child: FocusPhoto(ExercisePhoto.asset(ex.slug), fallback: (_) => ColoredBox(color: c.fill)),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 11, 96, 44),
              child: Text(
                ex.usesBarbell
                    ? (weight <= load.bar
                        ? l.platesEmptyBar
                        : load.exact
                            ? l.workoutLoadSide(load.perSide.map(plateText).join(' + '))
                            : l.platesNotExact('${formatWeight(weight)} $unit', '${plateText(load.loadable)} $unit'))
                    : l.workoutTargetReps(ex.repsMin, ex.repsMax),
                style: bold,
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  /// "Last time 60 kg × 6. You were ready for more, so today is 62.5 kg." (FR-060)
  Widget _lastTime(AppLocalizations l, String lang, LiveExercise ex, String unit) {
    final last = ex.last!;
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    String w(double kg) => formatWeight(kgToUnit(kg, unit));
    final today = w(ex.startWeightKg ?? last.weightKg);
    final why = switch (ex.weightReason) {
      WeightReason.higher || WeightReason.lower when (ex.adaptReason(lang) ?? '').isNotEmpty => ex.adaptReason(lang)!,
      WeightReason.higher => l.workoutWhyHigher(today, label),
      WeightReason.lower => l.workoutWhyLower(today, label),
      WeightReason.lighterWeek => l.workoutWhyLighter(today, label),
      WeightReason.same || null => l.workoutWhySame,
    };
    return Text.rich(
      key: const Key('last-time'),
      TextSpan(children: [
        TextSpan(
          text:
              '${last.weightKg > 0 ? l.workoutLastTime(w(last.weightKg), label, last.reps) : l.workoutLastTimeReps(last.reps)} ',
          style: TextStyle(fontWeight: FontWeight.w700, color: context.c.text),
        ),
        TextSpan(text: why),
      ]),
      style: context.t.bodyMedium,
    );
  }

  /// The sets, then what helps with them: last time or the effort, the tools and the technique.
  Widget _below(AppLocalizations l, String lang, LiveSession session, LiveExercise ex, int index,
      List<LoggedSet> logged, SetDraft draft, bool complete) {
    final unit = draft.unit, label = unit == 'lb' ? l.unitLb : l.unitKg;
    final isOnline = ref.watch(isOnlineProvider).value ?? false;
    String kg(double v) => v > 0 ? '${formatWeight(v)} $label' : l.workoutNoWeight;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListenableBuilder(
        listenable: draft,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var n = 1; n <= ex.sets || n <= logged.length; n++) ...[
            if (n > 1) const SizedBox(height: 6),
            if (n <= logged.length)
              SetRow(
                key: ValueKey('set-${ex.planExerciseId}-$n'),
                number: n,
                state: SetRowState.done,
                weight: kg(kgToUnit(logged[n - 1].weightKg, unit)),
                reps: '${logged[n - 1].reps} ${l.workoutRepsWord(logged[n - 1].reps)}',
                record: logged[n - 1].isPr,
                effort: logged[n - 1].rpe == null ? null : '${l.workoutRpe} ${_rpe(logged[n - 1].rpe!)}',
                onTap: () => _askEffort(logged[n - 1]),
              )
            else
              SetRow(
                key: ValueKey('set-${ex.planExerciseId}-$n'),
                number: n,
                state: n == logged.length + 1 ? SetRowState.now : SetRowState.later,
                weight: kg(draft.weight),
                reps: l.workoutToDo(_reps(ex)),
                draft: n == logged.length + 1 ? draft : null,
              ),
          ],
        ]),
      ),
      const SizedBox(height: 18),
      if (logged.isNotEmpty) ...[
        _EffortPanel(value: logged.last.rpe, onChanged: (v) => _setEffort(logged.last, v)),
        const SizedBox(height: 18),
      ] else if (ex.last != null) ...[
        _lastTime(l, lang, ex, unit),
        const SizedBox(height: 18),
      ],
      if (complete && index < session.exercises.length - 1) ...[
        TekGroup(header: l.workoutNextUp, children: [
          TekRow(
            photo: session.exercises[index + 1].slug,
            title: session.exercises[index + 1].name(lang),
            subtitle: plannedWork(session.exercises[index + 1], unit),
          ),
        ]),
        const SizedBox(height: 18),
      ],
      Wrap(spacing: 4, runSpacing: 6, children: [
        // Swap before the first set only (FR-028, every tier); it needs the server.
        if (logged.isEmpty)
          Tooltip(
            message: l.swapTitle,
            child: SmallButton(
              key: const Key('swap'),
              icon: TekIcons.arrow2Squarepath,
              label: l.workoutSwap,
              onPressed: isOnline
                  ? () => swapExercise(context, ref,
                      sessionId: widget.sessionId,
                      planExerciseId: ex.planExerciseId,
                      slug: ex.slug,
                      name: ex.name(lang))
                  : null,
            ),
          ),
        if (ex.formCheckSupported)
          SmallButton(
              icon: TekIcons.camera, label: l.workoutFormCheck, onPressed: () => openFormCheck(context, ref, ex.slug)),
        SmallButton(
          key: const Key('coach'),
          icon: TekIcons.chatBubble,
          label: l.navCoach,
          onPressed: () =>
              openCoach(context, screen: 'live_workout', sessionId: widget.sessionId, exerciseSlug: ex.slug),
        ),
      ]),
      const SizedBox(height: 22),
      // Readable offline, when the video may not be (FR-011).
      TekGroup(header: l.workoutTechnique, children: [for (final cue in ex.keyCues(lang)) TekRow(title: cue)]),
      const SizedBox(height: 10),
      Center(child: TextButton(onPressed: _finish, child: Text(l.workoutFinishShort))),
      const SizedBox(height: 16),
    ]);
  }

  /// Every effort for a set that is already in the log.
  Future<void> _askEffort(LoggedSet set) async {
    final chosen = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => EffortSheet(initial: set.rpe ?? 7),
    );
    if (chosen != null) await _setEffort(set, chosen);
  }
}

/// How hard the last set was: 6 to 10 at a tap, every half step from 1 behind "Other" (FR-007).
class _EffortPanel extends StatelessWidget {
  const _EffortPanel({required this.value, required this.onChanged});
  final double? value;
  final ValueChanged<double?> onChanged;

  static String _label(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.workoutEffortQuestion, style: context.t.titleMedium),
        const SizedBox(height: 10),
        Row(children: [
          for (final v in [6.0, 7.0, 8.0, 9.0, 10.0])
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: v == 6 ? 0 : 6),
                child: TekChip(
                  key: ValueKey('effort-${v.toInt()}'),
                  expand: true,
                  label: _label(v),
                  semanticLabel: l.workoutEffortValue(v.toInt()),
                  selected: value == v,
                  onTap: () => onChanged(value == v ? null : v),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(l.workoutEffortHint, style: context.t.bodySmall)),
          const SizedBox(width: 12),
          SmallButton(
            key: const Key('rpe-select'),
            label: value == null || (value! >= 6 && value == value!.roundToDouble())
                ? l.workoutEffortOther
                : _label(value!),
            onPressed: () async {
              final chosen = await showModalBottomSheet<double>(
                context: context,
                isScrollControlled: true,
                builder: (_) => EffortSheet(initial: value ?? 7),
              );
              if (chosen != null) onChanged(chosen);
            },
          ),
        ]),
      ]),
    );
  }
}

/// Every effort from 1 to 10 in half steps on one slider (FR-007), with what the number means.
class EffortSheet extends StatefulWidget {
  const EffortSheet({super.key, required this.initial});
  final double initial;

  @override
  State<EffortSheet> createState() => _EffortSheetState();
}

class _EffortSheetState extends State<EffortSheet> {
  late double _value = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = 10 - _value.ceil();
    final meaning = switch (left) {
      0 => l.effortNoneLeft,
      <= 4 => l.effortLeft(left),
      _ => l.effortEasy,
    };
    return SheetFrame(
      title: l.workoutEffortQuestion,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_EffortPanel._label(_value),
            textAlign: TextAlign.center, style: AppText.figure(92, color: context.c.text)),
        const SizedBox(height: 4),
        Text(meaning, textAlign: TextAlign.center, style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
        const SizedBox(height: 16),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 8,
            activeTrackColor: context.c.tint,
            inactiveTrackColor: context.c.fill,
            thumbColor: context.c.tint,
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
            trackShape: const RectangularSliderTrackShape(),
            tickMarkShape: SliderTickMarkShape.noTickMark,
          ),
          child: Slider(
            min: 1,
            max: 10,
            divisions: 18,
            value: _value,
            semanticFormatterCallback: _EffortPanel._label,
            onChanged: (v) {
              if (v == _value) return;
              HapticFeedback.selectionClick();
              setState(() => _value = v);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('1', style: context.t.bodyMedium),
            Text('10', style: context.t.bodyMedium),
          ]),
        ),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: () => Navigator.pop(context, _value), child: Text(l.profileEditSave)),
      ]),
    );
  }
}
