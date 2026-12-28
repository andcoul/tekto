import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/services/form_check/cue_engine.dart';
import '../../../shared/services/form_check/form_score_calculator.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/ui/paywall_screen.dart' show RepMarks;
import 'beta_badge.dart';

/// Post-set form check summary (FR-024): score, one tip for the next set, reps counted and
/// flagged, and the cues seen during the set, in the user's language.
class FormSummaryScreen extends StatelessWidget {
  const FormSummaryScreen({
    super.key,
    required this.summary,
    required this.exerciseSlug,
  });

  final FormSetSummary summary;
  final String exerciseSlug;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    const engine = CueEngine();
    final tip = fr ? summary.topTipFr : summary.topTipEn;
    final cues = [for (final key in summary.cuesShown) engine.cueFor(key)].nonNulls.toList();
    final head = summary.score >= 80
        ? l.formCheckHeadGood
        : summary.score >= 60
            ? l.formCheckHeadOk
            : l.formCheckHeadLow;
    return DockedPage(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(l.formCheckSummaryTitle)),
          const SizedBox(width: 8),
          const BetaBadge(),
        ]),
      ),
      dock: [
        ElevatedButton(onPressed: () => context.pop(), child: Text(l.formCheckDone)),
        // Re-enters through the gate, so a used free try leads to the paywall.
        TextButton(
          onPressed: () => context.pushReplacement('/form-check/$exerciseSlug'),
          child: Text(l.formCheckAgain),
        ),
      ],
      children: [
        Row(children: [
          Semantics(
            label: '${l.formCheckScoreLabel}: ${summary.score} / 100',
            excludeSemantics: true,
            child: Medal(value: '${summary.score}', label: l.formCheckOutOf, size: 140),
          ),
          const SizedBox(width: 20),
          Expanded(child: Semantics(header: true, child: Text(head, style: context.t.headlineLarge))),
        ]),
        CoachNote(title: l.formCheckNextSet, text: tip.isEmpty ? l.formCheckGreatForm : tip),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.formCheckRepsCounted(summary.repCount), style: context.t.titleMedium),
            Text(
                summary.flaggedReps.isEmpty
                    ? l.formCheckNoFlaggedReps
                    : l.formCheckFlaggedReps(summary.flaggedReps.join(', ')),
                style: context.t.bodyMedium),
            if (summary.repCount > 0) ...[
              const SizedBox(height: 14),
              ExcludeSemantics(child: RepMarks(reps: summary.repCount, flagged: summary.flaggedReps.toSet())),
            ],
          ]),
        ),
        if (cues.isNotEmpty)
          TekGroup(header: l.formCheckTechniqueNotes, children: [
            for (final cue in cues) TekRow(icon: CupertinoIcons.info_circle, title: fr ? cue.textFr : cue.textEn),
          ]),
        Text(l.formCheckBetaNote, style: context.t.bodySmall),
      ],
    );
  }
}
