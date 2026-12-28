import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../models/plan_model.dart';
import 'tek.dart';

/// Name of a plan phase (FR-057).
String phaseName(AppLocalizations l, PlanPhase p) => switch (p.key) {
      'find' => l.phaseFind,
      'build' => l.phaseBuild,
      'push' => l.phasePush,
      _ => l.phaseDeload,
    };

String phaseWeeks(AppLocalizations l, PlanPhase p) =>
    p.fromWeek == p.toWeek ? l.phaseWeek(p.fromWeek) : l.phaseWeeks(p.fromWeek, p.toWeek);

/// Colour of a phase on the hero card: brighter as the plan asks for more, neutral for the light week.
Color _phaseColor(TekColors c, PlanPhase p) => switch (p.key) {
      'find' => c.heat[0],
      'build' => c.heat[1],
      'push' => c.heat[2],
      _ => c.steel2,
    };

/// One bar per week in its phase's colour, taller as the plan asks for more, with the week number
/// below; the current week is marked. Lives on a [HeroCard]. The bars rise once when shown.
class PhaseBars extends StatelessWidget {
  const PhaseBars({super.key, required this.phases, required this.current});
  final List<PlanPhase> phases;
  final int current;

  static double _height(PlanPhase p, int week) {
    final span = p.toWeek - p.fromWeek;
    final at = span == 0 ? 1.0 : (week - p.fromWeek) / span;
    return switch (p.key) {
      'find' => 40 + 10 * at,
      'build' => 66 + 24 * at,
      'push' => 108 + 16 * at,
      _ => 54.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: [for (final p in phases) '${phaseWeeks(l, p)}: ${phaseName(l, p)}'].join('. '),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: still ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Column(children: [
          SizedBox(
            height: 124,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final p in phases)
                for (var w = p.fromWeek; w <= p.toWeek; w++)
                  Expanded(
                    child: Container(
                      height: _height(p, w) * t,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(10), bottom: Radius.circular(4)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _phaseColor(c, p),
                            Color.alphaBlend(_phaseColor(c, p).withValues(alpha: 0.35), c.bg)
                          ],
                        ),
                      ),
                    ),
                  ),
            ]),
          ),
          const SizedBox(height: 8),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Row(children: [
              for (final p in phases)
                for (var w = p.fromWeek; w <= p.toWeek; w++)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: w == current ? c.tint : null),
                        child: Text('$w',
                            style: context.t.labelMedium!.copyWith(
                                color: w == current ? c.on : c.text2,
                                fontFeatures: const [FontFeature.tabularFigures()])),
                      ),
                    ),
                  ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Every phase with its weeks, as rows.
class PhaseRows extends StatelessWidget {
  const PhaseRows({super.key, required this.phases});
  final List<PlanPhase> phases;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(children: [
      for (final p in phases)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: p == phases.first ? null : Border(top: BorderSide(color: context.c.sep))),
          child: Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: _phaseColor(context.c, p), borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
                Text(phaseName(l, p), style: context.t.titleMedium),
                Text(phaseWeeks(l, p), style: context.t.bodyMedium),
              ]),
            ),
          ]),
        ),
    ]);
  }
}
