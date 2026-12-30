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
    return Scaffold(
      bottomNavigationBar: Dock(children: [
        MainButton(label: l.formCheckDone, onPressed: () => context.pop()),
        // Re-enters through the gate, so a used free try leads to the paywall.
        TextButton(
          onPressed: () => context.pushReplacement('/form-check/$exerciseSlug'),
          child: Text(l.formCheckAgain, textAlign: TextAlign.center),
        ),
      ]),
      body: ListView(padding: EdgeInsets.zero, children: [
        HeroCard(
          cut: 62,
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 20),
          child: Builder(
            builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(l.formCheckSummaryTitle, style: context.t.labelLarge),
                const BetaBadge(),
              ]),
              const SizedBox(height: 12),
              FitTitle(head, size: 40, stackedSize: 38, maxLines: 2, height: .95),
              const SizedBox(height: 4),
              Semantics(
                label: '${l.formCheckScoreLabel}: ${summary.score} / 100',
                excludeSemantics: true,
                child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [
                  Text('${summary.score}',
                      textScaler: TextScaler.noScaling, style: AppText.figure(132, color: context.c.text)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(l.formCheckOutOf, style: context.t.titleMedium),
                  ),
                ]),
              ),
              if (summary.repCount > 0) ...[
                const SizedBox(height: 8),
                ExcludeSemantics(child: RepMarks(reps: summary.repCount, flagged: summary.flaggedReps.toSet())),
              ],
              const SizedBox(height: 10),
              Text(l.formCheckRepsCounted(summary.repCount), style: context.t.titleSmall),
              Text(
                  summary.flaggedReps.isEmpty
                      ? l.formCheckNoFlaggedReps
                      : l.formCheckFlaggedReps(summary.flaggedReps.join(', ')),
                  style: context.t.bodyMedium),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            CoachNote(title: l.formCheckNextSet, text: tip.isEmpty ? l.formCheckGreatForm : tip),
            if (cues.isNotEmpty) ...[
              const SizedBox(height: 24),
              TekGroup(header: l.formCheckTechniqueNotes, children: [
                for (final cue in cues) TekRow(icon: TekIcons.infoCircle, title: fr ? cue.textFr : cue.textEn),
              ]),
            ],
            const SizedBox(height: 20),
            Text(l.formCheckBetaNote, style: context.t.bodySmall),
          ]),
        ),
      ]),
    );
  }
}
