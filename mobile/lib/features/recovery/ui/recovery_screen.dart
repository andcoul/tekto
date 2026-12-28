// Muscle recovery (FR-051, Pro): body map, next workout's muscles, every other muscle.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../workout/domain/live_session.dart';
import '../../workout/domain/workout_providers.dart';
import '../data/local_training_history.dart';
import '../domain/recovery.dart';

/// Map level for a recovery %: 3 = needs rest, 0 = fresh.
int recoveryLevel(int percent) => percent >= 100 ? 0 : (percent >= 88 ? 1 : (percent >= 75 ? 2 : 3));

Map<String, int> recoveryLevels(Map<String, MuscleRecovery> r) => {
      for (final e in r.entries)
        if (!e.value.ready) e.key: recoveryLevel(e.value.percent)
    };

/// Muscle groups of today's session, from the session's library muscles.
List<String> nextWorkoutGroups(TodayStatus? today) => switch (today) {
      TrainingDay(:final muscleGroups) => [
          for (final g in kMuscleGroups)
            if (muscleGroups.any((m) => muscleGroupOf(m) == g || m == g)) g,
        ],
      _ => const [],
    };

class RecoveryScreen extends ConsumerWidget {
  const RecoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final rec = ref.watch(recoveryProvider).value ?? const {};
    final next = nextWorkoutGroups(ref.watch(todayStatusProvider).value);
    final levels = recoveryLevels(rec);
    final others = [
      ...rec.keys.where((g) => !next.contains(g)),
      ...kMuscleGroups.where((g) => !next.contains(g) && !rec.containsKey(g)),
    ];
    final tired = rec.values.where((r) => !r.ready).toList()..sort((a, b) => a.percent.compareTo(b.percent));
    final still = tired.map((r) => r.group).where((g) => !next.contains(g)).toList();
    final fresh = others.where((g) => !still.contains(g)).toList();
    final c = context.c;
    final blocking = next.isEmpty ? tired.map((r) => r.group) : next.where((g) => !(rec[g]?.ready ?? true));
    final title = blocking.isEmpty
        ? l.recoveryHeadReady
        : l.recoveryHeadTired(blocking.take(2).map((g) => muscleGroupLabel(g, lang)).join(', '));

    return Scaffold(
      appBar: AppBar(leading: const TekBack()),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
        Semantics(header: true, child: Text(title, style: context.t.headlineLarge)),
        const SizedBox(height: 16),
        Panel(
          child: Column(children: [
            FittedBox(
              child: Row(children: [
                MuscleFigure(view: FigureView.front, groupLevels: levels, height: 270, semanticLabel: l.recoveryTitle),
                const SizedBox(width: 32),
                ExcludeSemantics(child: MuscleFigure(view: FigureView.back, groupLevels: levels, height: 270)),
              ]),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 16, runSpacing: 6, alignment: WrapAlignment.center, children: [
              KeySwatch(color: c.body[3], label: l.recoveryLegendRest),
              KeySwatch(color: c.body[2], label: l.recoveryLegendRecovering),
              KeySwatch(color: c.body[0], label: l.recoveryReady),
            ]),
          ]),
        ),
        if (next.isNotEmpty) ...[
          const SizedBox(height: 24),
          TekGroup(header: l.recoveryNext, inset: 76, children: [
            for (final g in next) RecoveryRow(group: g, recovery: rec[g], lang: lang),
          ]),
        ],
        if (still.isNotEmpty) ...[
          const SizedBox(height: 24),
          TekGroup(header: l.recoveryStill, inset: 76, children: [
            for (final g in still) RecoveryRow(group: g, recovery: rec[g], lang: lang),
          ]),
        ],
        const SizedBox(height: 24),
        TekGroup(header: l.recoveryOther, footer: l.recoveryExplain, inset: 76, children: [
          for (final g in fresh) RecoveryRow(group: g, recovery: rec[g], lang: lang),
        ]),
      ]),
    );
  }
}

class RecoveryRow extends StatelessWidget {
  const RecoveryRow({super.key, required this.group, required this.recovery, required this.lang});
  final String group;
  final MuscleRecovery? recovery;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pct = recovery?.percent ?? 100;
    final ready = pct >= 100;
    return TekRow(
      key: ValueKey('recovery-$group'),
      leading: MuscleTile(group: group, size: 48, level: ready ? 1 : recoveryLevel(pct)),
      title: muscleGroupLabel(group, lang),
      subtitle: ready ? null : l.recoveryReadyAt(DateFormat.E(lang).add_Hm().format(recovery!.readyAt)),
      value: ready ? l.recoveryReady : null,
      valueWidget: ready ? null : Text('$pct%', style: AppText.number(22, color: context.c.text)),
    );
  }
}
