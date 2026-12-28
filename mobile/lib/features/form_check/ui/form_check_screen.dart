import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/form_check/cue_engine.dart';
import '../../../shared/services/form_check/form_check_pipeline.dart';
import '../../../shared/services/form_check/form_check_service.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../../workout/domain/workout_controller.dart';
import '../data/form_check_repository.dart';
import '../domain/form_check_free_try_service.dart';
import '../domain/form_check_gate.dart';
import 'beta_badge.dart';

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
/// 2. Guided phone placement, then the live camera with up to 3 cues and a rep counter.
/// 3. "Adjust lighting" replaces cues when tracking confidence is low (FR-025).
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
                icon: CupertinoIcons.lock,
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
  const _Notice({required this.text, this.icon = CupertinoIcons.videocam, this.action});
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

  FormCheckService? _service;
  StreamSubscription<FrameOutcome>? _outcomes;
  bool _starting = false;
  bool _cameraFailed = false;
  bool _stopping = false;
  int _repCount = 0;
  List<FormCue> _cues = const [];
  DateTime _cuesShownAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _outcomes?.cancel();
    unawaited(_service?.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final cameras = await ref.read(formCheckCamerasProvider.future);
      final service = FormCheckService(cameras: cameras);
      _service = service;
      _outcomes = service.outcomes.listen(_onOutcome);
      await service.startSession(liftKey: widget.liftKey);
      if (mounted) setState(() => _starting = false);
    } on Object {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  void _onOutcome(FrameOutcome o) {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      _repCount = o.repCount;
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
    final userId = ref.read(currentUserIdProvider);
    // A set where nothing was tracked does not use up the free try.
    if (userId != null && summary.repCount > 0) {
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
      return _PlacementGuide(freeTry: widget.access.wasFreeTry, onStart: _starting ? null : _start);
    }
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    const white = Colors.white;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (controller != null && controller.value.isInitialized) CameraPreview(controller),
        if (_starting) const Center(child: CircularProgressIndicator(color: white)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                RoundButton(
                    icon: CupertinoIcons.xmark,
                    label: l.formCheckStop,
                    onPhoto: true,
                    onPressed: _stopping ? null : () => context.pop()),
                const Spacer(),
                const BetaBadge(),
              ]),
              // Read from two metres away: the number is as large as it can be.
              Semantics(
                label: l.formCheckReps(_repCount),
                excludeSemantics: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$_repCount',
                      style: AppText.hero(112, color: white)
                          .copyWith(shadows: const [Shadow(blurRadius: 14, color: Colors.black)])),
                  Text(l.formCheckRepsShort(_repCount),
                      style: context.t.headlineSmall!
                          .copyWith(color: white, shadows: const [Shadow(blurRadius: 14, color: Colors.black)])),
                ]),
              ),
              const Spacer(),
              for (final cue in _cues.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration:
                          BoxDecoration(color: const Color(0xDB0D0B0A), borderRadius: BorderRadius.circular(22)),
                      child: Text(
                          cue.key == 'adjust_lighting' ? l.formCheckAdjustLighting : (fr ? cue.textFr : cue.textEn),
                          style: context.t.headlineSmall!.copyWith(color: white)),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                  key: const ValueKey('finish-form-set'),
                  onPressed: _starting || _stopping ? null : _stop,
                  child: Text(l.formCheckFinishSet)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _PlacementGuide extends StatelessWidget {
  const _PlacementGuide({required this.freeTry, required this.onStart});
  final bool freeTry;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DockedPage(
      appBar: _bar(context),
      gap: 12,
      dock: [ElevatedButton(onPressed: onStart, child: Text(l.formCheckStartButton))],
      children: [
        Semantics(
          label: l.formCheckPlacementLabel,
          image: true,
          excludeSemantics: true,
          child: Container(
            height: 320,
            decoration: BoxDecoration(color: context.c.group, borderRadius: BorderRadius.circular(24)),
            padding: const EdgeInsets.all(20),
            child: Stack(children: [
              const Positioned(right: 24, top: 0, child: MuscleFigure(view: FigureView.front, height: 230)),
              Positioned.fill(child: CustomPaint(painter: _DistancePainter(context.c))),
              Align(
                alignment: Alignment.bottomCenter,
                child: Text(l.formCheckTwoMetres, style: context.t.titleMedium),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 4),
        Semantics(header: true, child: Text(l.formCheckPlacementTitle, style: context.t.headlineMedium)),
        Text(l.formCheckPlacementInstructions, style: context.t.bodyLarge),
        if (freeTry) Text(l.formCheckFreeTryNote, style: context.t.titleMedium),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(CupertinoIcons.lock, size: 16, color: context.c.text2),
          const SizedBox(width: 8),
          Expanded(child: Text(l.formCheckPrivacy, style: context.t.bodyMedium)),
        ]),
        Text(l.formCheckBetaNote, style: context.t.bodySmall),
      ],
    );
  }
}

/// The phone on the floor, its view of the body and the distance between them.
class _DistancePainter extends CustomPainter {
  const _DistancePainter(this.c);
  final TekColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const floor = 236.0;
    final line = Paint()
      ..color = c.text2
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final bodyX = size.width - 24 - 230 * 200 / 440 / 2;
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
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -60, 30, 60), const Radius.circular(6)),
          Paint()..color = c.tint)
      ..restore()
      ..drawLine(const Offset(30, floor + 18), Offset(bodyX, floor + 18), line)
      ..drawLine(const Offset(30, floor + 12), const Offset(30, floor + 24), line)
      ..drawLine(Offset(bodyX, floor + 12), Offset(bodyX, floor + 24), line);
  }

  @override
  bool shouldRepaint(_DistancePainter old) => old.c != c;
}
