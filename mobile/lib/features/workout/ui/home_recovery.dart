import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../recovery/domain/recovery.dart';
import '../../subscription/ui/paywall_screen.dart';
import 'home_cards.dart' show muscleNames;

/// The muscles of the next workout, each with a bar that fills as it recovers (FR-051, Pro). The
/// whole block opens the recovery page.
class HomeRecovery extends ConsumerWidget {
  const HomeRecovery(
      {super.key,
      required this.groups,
      required this.recovery,
      required this.now,
      required this.isPro,
      required this.restDay});
  final List<String> groups;
  final Map<String, MuscleRecovery> recovery;
  final DateTime now;
  final bool isPro, restDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final tired = [
      for (final g in groups)
        if (recovery[g] case final r? when !r.ready) r,
    ]..sort((a, b) => b.readyAt.compareTo(a.readyAt));
    final (title, text) = !isPro
        ? (l.homeRecoveryLocked, l.homeRecoveryLockedSub)
        : tired.isEmpty
            ? (l.homeRecovered, restDay ? l.homeRecoveredSub : l.homeReady)
            : (
                l.homeRecovering(muscleNames(l, [for (final r in tired.take(2)) r.group], lang)),
                l.homeRecoveredIn((tired.first.readyAt.difference(now).inMinutes / 60).ceil()),
              );
    return Semantics(
      button: true,
      child: Material(
        color: c.group,
        child: InkWell(
          key: const ValueKey('recovery-card'),
          onTap: () => isPro ? context.push('/recovery') : showProPaywall(context, ref, PaywallFeature.general),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: t.titleLarge),
                    const SizedBox(height: 2),
                    Text(text, style: t.bodySmall),
                  ]),
                ),
                const SizedBox(width: 12),
                isPro
                    ? LookGlyph(LookIcons.forward, size: 16, color: c.text2)
                    : LookGlyph(LookIcons.lock, color: c.text2),
              ]),
              for (final (i, g) in groups.indexed) ...[
                SizedBox(height: i == 0 ? 16 : 10),
                _MuscleBar(
                    label: muscleGroupLabel(g, lang),
                    percent: isPro ? recovery[g]?.percent.clamp(0, 100) ?? 100 : null),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _MuscleBar extends StatelessWidget {
  const _MuscleBar({required this.label, required this.percent});
  final String label;

  /// Null for free accounts: the muscle without its value.
  final int? percent;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(86).clamp(86, 150),
          child: Text(label, style: context.t.labelLarge),
        ),
        const SizedBox(width: 10),
        Expanded(child: EffortBar(value: ((percent ?? 0) / 20).round())),
        if (percent != null)
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(48),
            child: Text('$percent%', textAlign: TextAlign.end, style: AppText.number(14, color: context.c.text)),
          ),
      ]);
}
