import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../auth/data/user_profile_provider.dart';
import '../domain/onboarding_controller.dart';

class PlanGenerationScreen extends ConsumerStatefulWidget {
  const PlanGenerationScreen({super.key, this.upgrade = false});

  /// True right after a trial started during onboarding: regenerate as an AI plan, then
  /// show the plan instead of the trial offer (FR-004).
  final bool upgrade;

  @override
  ConsumerState<PlanGenerationScreen> createState() => _PlanGenerationScreenState();
}

class _PlanGenerationScreenState extends ConsumerState<PlanGenerationScreen> {
  static const _timeout = Duration(seconds: 35);
  bool _timedOut = false;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    if (widget.upgrade) {
      Future.microtask(() => ref.read(onboardingControllerProvider.notifier).upgradeToAiPlan());
    }
    _startTimeout();
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(_timeout, () {
      if (mounted && ref.read(onboardingControllerProvider).isLoading) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _retry() {
    setState(() => _timedOut = false);
    _startTimeout();
    final controller = ref.read(onboardingControllerProvider.notifier);
    widget.upgrade ? controller.upgradeToAiPlan() : controller.submit();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(onboardingControllerProvider);

    // The server always returns a plan (FR-003b); errors here are network/auth failures.
    ref.listen(onboardingControllerProvider, (previous, next) {
      if (widget.upgrade) {
        if (next.upgradeResult != null && previous?.upgradeResult == null) context.go('/plan');
        return;
      }
      if (next.result != null && previous?.result == null) {
        ref.invalidate(userProfileProvider); // the profile now exists → router leaves onboarding
        // Copy the answers to the device, where Settings, workouts and swaps read them.
        final userId = ref.read(currentUserIdProvider);
        if (userId != null) unawaited(ref.read(profileSyncServiceProvider).pull(userId));
        context.go('/onboarding/ready');
      }
    });

    final retry = SmallButton(label: l.commonTryAgain, primary: true, onPressed: _retry);
    return Scaffold(
      body: SafeArea(
        child: _timedOut
            ? EmptyState(
                icon: CupertinoIcons.wifi_slash, title: l.planGenSlow, text: l.planGenAnswersKept, action: retry)
            : state.error != null
                ? EmptyState(
                    icon: CupertinoIcons.wifi_slash, title: l.planGenFailed, text: l.planGenAnswersKept, action: retry)
                : _Building(state: state),
      ),
    );
  }
}

class _Building extends StatelessWidget {
  const _Building({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final steps = [
      l.buildStepRead,
      l.buildStepFit(state.daysPerWeek, state.sessionLengthMin),
      l.buildStepSafe,
      l.buildStepWeights,
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const BarbellDrawing(weight: 140, height: 96),
          const SizedBox(height: 28),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(l.generatingPlanTitle, style: context.t.headlineMedium, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 6),
          Text(l.generatingPlanSubtitle, style: context.t.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          const LinearProgressIndicator(minHeight: 6, borderRadius: BorderRadius.all(Radius.circular(3))),
          const SizedBox(height: 20),
          TekGroup(children: [
            for (final s in steps) TekRow(title: s, leading: Icon(CupertinoIcons.circle_fill, size: 8, color: c.text2)),
          ]),
        ]),
      ),
    );
  }
}
