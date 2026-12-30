import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/equipment.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../settings/domain/settings_service.dart';
import '../domain/onboarding_controller.dart';
import 'quiz_steps.dart';

/// Onboarding quiz (FR-001, T039, T221): goal, level, days and length, equipment, focus muscles,
/// sore areas and known lifts. The last three can be skipped.
class OnboardingQuizScreen extends ConsumerStatefulWidget {
  const OnboardingQuizScreen({super.key, this.editProfile = false});

  /// Training preferences (FR-046, T131): the saved answers as a list, each opening its own
  /// question. Saves instead of building a plan, then offers to rebuild. The active plan is
  /// untouched until confirmed.
  final bool editProfile;

  @override
  ConsumerState<OnboardingQuizScreen> createState() => _OnboardingQuizScreenState();
}

class _OnboardingQuizScreenState extends ConsumerState<OnboardingQuizScreen> {
  int _step = 0;
  bool _saving = false;
  String _unit = 'kg';

  static const _optional = {4, 5, 6};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.editProfile) {
        _prefill();
      } else if (mounted && ref.read(onboardingControllerProvider).language == null) {
        // The language chosen on the welcome screen, or the phone's.
        final code = Localizations.localeOf(context).languageCode;
        ref.read(onboardingControllerProvider.notifier).setLanguage(code == 'fr' ? 'fr' : 'en');
      }
    });
  }

  Future<void> _prefill() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final db = ref.read(appDatabaseProvider);
    final user = await (db.select(db.users)..where((u) => u.id.equals(userId))).getSingleOrNull();
    if (user == null || !mounted) return;
    List<T> list<T>(String? json) => json == null ? const [] : (jsonDecode(json) as List).cast<T>();
    final strength = <String, ({double weightKg, int reps})>{};
    if (user.strengthEstimates case final raw?) {
      for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map<String, dynamic>).entries) {
        final m = value as Map<String, dynamic>;
        strength[key] = (weightKg: (m['weight_kg'] as num).toDouble(), reps: (m['reps'] as num).toInt());
      }
    }
    ref.read(onboardingControllerProvider.notifier).prefill(
          goal: user.goal,
          level: user.level,
          daysPerWeek: user.daysPerWeek,
          trainingDays: list(user.trainingDays),
          sessionLengthMin: user.sessionLengthMin,
          equipment: list(user.equipment),
          limitations: list(user.limitations),
          focusMuscles: list(user.focusMuscles),
          limitationsNote: user.limitationsNote,
          strength: strength,
        );
    setState(() => _unit = user.unit);
  }

  /// Saves the answers, then offers to rebuild the plan (never automatically).
  Future<void> _saveEdits() async {
    final settings = ref.read(settingsServiceProvider);
    if (settings == null) return;
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await settings.saveProfile(ref.read(onboardingControllerProvider.notifier).editableProfileRow());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    final regenerate = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(l.settingsRegeneratePlan),
        content: Text(l.profileEditRegenerateBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.profileEditNotNow)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.settingsRegenerateConfirm)),
        ],
      ),
    );
    if (regenerate == true) {
      try {
        await settings.regeneratePlan();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.settingsRegenerateDone)));
      } on Object {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.settingsRegenerateFailed)));
      }
    }
    if (mounted) context.canPop() ? context.pop() : context.go('/settings');
  }

  void _next() {
    if (_step < OnboardingState.stepCount - 1) {
      setState(() => _step++);
    } else {
      ref.read(onboardingControllerProvider.notifier).submit();
      context.go('/onboarding/generating');
    }
  }

  void _openStep(int step) => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _SingleQuestion(step: step, unit: _unit)),
      );

  @override
  Widget build(BuildContext context) => widget.editProfile ? _preferences(context) : _quiz(context);

  Widget _quiz(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(onboardingControllerProvider);
    const total = OnboardingState.stepCount;
    final last = _step == total - 1;
    final (title, body) = quizHeading(l, _step);
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step--);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: _step == 0
              ? null
              : Center(
                  child: SlantIconButton(
                    icon: LookIcons.back,
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => setState(() => _step--),
                  ),
                ),
          leadingWidth: 72,
          title: SizedBox(
              width: 190, child: ProgressLine((_step + 1) / total, semanticLabel: l.quizProgress(_step + 1, total))),
          actions: [
            if (_optional.contains(_step)) TextButton(onPressed: _next, child: Text(l.skipButton)),
          ],
        ),
        bottomNavigationBar: Dock(children: [
          MainButton(
            onPressed: state.canProceed(_step) ? _next : null,
            chevrons: last,
            label: last
                ? l.quizBuildPlan
                : _step == 4 && state.focusMuscles.isNotEmpty
                    ? l.quizFocusCount(state.focusMuscles.length)
                    : l.quizNext,
          ),
        ]),
        body: _QuestionBody(key: ValueKey(_step), title: title, body: body, child: QuizStep(step: _step, unit: _unit)),
      ),
    );
  }

  Widget _preferences(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final s = ref.watch(onboardingControllerProvider);
    final kit = s.equipment.where((e) => e != kBodyweight).length;
    return LookPage(
      leading: RoundButton(
          icon: TekIcons.xmark,
          iconSize: 17,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => context.canPop() ? context.pop() : context.go('/settings')),
      title: l.trainingTitle,
      dock: Dock(children: [MainButton(label: l.profileEditSave, onPressed: _saving ? null : _saveEdits)]),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PhotoStrip(
                image: LookPhoto.asset('plates'),
                height: 150,
                onTap: () => _openStep(0),
                child: _Answer(label: l.trainingGoal, value: s.goal == null ? '' : goalLabel(l, s.goal!), large: true),
              ),
              const SizedBox(height: 12),
              _DaysCard(label: l.trainingDays, days: s.trainingDays, onTap: () => _openStep(2)),
              const SizedBox(height: 12),
              _TilePair(
                _Tile(
                    icon: TekIcons.chartBar,
                    label: l.trainingLevel,
                    value: s.level == null ? '' : levelLabel(l, s.level!),
                    onTap: () => _openStep(1)),
                _Tile(
                    icon: TekIcons.timer,
                    label: l.trainingTime,
                    value: l.quizMinutes(s.sessionLengthMin),
                    onTap: () => _openStep(2)),
              ),
              const SizedBox(height: 12),
              _FocusCard(
                label: l.trainingFocus,
                value: s.focusMuscles.isEmpty
                    ? l.trainingNone
                    : s.focusMuscles.map((g) => muscleGroupLabel(g, lang)).join(', '),
                groups: s.focusMuscles,
                onTap: () => _openStep(4),
              ),
              const SizedBox(height: 12),
              _TilePair(
                _Tile(
                    icon: TekIcons.squareGrid2x2,
                    label: l.trainingEquipment,
                    value: l.trainingEquipmentCount(kit),
                    onTap: () => _openStep(3)),
                _Tile(
                    icon: TekIcons.rosette,
                    label: l.trainingLifts,
                    value: l.trainingLiftsCount(s.strength.length),
                    onTap: () => _openStep(6)),
              ),
              const SizedBox(height: 12),
              TekGroup(footer: l.trainingNote, children: [
                TekRow(
                    leading: const IconBadge(TekIcons.bandage),
                    title: l.trainingCareful,
                    value: s.limitations.isEmpty
                        ? l.quizLimitationsNothing
                        : s.limitations.map((t) => limitationLabel(l, t)).join(', '),
                    onTap: () => _openStep(5)),
              ]),
            ])),
      ),
    );
  }
}

/// A saved answer: its name, then the answer itself in large type.
class _Answer extends StatelessWidget {
  const _Answer({required this.label, required this.value, this.large = false});
  final String label, value;
  final bool large;

  @override
  Widget build(BuildContext context) => Builder(
        builder: (context) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: context.t.bodyMedium!.copyWith(color: context.c.text2)),
          const SizedBox(height: 4),
          Text(value, style: large ? context.t.headlineMedium : context.t.titleLarge),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.value, required this.onTap});
  final IconData icon;
  final String label, value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          IconBadge(icon, size: 38),
          const SizedBox(height: 14),
          _Answer(label: label, value: value),
        ]),
      );
}

/// Two tiles side by side, equally tall; one above the other when the text is large.
class _TilePair extends StatelessWidget {
  const _TilePair(this.a, this.b);
  final Widget a, b;

  @override
  Widget build(BuildContext context) => MediaQuery.textScalerOf(context).scale(16) > 22
      ? Column(children: [a, const SizedBox(height: 12), b])
      : IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ]));
}

/// The week with the training days filled in.
class _DaysCard extends StatelessWidget {
  const _DaysCard({required this.label, required this.days, required this.onTap});
  final String label;
  final List<int> days;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final names = weekdayShort(AppLocalizations.of(context));
    return Panel(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: context.t.bodyMedium!.copyWith(color: c.text2)),
        const SizedBox(height: 12),
        Semantics(
          label: days.map((d) => names[d - 1]).join(', '),
          excludeSemantics: true,
          child: Row(children: [
            for (var d = 1; d <= 7; d++) ...[
              if (d > 1) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration:
                      ShapeDecoration(color: days.contains(d) ? c.tint : c.fill, shape: const SlantBorder(cut: 7)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(names[d - 1],
                        style: context.t.labelLarge!.copyWith(color: days.contains(d) ? c.on : c.text2)),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// The muscles that get extra work, shown on the body.
class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.label, required this.value, required this.groups, required this.onTap});
  final String label, value;
  final List<String> groups;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        child: Row(children: [
          Expanded(child: _Answer(label: label, value: value)),
          const SizedBox(width: 12),
          for (final view in FigureView.values)
            MuscleFigure(view: view, height: 150, groupLevels: {for (final g in groups) g: 3}),
        ]),
      );
}

/// One question on its own, opened from Training preferences.
class _SingleQuestion extends ConsumerWidget {
  const _SingleQuestion({required this.step, required this.unit});
  final int step;
  final String unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final (title, body) = quizHeading(l, step);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 72,
        leading: Center(
          child: SlantIconButton(
              icon: LookIcons.back,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.pop(context)),
        ),
      ),
      bottomNavigationBar: Dock(children: [MainButton(label: l.doneButton, onPressed: () => Navigator.pop(context))]),
      body: _QuestionBody(title: title, body: body, child: QuizStep(step: step, unit: unit)),
    );
  }
}

class _QuestionBody extends StatelessWidget {
  const _QuestionBody({super.key, required this.title, required this.body, required this.child});
  final String title, body;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FitTitle(title, size: 56, stackedSize: 50, maxLines: 3),
            const SizedBox(height: 10),
            Text(body, style: context.t.bodyLarge!.copyWith(color: context.c.text2)),
            const SizedBox(height: 20),
            child,
          ]),
        ),
      );
}
