import 'package:tekto/features/coach/ui/coach_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../plan/domain/plan_provider.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../../shared/widgets/video_player_widget.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../form_check/ui/form_check_screen.dart';
import '../domain/exercise_provider.dart';

class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseSlug});
  final String exerciseSlug;

  @override
  ConsumerState<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  bool _showSideView = false;
  bool _downloading = false;

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exercisesProvider);
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final download = ref.watch(exerciseDownloadProvider(widget.exerciseSlug)).value;
    final l10n = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';

    return LightStatusBar(
        child: Scaffold(
      body: exercisesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Missing(l10n.errorGeneric),
        data: (all) {
          final exercise = all.where((e) => e.slug == widget.exerciseSlug).firstOrNull;
          if (exercise == null) return _Missing(l10n.errorGeneric);

          final videoUrl = _showSideView ? (exercise.videoSideUrl ?? exercise.videoFrontUrl) : exercise.videoFrontUrl;
          final cues = fr ? exercise.cuesFr : exercise.cuesEn;
          final mistakes = fr ? exercise.commonMistakesFr : exercise.commonMistakesEn;

          final lang = fr ? 'fr' : 'en';
          final main = {
            for (final m in exercise.musclePrimary)
              if (muscleGroupOf(m) case final g?) g
          };
          final also = {
            for (final m in exercise.muscleSecondary)
              if (muscleGroupOf(m) case final g?) g
          }..removeAll(main);
          final levels = {for (final g in also) g: 1, for (final g in main) g: 3};
          String names(Set<String> groups) => groups.map((g) => muscleGroupLabel(g, lang)).join(', ');
          final byslug = {for (final e in all) e.slug: e};

          Widget video({double? height, VoidCallback? onExpand}) => VideoPlayerWidget(
                key: ValueKey('video-$_showSideView-${height == null}'),
                isPro: isPro,
                isOnline: isOnline,
                posterSlug: exercise.slug,
                height: height,
                whole: height != null,
                onExpand: onExpand,
                // The short player starts between the round buttons, beside the notch.
                topInset: height == null ? MediaQuery.paddingOf(context).top : MediaQuery.paddingOf(context).top * 0.75,
                bottomInset: height == null ? MediaQuery.paddingOf(context).bottom + 12 : 0,
                remoteUrl: videoUrl,
                // Downloads are front-angle only; the side view always streams.
                localPath: _showSideView ? null : download?.localPath,
                remoteCaptions: {
                  if (exercise.captionsEnUrl != null) 'en': exercise.captionsEnUrl!,
                  if (exercise.captionsFrUrl != null) 'fr': exercise.captionsFrUrl!,
                },
                localCaptions: download?.captions ?? const {},
              );

          return ListView(padding: EdgeInsets.zero, children: [
            Stack(children: [
              // Less than half the screen, so the instructions show without scrolling.
              video(
                height: MediaQuery.sizeOf(context).height * 0.47,
                onExpand: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => _FullVideo(child: video()),
                )),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(children: [
                    RoundButton(
                      icon: CupertinoIcons.back,
                      label: MaterialLocalizations.of(context).backButtonTooltip,
                      onPhoto: true,
                      onPressed: () => context.canPop() ? context.pop() : context.go('/library'),
                    ),
                    const Spacer(),
                    // Offline downloads are a Pro entitlement (FR-015); hidden for free users.
                    if (isPro)
                      RoundButton(
                        icon: download != null ? CupertinoIcons.checkmark_alt : CupertinoIcons.arrow_down_to_line,
                        label: l10n.libraryDownloadForOffline,
                        onPhoto: true,
                        onPressed: download != null || _downloading || !isOnline ? null : _downloadActivePlan,
                      ),
                    const SizedBox(width: 8),
                    CoachButton(screen: 'exercise_detail', exerciseSlug: exercise.slug, onPhoto: true),
                  ]),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Semantics(
                    header: true, child: Text(fr ? exercise.nameFr : exercise.nameEn, style: context.t.headlineLarge)),
                Text(equipmentLabels(exercise.equipment, l10n), style: context.t.bodyMedium),
                // The page's main action, so it shows without scrolling.
                if (exercise.formCheckSupported) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => openFormCheck(context, ref, exercise.slug),
                    icon: const Icon(CupertinoIcons.camera, size: 20),
                    label: Text(l10n.libraryCheckForm),
                  ),
                ],
                if (exercise.videoSideUrl != null) ...[
                  const SizedBox(height: 16),
                  TekSegments<bool>(
                    items: {false: l10n.libraryFront, true: l10n.librarySide},
                    value: _showSideView,
                    onChanged: (v) => setState(() => _showSideView = v),
                  ),
                ],
                const SizedBox(height: 28),
                SectionTitle(l10n.libraryHowTo),
                const SizedBox(height: 12),
                Panel(
                  child: Column(children: [
                    for (final (i, cue) in cues.indexed) _CueRow(number: i + 1, text: cue, last: i == cues.length - 1),
                  ]),
                ),
                if (mistakes.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  TekGroup(header: l10n.libraryMistakes, children: [
                    for (final m in mistakes) TekRow(icon: CupertinoIcons.xmark, title: m),
                  ]),
                ],
                const SizedBox(height: 28),
                SectionTitle(l10n.libraryMuscles),
                const SizedBox(height: 12),
                Panel(
                  child: Row(children: [
                    ExcludeSemantics(
                      child: Row(children: [
                        MuscleFigure(view: FigureView.front, groupLevels: levels, height: 150),
                        MuscleFigure(view: FigureView.back, groupLevels: levels, height: 150),
                      ]),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(names(main), style: context.t.titleMedium),
                        if (also.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(l10n.libraryAlso(names(also).toLowerCase()), style: context.t.bodyMedium),
                        ],
                      ]),
                    ),
                  ]),
                ),
                if (exercise.variationEasierSlug != null || exercise.variationHarderSlug != null) ...[
                  const SizedBox(height: 28),
                  TekGroup(header: l10n.libraryVariations, inset: 84, children: [
                    for (final (slug, label) in [
                      (exercise.variationEasierSlug, l10n.libraryEasier),
                      (exercise.variationHarderSlug, l10n.libraryHarder),
                    ])
                      if (byslug[slug] case final v?)
                        TekRow(
                          photo: v.slug,
                          title: fr ? v.nameFr : v.nameEn,
                          subtitle: label,
                          onTap: () => context.push('/library/${v.slug}'),
                        ),
                  ]),
                ],
              ]),
            ),
          ]);
        },
      ),
    ));
  }

  /// Downloads every video in the active plan (the contract is per plan, so this exercise is
  /// included when it is in the plan).
  Future<void> _downloadActivePlan() async {
    final plan = ref.read(activePlanProvider).value;
    if (plan == null) return;
    setState(() => _downloading = true);
    try {
      await ref.read(videoDownloadServiceProvider).downloadPlanVideos(plan.id, isPro: true).drain<void>();
      ref.invalidate(exerciseDownloadProvider);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }
}

class _CueRow extends StatelessWidget {
  const _CueRow({required this.number, required this.text, required this.last});
  final int number;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: context.c.soft, shape: BoxShape.circle),
                child: MediaQuery.withNoTextScaling(
                    child: Text('$number', style: AppText.number(17, color: context.c.tint))),
              ),
              // The steps hang on one line, in order.
              if (!last)
                Expanded(
                    child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: context.c.sep)),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 5, bottom: last ? 4 : 18),
                child: Text(text, style: context.t.bodyLarge!.copyWith(height: 1.35)),
              ),
            ),
          ]),
        ),
      );
}

/// The exercise could not be shown: says so, and always offers the way back.
class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Column(children: [
        AppBar(
          leading: context.canPop() ? null : BackButton(onPressed: () => context.go('/library')),
        ),
        Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(text)))),
      ]);
}

/// The clip alone on the whole screen.
class _FullVideo extends StatelessWidget {
  const _FullVideo({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LightStatusBar(
        child: Scaffold(
          backgroundColor: heroDark,
          body: Stack(fit: StackFit.expand, children: [
            child,
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: RoundButton(
                    icon: CupertinoIcons.xmark,
                    label: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPhoto: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}
