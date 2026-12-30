import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/widgets/full_video.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/widgets/video_player_widget.dart';
import '../../coach/ui/coach_launcher.dart';
import '../../form_check/ui/form_check_screen.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../workout/domain/home_workouts.dart';
import '../domain/exercise_provider.dart';

enum _Tab { cues, mistakes, swaps }

/// How much each muscle group works in [e], hardest first: 5 for the main one, 4 for the others it
/// is made for, 2 for the ones that help.
List<(String, int)> muscleEffort(ExerciseModel e) {
  final out = <String, int>{};
  for (final (i, m) in e.musclePrimary.indexed) {
    if (muscleGroupOf(m) case final g?) out.putIfAbsent(g, () => i == 0 ? 5 : 4);
  }
  for (final m in e.muscleSecondary) {
    if (muscleGroupOf(m) case final g?) out.putIfAbsent(g, () => 2);
  }
  return [for (final entry in out.entries.take(4)) (entry.key, entry.value)];
}

/// One exercise (FR-014): its clip cut on the diagonal, the muscles it works, and what to do, what to
/// avoid and what to do instead. Always dark, like the clip.
class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseSlug});
  final String exerciseSlug;

  @override
  ConsumerState<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  bool _side = false;
  bool _saving = false;
  _Tab _tab = _Tab.cues;

  @override
  Widget build(BuildContext context) => LightStatusBar(
        child: Theme(
          data: AppTheme.dark,
          child: Builder(
            builder: (context) => ref.watch(exercisesProvider).when(
                  loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
                  error: (e, _) => _Missing(AppLocalizations.of(context).errorGeneric),
                  data: (all) {
                    final e = all.where((e) => e.slug == widget.exerciseSlug).firstOrNull;
                    return e == null ? _Missing(AppLocalizations.of(context).errorGeneric) : _page(context, e, all);
                  },
                ),
          ),
        ),
      );

  Widget _page(BuildContext context, ExerciseModel exercise, List<ExerciseModel> all) {
    final l = AppLocalizations.of(context), lang = Localizations.localeOf(context).languageCode;
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final download = ref.watch(exerciseDownloadProvider(widget.exerciseSlug)).value;
    String name(ExerciseModel e) => lang == 'fr' ? e.nameFr : e.nameEn;

    final media = MediaQuery.of(context);
    final extra = media.viewPadding.top > 47 ? media.viewPadding.top - 47 : 0.0, height = 396 + extra;

    Widget video({double? height, VoidCallback? onExpand}) => VideoPlayerWidget(
          key: ValueKey('video-$_side-${height == null}'),
          isPro: isPro,
          isOnline: isOnline,
          posterSlug: exercise.slug,
          height: height,
          whole: height != null,
          onExpand: onExpand,
          expandBottom: height == null ? null : height * .16 + 12,
          topInset: height == null ? media.padding.top : media.padding.top * 0.75,
          // The title lies over the lowest part of the short clip.
          bottomInset: height == null ? media.padding.bottom + 12 : 46,
          remoteUrl: _side ? (exercise.videoSideUrl ?? exercise.videoFrontUrl) : exercise.videoFrontUrl,
          // Downloads are front-angle only; the side view always streams.
          localPath: _side ? null : download?.localPath,
          remoteCaptions: {
            if (exercise.captionsEnUrl != null) 'en': exercise.captionsEnUrl!,
            if (exercise.captionsFrUrl != null) 'fr': exercise.captionsFrUrl!,
          },
          localCaptions: download?.captions ?? const {},
        );

    // The open workout that has this exercise, else the one that is next.
    final week = ref.watch(homeWeekProvider);
    bool has(HomeWorkout w) => w.day.exercises.any((e) => e.slot.exerciseSlug == exercise.slug);
    final planned = week?.lead != null && week!.lead!.open && has(week.lead!)
        ? week.lead
        : week?.workouts.where((w) => !w.done && has(w)).firstOrNull;

    final large = largeText(context);
    final start = MainButton(
      key: const ValueKey('start-set'),
      label: planned == null ? l.homeStartWorkout : l.exerciseStartSet,
      chevrons: true,
      onPressed: () {
        final path =
            planned == null ? ref.read(startWorkoutPathProvider) : '/workout/${planned.id}?exercise=${exercise.slug}';
        path == '/plan' ? context.push(path) : context.go(path);
      },
    );
    final form = !exercise.formCheckSupported
        ? null
        : SlantButton(
            key: const ValueKey('form-check'),
            label: l.exerciseForm,
            semanticLabel: l.libraryCheckForm,
            icon: LookIcons.camera,
            height: AppSizes.buttonHeight,
            fontSize: 18,
            cut: AppSizes.slant,
            expand: large,
            onPressed: () => openFormCheck(context, ref, exercise.slug),
          );
    return Scaffold(
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: large
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  start,
                  if (form != null) ...[const SizedBox(height: 8), form],
                ])
              : Row(children: [
                  Expanded(child: start),
                  if (form != null) Transform.translate(offset: const Offset(-6, 0), child: form),
                ]),
        ),
      ),
      body: ListView(padding: EdgeInsets.zero, children: [
        Stack(children: [
          CutPhoto(
            height: height,
            share: .84,
            stops: const [0, .28, .66, 1],
            shade: const [.5, 0, 0, .8],
            child: video(
              height: height,
              onExpand: () => openFullVideo(context, (_) => video()),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, media.viewPadding.top + 1, 20, 0),
            child: Row(children: [
              RoundButton(
                icon: TekIcons.back,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onPhoto: true,
                onPressed: () => context.canPop() ? context.pop() : context.go('/library'),
              ),
              const Spacer(),
              // Offline downloads are a Pro entitlement (FR-015); hidden for free users.
              if (isPro && exercise.videoFrontUrl != null)
                RoundButton(
                  icon: download != null ? TekIcons.checkmarkAlt : TekIcons.arrowDownToLine,
                  label: l.libraryDownloadForOffline,
                  onPhoto: true,
                  onPressed: download != null || _saving || !isOnline ? null : () => _save(exercise),
                ),
              const SizedBox(width: 4),
              CoachButton(screen: 'exercise_detail', exerciseSlug: exercise.slug, onPhoto: true),
            ]),
          ),
          if (exercise.videoSideUrl != null)
            Positioned(
              right: 16,
              top: 116 + extra,
              child: Column(children: [
                for (final side in [false, true])
                  SizedBox(
                    width: 84,
                    child: TekChip(
                      label: side ? l.librarySide : l.libraryFront,
                      fontSize: 14,
                      expand: true,
                      onPhoto: true,
                      selected: _side == side,
                      onTap: () => setState(() => _side = side),
                    ),
                  ),
              ]),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, height - 52, 20, 0),
            child: FitTitle(name(exercise), size: 73, stackedSize: 62, maxLines: 3),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, (group, value)) in muscleEffort(exercise).indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(children: [
                SizedBox(
                  width: media.textScaler.scale(86).clamp(86, 160),
                  child: WholeWords(muscleGroupLabel(group, lang), style: context.t.labelLarge),
                ),
                const SizedBox(width: 10),
                Expanded(child: EffortBar(value: value)),
              ]),
            ],
            const SizedBox(height: 22),
            Transform.translate(
              offset: const Offset(-3, 0),
              child: TekSegments<_Tab>(
                items: {
                  _Tab.cues: l.exerciseKeyCues,
                  _Tab.mistakes: l.exerciseMistakes,
                  _Tab.swaps: l.exerciseSwaps,
                },
                keyOf: (t) => ValueKey('tab-${t.name}'),
                value: _tab,
                onChanged: (t) => setState(() => _tab = t),
              ),
            ),
            const SizedBox(height: 18),
            ..._lines(context, l, lang, exercise, all),
          ]),
        ),
      ]),
    );
  }

  /// The numbered lines of the open tab.
  List<Widget> _lines(BuildContext context, AppLocalizations l, String lang, ExerciseModel e, List<ExerciseModel> all) {
    final fr = lang == 'fr';
    final lines = <(String, String?)>[
      ...switch (_tab) {
        _Tab.cues => [for (final c in fr ? e.cuesFr : e.cuesEn) (c, null)],
        _Tab.mistakes => [for (final m in fr ? e.commonMistakesFr : e.commonMistakesEn) (m, null)],
        _Tab.swaps => [
            for (final (o, label) in _swaps(e, all, l)) (label(fr ? o.nameFr : o.nameEn), o.slug),
          ],
      },
    ];
    if (lines.isEmpty) {
      return [Text(_tab == _Tab.swaps ? l.exerciseNoSwaps : l.exerciseNoMistakes, style: context.t.bodyMedium)];
    }
    return [
      for (final (i, (text, slug)) in lines.indexed) ...[
        if (i > 0) const SizedBox(height: 12),
        _Line(
          number: i + 1,
          text: text,
          onTap: slug == null ? null : () => context.push('/library/$slug'),
        ),
      ],
    ];
  }

  /// The easier and the harder form, and up to two other moves for the same main muscle.
  static List<(ExerciseModel, String Function(String))> _swaps(
      ExerciseModel e, List<ExerciseModel> all, AppLocalizations l) {
    ExerciseModel? find(String? slug) => all.where((x) => x.slug == slug).firstOrNull;
    final easier = find(e.variationEasierSlug), harder = find(e.variationHarderSlug);
    final same = [
      for (final x in all)
        if (x.slug != e.slug &&
            x.slug != easier?.slug &&
            x.slug != harder?.slug &&
            x.musclePrimary.firstOrNull == e.musclePrimary.firstOrNull &&
            !x.equipment.toSet().containsAll(e.equipment))
          x,
    ];
    return [
      if (easier != null) (easier, l.exerciseEasier),
      for (final x in same.take(2)) (x, l.exerciseSame),
      if (harder != null) (harder, l.exerciseHarder),
    ];
  }

  Future<void> _save(ExerciseModel exercise) async {
    setState(() => _saving = true);
    try {
      await ref.read(videoDownloadServiceProvider).downloadExercise(exercise, isPro: true);
      ref.invalidate(exerciseDownloadProvider);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).librarySaveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// A line with a large leaning number.
class _Line extends StatelessWidget {
  const _Line({required this.number, required this.text, this.onTap});
  final int number;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 34,
        child: ExcludeSemantics(
          child: Text('$number',
              textScaler: TextScaler.noScaling, style: AppText.figure(34, color: context.c.text2, height: .9)),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(text,
              style: context.t.bodyLarge!.copyWith(
                  height: 1.35,
                  decoration: onTap == null ? null : TextDecoration.underline,
                  fontWeight: onTap == null ? null : FontWeight.w600)),
        ),
      ),
    ]);
    return onTap == null ? row : Pressable(onTap: onTap, center: false, child: row);
  }
}

/// The exercise could not be shown: says so, and always offers the way back.
class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: const TekBack(fallback: '/library')),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(text))),
      );
}
