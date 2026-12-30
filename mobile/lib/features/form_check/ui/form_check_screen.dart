import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/form_check/body_points.dart';
import '../../../shared/services/form_check/cue_engine.dart';
import '../../../shared/services/form_check/form_check_pipeline.dart';
import '../../../shared/services/form_check/form_check_service.dart';
import '../../../shared/services/form_check/pose_analyzer.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../library/domain/exercise_provider.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../../workout/domain/live_session.dart';
import '../../workout/domain/workout_controller.dart';
import '../../workout/domain/workout_providers.dart';
import '../data/form_check_repository.dart';
import '../domain/form_check_free_try_service.dart';
import '../domain/form_check_gate.dart';
import 'beta_badge.dart';
import 'body_overlay.dart';

/// Opens the form check for [exerciseSlug], or the paywall (a bottom sheet during a workout)
/// when a free user already used this lift's try — so the workout screen is never left.
Future<void> openFormCheck(BuildContext context, WidgetRef ref, String exerciseSlug) async {
  // Keep the auto-dispose gate alive while it loads (nothing else listens to it here).
  final keepAlive = ref.listenManual(formCheckGateProvider(exerciseSlug), (_, __) {});
  final FormCheckGate gate;
  try {
    gate = await ref.read(formCheckGateProvider(exerciseSlug).future);
  } finally {
    keepAlive.close();
  }
  if (!context.mounted) return;
  if (gate.supported && !gate.access.allowed) {
    await showProPaywall(context, ref, PaywallFeature.formCheck);
    return;
  }
  await context.push('/form-check/$exerciseSlug');
}

/// Camera form check (US4).
///
/// 1. Gate: Pro, a free user's first try on this lift, or the paywall (FR-029).
/// 2. Instructions for this lift, then the live camera with up to 3 cues and a rep counter.
/// 3. A hint on where to stand replaces the cues when the body is not seen well (FR-025).
/// 4. "Stop" saves the summary (never any image) and opens [FormSummaryScreen].
class FormCheckScreen extends ConsumerWidget {
  const FormCheckScreen({super.key, required this.exerciseSlug});

  final String exerciseSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(formCheckGateProvider(exerciseSlug)).when(
          loading: () => const _Frame(child: Center(child: CircularProgressIndicator())),
          error: (_, __) => _Notice(text: l.formCheckNotSupported),
          data: (g) {
            if (!g.supported) return _Notice(text: l.formCheckNotSupported);
            if (!g.access.allowed) {
              return _Notice(
                icon: TekIcons.lock,
                text: l.formCheckFreeTryUsed,
                // Free users only reach this view; the gate opens the paywall on tap.
                action: ProGateWidget(
                  feature: PaywallFeature.formCheck,
                  child: ElevatedButton(onPressed: () {}, child: Text(l.formCheckUnlock)),
                ),
              );
            }
            return _LiveFormCheck(exerciseSlug: exerciseSlug, liftKey: g.liftKey!, access: g.access);
          },
        );
  }
}

AppBar _bar(BuildContext context) {
  final l = AppLocalizations.of(context);
  return AppBar(
    title: Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: Text(l.formCheckTitle)),
      const SizedBox(width: 8),
      const BetaBadge(),
    ]),
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: _bar(context), body: SafeArea(child: child));
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.icon = TekIcons.videocam, this.action});
  final String text;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => _Frame(
        child: EmptyState(icon: icon, title: AppLocalizations.of(context).formCheckTitle, text: text, action: action),
      );
}

class _LiveFormCheck extends ConsumerStatefulWidget {
  const _LiveFormCheck({required this.exerciseSlug, required this.liftKey, required this.access});

  final String exerciseSlug;
  final String liftKey;
  final FormCheckAccess access;

  @override
  ConsumerState<_LiveFormCheck> createState() => _LiveFormCheckState();
}

class _LiveFormCheckState extends ConsumerState<_LiveFormCheck> {
  /// Cues stay up at least this long, so a one-frame cue can still be read.
  static const _cueHold = Duration(milliseconds: 1500);

  /// The camera the user chose last, kept for the next set.
  static CameraLensDirection _lens = CameraLensDirection.front;

  FormCheckService? _service;
  StreamSubscription<FrameOutcome>? _outcomes;
  bool _starting = false;
  bool _cameraFailed = false;
  bool _stopping = false;
  int _repCount = 0;
  PositionHint? _hint;

  /// The last set ended without a rep: the guide says so.
  bool _noReps = false;
  List<FormCue> _cues = const [];
  DateTime _cuesShownAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The joints now, and until when "Depth good" stays up.
  final _body = ValueNotifier<BodyPoints?>(null);
  DateTime _deepUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _body.dispose();
    _outcomes?.cancel();
    unawaited(_service?.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final cameras = await ref.read(formCheckCamerasProvider.future);
      final service = FormCheckService(cameras: cameras, lens: _lens);
      _service = service;
      _outcomes = service.outcomes.listen(_onOutcome);
      await service.startSession(liftKey: widget.liftKey);
      if (mounted) setState(() => _starting = false);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _switchCamera() async {
    final service = _service;
    if (service == null || _starting || _stopping) return;
    setState(() => _starting = true);
    try {
      await service.switchCamera();
      _lens = service.lens;
      if (mounted) setState(() => _starting = false);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  void _onOutcome(FrameOutcome o) {
    if (!mounted) return;
    final now = DateTime.now();
    _body.value = o.body == null ? null : _body.value?.towards(o.body!) ?? o.body;
    if (o.deep) _deepUntil = now.add(const Duration(milliseconds: 700));
    setState(() {
      _repCount = o.repCount;
      _hint = o.hint;
      if (o.cues.isNotEmpty) {
        _cues = o.cues;
        _cuesShownAt = now;
      } else if (now.difference(_cuesShownAt) > _cueHold) {
        _cues = const [];
      }
    });
  }

  Future<void> _stop() async {
    final service = _service;
    if (service == null || _stopping) return;
    setState(() => _stopping = true);
    final language = Localizations.localeOf(context).languageCode;
    final summary = await service.stopSession(language: language);
    if (summary.repCount == 0) {
      // Nothing to score: back to the instructions.
      await _outcomes?.cancel();
      await service.dispose();
      if (!mounted) return;
      setState(() {
        _service = null;
        _stopping = false;
        _noReps = true;
        _hint = null;
        _cues = const [];
      });
      return;
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) {
      final workout = ref.read(workoutControllerProvider);
      await ref.read(formCheckRepositoryProvider).saveSession(
            userId: userId,
            exerciseSlug: widget.exerciseSlug,
            summary: summary,
            wasFreeTry: widget.access.wasFreeTry,
            workoutLogId: workout.isWorkoutActive ? workout.workoutLogId : null,
          );
      ref.invalidate(formCheckGateProvider(widget.exerciseSlug));
    }
    if (mounted) context.pushReplacement('/form-check/${widget.exerciseSlug}/summary', extra: summary);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = _service?.cameraController;
    if (_cameraFailed) return _Notice(text: l.formCheckNoCamera);
    if (_service == null) {
      return _PlacementGuide(
          liftKey: widget.liftKey,
          freeTry: widget.access.wasFreeTry,
          noReps: _noReps,
          onStart: _starting ? null : _start);
    }
    final lang = Localizations.localeOf(context).languageCode, fr = lang == 'fr';
    final exercise = ref.watch(exercisesProvider).value?.where((e) => e.slug == widget.exerciseSlug).firstOrNull;
    final planned = _plannedReps();
    final front = PoseAnalyzer.viewFor(widget.liftKey) == BodyView.front;
    // Where to stand comes first: until that is right, the cues cannot be trusted.
    final lines = switch (_hint) {
      PositionHint.standStill => [l.formCheckHintStandStill],
      PositionHint.notVisible => [l.formCheckHintNotVisible],
      PositionHint.faceCamera => [l.formCheckHintFace],
      PositionHint.turnSideOn => [l.formCheckHintSide],
      null => [
          for (final cue in _cues.take(3))
            if (cue.key != 'adjust_lighting') fr ? cue.textFr : cue.textEn
        ],
    };
    return Theme(
      data: AppTheme.dark,
      child: LightStatusBar(
        child: Builder(builder: (context) {
          final c = context.c;
          return Scaffold(
            backgroundColor: Palette.carbon,
            body: Stack(fit: StackFit.expand, children: [
              if (controller != null && controller.value.isInitialized) _Preview(controller),
              const Shade(stops: [0, .34, .74, .88], shade: [.8, .1, 0, .9]),
              if (controller != null && controller.value.isInitialized)
                ExcludeSemantics(
                  child: ValueListenableBuilder(
                    valueListenable: _body,
                    builder: (context, body, _) => BodyOverlay(
                      body: body,
                      view: front ? BodyView.front : BodyView.side,
                      liftKey: widget.liftKey,
                      aspect: controller.value.aspectRatio,
                      tag: DateTime.now().isBefore(_deepUntil) ? l.formCheckDepthGood : null,
                    ),
                  ),
                ),
              if (_starting) const Center(child: CircularProgressIndicator()),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 1, 20, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      RoundButton(
                          icon: TekIcons.back,
                          label: l.formCheckStop,
                          onPhoto: true,
                          onPressed: _stopping ? null : () => context.pop()),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          LookGlyph(LookIcons.lock, color: c.text),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(l.formCheckStays,
                                style: context.t.labelLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (_service!.canSwitchCamera)
                          RoundButton(
                              icon: TekIcons.switchCamera,
                              label: l.formCheckSwitchCamera,
                              onPhoto: true,
                              onPressed: _starting || _stopping ? null : _switchCamera),
                        const SizedBox(height: 8),
                        const BetaBadge(),
                      ]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          if (exercise != null)
                            Text(fr ? exercise.nameFr : exercise.nameEn,
                                textAlign: TextAlign.right,
                                style: AppText.title(24, color: c.text, width: 75, height: 1)),
                          const SizedBox(height: 10),
                          // Read from two metres away: the number is as large as it can be.
                          Semantics(
                            label: l.formCheckReps(_repCount),
                            liveRegion: true,
                            excludeSemantics: true,
                            child: MediaQuery.withNoTextScaling(
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                          planned == null ? l.formCheckRepsShort(_repCount) : l.formCheckRepOf(planned),
                                          textAlign: TextAlign.right,
                                          style: AppText.number(20, color: c.text).copyWith(height: 1.1)),
                                    ),
                                    const SizedBox(width: 10),
                                    Text('$_repCount', style: AppText.figure(132, color: c.text, height: .8)),
                                  ]),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                    const Spacer(),
                    if (lines.isNotEmpty)
                      Semantics(
                        liveRegion: true,
                        child: Container(
                          color: Palette.chalk,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Row(children: [
                            const LookGlyph(LookIcons.rise, color: Palette.carbon),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                for (final (i, text) in lines.indexed) ...[
                                  if (i > 0) const SizedBox(height: 6),
                                  Text(text,
                                      style: context.t.titleMedium!.copyWith(
                                          fontSize: 18,
                                          height: 1.25,
                                          fontWeight: FontWeight.w700,
                                          color: Palette.carbon)),
                                ],
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    const SizedBox(height: 14),
                    MainButton(
                        key: const ValueKey('finish-form-set'),
                        label: l.formCheckFinishSet,
                        onPressed: _starting || _stopping ? null : _stop),
                  ]),
                ),
              ),
            ]),
          );
        }),
      ),
    );
  }

  /// The reps planned for this exercise in the workout that is running.
  int? _plannedReps() {
    final workout = ref.watch(workoutControllerProvider);
    if (!workout.isWorkoutActive || workout.sessionId == null) return null;
    final LiveSession? session = ref.watch(liveSessionProvider(workout.sessionId!)).value;
    return session?.exercises.where((e) => e.slug == widget.exerciseSlug).firstOrNull?.repsMax;
  }
}

/// The camera image over the whole screen, never stretched: head to feet always show, and only
/// the sides are cut.
class _Preview extends StatelessWidget {
  const _Preview(this.controller);
  final CameraController controller;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: 300, height: 300 * controller.value.aspectRatio, child: CameraPreview(controller)),
        ),
      );
}

/// What to do for an accurate check, for this lift, before the camera opens.
class _PlacementGuide extends StatelessWidget {
  const _PlacementGuide({required this.liftKey, required this.freeTry, required this.noReps, required this.onStart});
  final String liftKey;
  final bool freeTry, noReps;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final front = PoseAnalyzer.viewFor(liftKey) == BodyView.front;
    // Lying down, the body is wider than an upright phone sees from two metres.
    final metres = const {'bench_press', 'hip_thrust', 'push_up'}.contains(liftKey) ? 3 : 2;
    return DockedPage(
      appBar: _bar(context),
      gap: 12,
      dock: [MainButton(label: l.formCheckStartButton, chevrons: true, onPressed: onStart)],
      children: [
        if (noReps)
          CoachNote(title: l.formCheckNoReps, text: freeTry ? l.formCheckNoRepsText : l.formCheckNoRepsTextPro),
        Semantics(header: true, child: Text(l.formCheckPlacementTitle, style: context.t.headlineMedium)),
        if (freeTry) Text(l.formCheckFreeTryNote, style: context.t.bodyMedium),
        Semantics(
          label: front ? l.formCheckPlacementLabelFront(metres) : l.formCheckPlacementLabelSide(metres),
          image: true,
          excludeSemantics: true,
          child: Container(
            height: front ? 270 : 210,
            color: context.c.group,
            padding: const EdgeInsets.all(20),
            // The steps below repeat the distance as normal, scaling text.
            child: MediaQuery.withNoTextScaling(
              child: Stack(children: [
                if (front)
                  const Positioned(right: 24, top: 0, child: MuscleFigure(view: FigureView.front, height: 180)),
                Positioned.fill(
                    child: CustomPaint(painter: front ? _DistancePainter(context.c) : _FromAbovePainter(context.c))),
                if (!front) Text(l.formCheckFromAbove, style: context.t.bodySmall),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(l.formCheckMetres(metres), style: context.t.titleMedium),
                ),
              ]),
            ),
          ),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TekIcon(TekIcons.lock, size: 16, color: context.c.text2),
          const SizedBox(width: 8),
          Expanded(child: Text(l.formCheckPrivacy, style: context.t.bodyMedium)),
        ]),
        TekGroup(inset: 56, children: [
          _Step(
              icon: TekIcons.devicePhonePortrait,
              title: l.formCheckStepPhone,
              text: liftKey == 'bench_press' ? l.formCheckStepPhoneBench : l.formCheckStepPhoneText),
          _Step(
              icon: TekIcons.arrowLeftRight, title: l.formCheckStepDistance(metres), text: l.formCheckStepDistanceText),
          _Step(
              icon: TekIcons.person,
              title: front ? l.formCheckStepFront : l.formCheckStepSide,
              text: front ? l.formCheckStepFrontText : l.formCheckStepSideText),
          _Step(icon: TekIcons.sunMax, title: l.formCheckStepLight, text: l.formCheckStepLightText),
          _Step(
              icon: TekIcons.arrowUpArrowDown,
              title: l.formCheckStepMove,
              text: switch (liftKey) {
                'squat' => l.formCheckMoveSquat,
                'lunge' => l.formCheckMoveLunge,
                'deadlift' => l.formCheckMoveDeadlift,
                'row' => l.formCheckMoveRow,
                'overhead_press' => l.formCheckMovePress,
                'bench_press' => l.formCheckMoveBench,
                'hip_thrust' => l.formCheckMoveHipThrust,
                _ => l.formCheckMovePushUp,
              }),
        ]),
        Text(l.formCheckBetaNote, style: context.t.bodySmall),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title, text;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TekIcon(icon, size: 24, color: context.c.tint),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.t.titleMedium),
                const SizedBox(height: 2),
                Text(text, style: context.t.bodyMedium),
              ]),
            ),
          ]),
        ),
      );
}

/// The phone on the floor, its view of the body and the distance between them.
class _DistancePainter extends CustomPainter {
  const _DistancePainter(this.c);
  final TekColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const floor = 186.0;
    final line = Paint()
      ..color = c.text2
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final bodyX = size.width - 24 - 180 * 200 / 440 / 2;
    canvas.drawLine(const Offset(0, floor), Offset(size.width, floor), line);
    final view = Paint()
      ..color = c.tint
      ..strokeWidth = 2;
    for (final end in [Offset(bodyX, 6), Offset(bodyX, floor - 6)]) {
      const from = Offset(46, floor - 42);
      final delta = end - from, steps = (delta.distance / 11).floor();
      for (var i = 0; i < steps; i++) {
        canvas.drawLine(from + delta * (i / steps), from + delta * ((i + 0.5) / steps), view);
      }
    }
    canvas
      ..save()
      ..translate(30, floor)
      ..rotate(-0.17)
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -60, 30, 60), const Radius.circular(2)),
          Paint()..color = c.tint)
      ..restore()
      ..drawLine(const Offset(30, floor + 18), Offset(bodyX, floor + 18), line)
      ..drawLine(const Offset(30, floor + 12), const Offset(30, floor + 24), line)
      ..drawLine(Offset(bodyX, floor + 12), Offset(bodyX, floor + 24), line);
  }

  @override
  bool shouldRepaint(_DistancePainter old) => old.c != c;
}

/// Side-on lifts from above: the phone's view reaches a shoulder, not the chest.
class _FromAbovePainter extends CustomPainter {
  const _FromAbovePainter(this.c);
  final TekColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 76.0;
    final bodyX = size.width - 76;
    final view = Paint()
      ..color = c.tint
      ..strokeWidth = 2;
    for (final end in [Offset(bodyX, y - 52), Offset(bodyX, y + 52)]) {
      const from = Offset(34, y);
      final delta = end - from, steps = (delta.distance / 11).floor();
      for (var i = 0; i < steps; i++) {
        canvas.drawLine(from + delta * (i / steps), from + delta * ((i + 0.5) / steps), view);
      }
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(26, y), width: 9, height: 32), const Radius.circular(1)),
        Paint()..color = c.tint);
    // Shoulders in line with the camera, head on top, nose pointing across its view.
    final body = Paint()..color = c.text2;
    canvas
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(bodyX, y), width: 82, height: 28), const Radius.circular(14)),
          body)
      ..drawPath(
          Path()
            ..moveTo(bodyX - 7, y - 16)
            ..lineTo(bodyX, y - 27)
            ..lineTo(bodyX + 7, y - 16)
            ..close(),
          Paint()..color = c.text)
      ..drawCircle(Offset(bodyX, y), 18, Paint()..color = c.text);
    final line = Paint()
      ..color = c.text2
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(26, y + 62), Offset(bodyX, y + 62), line)
      ..drawLine(const Offset(26, y + 56), const Offset(26, y + 68), line)
      ..drawLine(Offset(bodyX, y + 56), Offset(bodyX, y + 68), line);
  }

  @override
  bool shouldRepaint(_FromAbovePainter old) => old.c != c;
}
