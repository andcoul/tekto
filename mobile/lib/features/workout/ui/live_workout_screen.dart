import 'package:tekto/features/coach/ui/coach_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/rest_timer_widget.dart';
import '../../../shared/widgets/set_editor.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/video_player_widget.dart';
import '../../form_check/ui/form_check_screen.dart';
import 'plate_calculator_sheet.dart';
import 'session_preview_screen.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../domain/live_session.dart';
import '../domain/workout_controller.dart';
import '../domain/workout_providers.dart';

/// Live workout (US2). Everything on this screen works offline for every user
/// (Constitution I): the session comes from the device cache and every write goes
/// through the sync queue. One primary action is visible at a time (Constitution VI):
/// the current set's "Log set", "Skip rest", "Next exercise" or "Finish workout".
///
/// The exercise clip fills the screen and the set sits on its dark lower part, so this screen is
/// dark in both modes.
class LiveWorkoutScreen extends StatelessWidget {
  const LiveWorkoutScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context) =>
      Theme(data: AppTheme.dark, child: LightStatusBar(child: _LiveWorkout(sessionId: sessionId)));
}

class _LiveWorkout extends ConsumerStatefulWidget {
  const _LiveWorkout({required this.sessionId});
  final String sessionId;

  @override
  ConsumerState<_LiveWorkout> createState() => _LiveWorkoutState();
}

class _LiveWorkoutState extends ConsumerState<_LiveWorkout> {
  /// The controls are hidden and the whole clip shows.
  bool _full = false;

  /// The set has scrolled under the top bar, which then needs its own background.
  bool _scrolled = false;
  final _video = GlobalKey<VideoPlayerWidgetState>();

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
        currentExerciseIndex: firstUnfinished < 0 ? session.exercises.length - 1 : firstUnfinished,
      );
    } else {
      final id = await logs.startWorkout(widget.sessionId);
      if (!mounted) return;
      controller.startWorkout(workoutLogId: id, sessionId: widget.sessionId);
    }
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

    // Haptic when a rest runs out on its own (not on "Skip rest").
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
    final resting = state.phase == WorkoutPhase.resting;
    final isLast = ready && index == session.exercises.length - 1;
    final logged = ex == null ? const <LoggedSet>[] : state.setsFor(ex.planExerciseId);
    final complete = ex != null && logged.length >= ex.sets;

    final full = _full && ex != null && !resting;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: _scrolled && !full && !resting ? context.c.bg : Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(ex == null ? l.workoutTitle : l.workoutExerciseOf(index + 1, session!.exercises.length)),
        leading:
            IconButton(icon: const Icon(CupertinoIcons.xmark, size: 20), tooltip: l.workoutEnd, onPressed: _confirmEnd),
        actions: [
          // The coach sits in the app bar, away from the set's one primary action (Constitution VI).
          CoachButton(screen: 'live_workout', sessionId: widget.sessionId, exerciseSlug: ex?.slug),
          TextButton(onPressed: ready ? _finish : null, child: Text(l.workoutFinishShort)),
        ],
        bottom: ex == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(10),
                child: _SessionProgress(session: session!, current: index, state: state),
              ),
      ),
      bottomNavigationBar: ex == null || full
          ? null
          : Dock(children: [
              if (resting)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: context.c.fill, foregroundColor: context.c.text),
                  onPressed: ref.read(workoutControllerProvider.notifier).skipRest,
                  child: Text(l.workoutSkipRest),
                )
              else if (complete)
                ElevatedButton(
                  onPressed:
                      isLast ? _finish : () => ref.read(workoutControllerProvider.notifier).goToExercise(index + 1),
                  child: Text(isLast ? l.workoutFinish : l.workoutNextExercise),
                )
              else
                ElevatedButton.icon(
                  key: const Key('log-set'),
                  onPressed: () => _editor(ex).currentState?.log(),
                  icon: const Icon(CupertinoIcons.checkmark_alt, size: 20),
                  label: Text(l.workoutLogSet(logged.length + 1)),
                ),
            ]),
      body: switch (sessionAsync) {
        AsyncError() =>
          EmptyState(icon: CupertinoIcons.exclamationmark_circle, title: l.workoutTitle, text: l.commonLoadError),
        _ when ex == null => const Center(child: CircularProgressIndicator()),
        _ => _stage(l, ex,
            full: full,
            resting: resting,
            child: resting
                ? _restBody(l, lang, session!, ex, index, logged, state)
                : _setBody(l, lang, session!, ex, index, logged)),
      },
    );
  }

  /// The clip behind everything, then [child] unless the whole clip is asked for.
  Widget _stage(AppLocalizations l, LiveExercise ex,
      {required bool full, required bool resting, required Widget child}) {
    final media = MediaQuery.of(context);
    final top = media.padding.top + kToolbarHeight + 10;
    return Stack(fit: StackFit.expand, children: [
      ExcludeSemantics(
        excluding: !full,
        child: VideoPlayerWidget(
          key: _video,
          posterSlug: ex.slug,
          isPro: ref.watch(entitlementProvider).value?.isPro ?? false,
          // Unknown connectivity is treated as offline: never block on the network.
          isOnline: ref.watch(isOnlineProvider).value ?? false,
          localPath: ex.localVideoPath,
          remoteUrl: ex.videoUrl,
          remoteCaptions: ex.captions,
          localCaptions: ex.localCaptions,
          topInset: top,
          bottomInset: full ? media.padding.bottom + 8 : media.size.height * (resting ? 0 : 0.5),
          showCaptions: full || resting,
        ),
      ),
      // Keeps the bar at the top readable over a light part of the clip.
      IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            height: top + 24,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC0D0B0A), Color(0x000D0B0A)]),
            ),
          ),
        ),
      ),
      if (resting) const IgnorePointer(child: ColoredBox(color: Color(0xD60D0B0A))),
      if (!full) Padding(padding: EdgeInsets.only(top: resting ? top : 0), child: child),
      if (full)
        Positioned(
          left: 12,
          bottom: media.padding.bottom + 14,
          child: RoundButton(
            icon: CupertinoIcons.arrow_down_right_arrow_up_left,
            label: l.workoutVideoBack,
            onPhoto: true,
            onPressed: () => setState(() => _full = false),
          ),
        ),
    ]);
  }

  /// 7.0 → "7", 7.5 → "7.5".
  static String _rpe(num v) => v == v.roundToDouble() ? v.round().toString() : v.toString();

  static String _reps(LiveExercise ex) => ex.repsMin == ex.repsMax ? '${ex.repsMin}' : '${ex.repsMin}–${ex.repsMax}';

  /// One editor per exercise, so moving between exercises never carries a weight over.
  final _editors = <String, GlobalKey<SetEditorState>>{};
  GlobalKey<SetEditorState> _editor(LiveExercise ex) => _editors['${ex.planExerciseId}/${ex.slug}'] ??= GlobalKey();

  String get _unit => ref.watch(userPrefsProvider).value?.unit ?? 'kg';

  /// Plate calculator for the current set's weight, in the user's unit (FR-042). A bottom sheet,
  /// never a dialog over the set (Constitution VI).
  Future<void> _openPlates(LiveExercise ex, double weight, String unit) async {
    final kg = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlateCalculatorSheet(initialWeight: weight, unit: unit),
    );
    if (kg != null) _editor(ex).currentState?.setWeightKg(kg);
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
          style: TextStyle(fontWeight: FontWeight.w600, color: context.c.text),
        ),
        TextSpan(text: why),
      ]),
      style: context.t.bodyMedium,
    );
  }

  Widget _setBody(
      AppLocalizations l, String lang, LiveSession session, LiveExercise ex, int index, List<LoggedSet> logged) {
    final unit = _unit;
    final isOnline = ref.watch(isOnlineProvider).value ?? false;
    final controller = ref.read(workoutControllerProvider.notifier);
    final complete = logged.length >= ex.sets;
    final n = logged.length + 1;
    final last = logged.lastOrNull;
    // The next set starts from what was just lifted; the first from the last workout of this
    // exercise, or the plan's suggestion (FR-009, T136).
    final weight = last?.weightKg ?? ex.startWeightKg ?? ex.suggestedWeightKg;

    final bg = context.c.bg;
    final now = Padding(
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Semantics(header: true, child: Text(ex.name(lang), style: context.t.headlineMedium))),
            RoundButton(
                key: const Key('video-full'),
                icon: CupertinoIcons.arrow_up_left_arrow_down_right,
                label: l.workoutVideoFull,
                onPressed: () => setState(() => _full = true)),
            const SizedBox(width: 8),
            RoundButton(
                icon: CupertinoIcons.chevron_left,
                label: l.workoutPreviousExercise,
                onPressed: index > 0 ? () => controller.goToExercise(index - 1) : null),
            const SizedBox(width: 8),
            RoundButton(
                icon: CupertinoIcons.chevron_right,
                label: l.workoutNextExercise,
                onPressed: index < session.exercises.length - 1 ? () => controller.goToExercise(index + 1) : null),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(
              complete
                  ? l.summaryReps(logged.length)
                  : '${l.workoutSetAim(n, ex.sets, _reps(ex))}'
                      '${ex.rirTarget == null ? '' : ', ${l.workoutLeftInTank(ex.rirTarget!)}'}.',
              style: context.t.bodyMedium!.copyWith(color: context.c.text),
            ),
            // Effort target (FR-007): RIR targets also show the RPE they correspond to.
            if (!complete)
              if (ex.rirTarget case final rir?)
                Text(l.workoutTargetRir(rir, _rpe(10 - rir)),
                    key: const Key('effort-target'), style: context.t.bodySmall)
              else if (ex.rpeTarget case final rpe?)
                Text(l.workoutTargetRpe(_rpe(rpe)), key: const Key('effort-target'), style: context.t.bodySmall),
          ]),
          if (ex.last != null && logged.isEmpty) ...[const SizedBox(height: 6), _lastTime(l, lang, ex, unit)],
          const SizedBox(height: 14),
          SetStrip(
            planExerciseId: ex.planExerciseId,
            total: ex.sets,
            current: n,
            unit: unit,
            logged: [for (final s in logged) (weightKg: s.weightKg, reps: s.reps, record: s.isPr)],
          ),
          const SizedBox(height: 16),
          if (complete)
            ..._loggedAndEffort(l, unit, logged)
          else
            SetEditor(
              key: _editor(ex),
              setNumber: n,
              unit: unit,
              repsMin: ex.repsMin,
              weightKg: weight,
              reps: last?.reps,
              onLog: (kg, reps) => _logSet(session, ex, n, kg, reps),
            ),
        ]));
    final more = ColoredBox(
        color: bg,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                // Swap before the first set only (FR-028, every tier); it needs the server.
                if (logged.isEmpty)
                  Tooltip(
                    message: l.swapTitle,
                    child: SmallButton(
                      key: const Key('swap'),
                      icon: CupertinoIcons.arrow_2_squarepath,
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
                if (ex.usesBarbell && !complete)
                  Tooltip(
                    message: l.platesTitle,
                    child: SmallButton(
                        icon: CupertinoIcons.circle_grid_hex,
                        label: l.workoutPlates,
                        onPressed: () => _openPlates(ex, _editor(ex).currentState?.weight ?? 0, unit)),
                  ),
                if (ex.formCheckSupported)
                  SmallButton(
                      icon: CupertinoIcons.camera,
                      label: l.workoutFormCheck,
                      onPressed: () => openFormCheck(context, ref, ex.slug)),
              ]),
              const SizedBox(height: 20),
              // Readable offline, when the video may not be (FR-011).
              TekGroup(header: l.workoutTechnique, children: [for (final cue in ex.keyCues(lang)) TekRow(title: cue)]),
            ])));

    // The set sits at the bottom of the screen; its tools show just below it and technique follows.
    return LayoutBuilder(
      builder: (context, box) => NotificationListener<ScrollNotification>(
          onNotification: (n) {
            final past = n.depth == 0 && n.metrics.axis == Axis.vertical ? n.metrics.pixels > 40 : _scrolled;
            if (past != _scrolled) setState(() => _scrolled = past);
            return false;
          },
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: (box.maxHeight - 60).clamp(0, double.infinity)),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tapping the clip pauses it.
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        excludeFromSemantics: true,
                        onTap: () => _video.currentState?.toggle(),
                        child: SizedBox(height: box.maxHeight * 0.32),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, 0.2, 0.6, 1],
                            colors: [
                              for (final a in [0.0, 0.5, 0.8, 1.0]) bg.withValues(alpha: a)
                            ],
                          ),
                        ),
                        child: now,
                      ),
                    ]),
              ),
              more,
            ]),
          )),
    );
  }

  /// The sets of this exercise in full, then how hard the last one was.
  List<Widget> _loggedAndEffort(AppLocalizations l, String unit, List<LoggedSet> logged) {
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    return [
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          for (final s in logged)
            LineRow(
              first: s == logged.first,
              title: l.workoutSetDone(formatWeight(kgToUnit(s.weightKg, unit)), label, s.reps),
              trailing: s.isPr
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(CupertinoIcons.rosette, size: 18, color: context.c.warm),
                      const SizedBox(width: 6),
                      Text(l.workoutNewPR, style: context.t.labelLarge!.copyWith(color: context.c.warm)),
                    ])
                  : Text(s.rpe == null ? l.workoutSetN(s.setNumber) : '${l.workoutRpe} ${_rpe(s.rpe!)}',
                      style: context.t.bodyMedium),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      _EffortPanel(value: logged.last.rpe, onChanged: (v) => _setEffort(logged.last, v)),
    ];
  }

  Widget _restBody(AppLocalizations l, String lang, LiveSession session, LiveExercise ex, int index,
      List<LoggedSet> logged, WorkoutState state) {
    final unit = _unit;
    final label = unit == 'lb' ? l.unitLb : l.unitKg;
    final last = logged.lastOrNull;
    final complete = logged.length >= ex.sets;
    final next = complete ? session.exercises.elementAtOrNull(index + 1) : ex;
    String w(double kg) => formatWeight(kgToUnit(kg, unit));

    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
      RestTimerWidget(
        secondsRemaining: state.restSecondsRemaining,
        totalSeconds: state.restTotalSeconds,
        onAdjust: ref.read(workoutControllerProvider.notifier).adjustRest,
      ),
      const SizedBox(height: 20),
      if (last != null) ...[
        ..._loggedAndEffort(l, unit, logged),
        const SizedBox(height: 20),
      ],
      if (next != null)
        TekGroup(header: l.workoutNextUp, children: [
          TekRow(
            photo: next.slug,
            title: next.name(lang),
            subtitle: complete || last == null
                ? plannedWork(next, unit)
                : l.workoutNextSet(logged.length + 1, w(last.weightKg), label, last.reps),
          ),
        ]),
    ]);
  }
}

/// One segment per exercise, as wide as its sets, filled as they are logged.
class _SessionProgress extends StatelessWidget {
  const _SessionProgress({required this.session, required this.current, required this.state});
  final LiveSession session;
  final int current;
  final WorkoutState state;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(children: [
            for (final (i, e) in session.exercises.indexed)
              Expanded(
                flex: e.sets < 1 ? 1 : e.sets,
                child: Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      value: e.sets < 1 ? 0 : (state.setsFor(e.planExerciseId).length / e.sets).clamp(0, 1),
                      color: context.c.tint,
                      backgroundColor: i == current ? const Color(0x99FFFFFF) : const Color(0x47FFFFFF),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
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
        Text(_EffortPanel._label(_value), textAlign: TextAlign.center, style: AppText.hero(76, color: context.c.text)),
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
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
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
