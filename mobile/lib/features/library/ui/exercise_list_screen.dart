import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/equipment.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/movement.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/pro_gate_widget.dart';
import '../../../shared/widgets/tek.dart';
import '../../subscription/domain/entitlement_provider.dart';
import '../../subscription/ui/paywall_screen.dart';
import '../../workout/domain/home_workouts.dart';
import '../domain/exercise_provider.dart';

/// The library (FR-013): every exercise in rows by movement, with search by name, muscle or
/// equipment, equipment filters, and a button to keep its video on the phone (Pro, FR-015).
class ExerciseListScreen extends ConsumerStatefulWidget {
  const ExerciseListScreen({super.key, this.search = false});

  /// Opens with the keyboard ready in the search field.
  final bool search;

  @override
  ConsumerState<ExerciseListScreen> createState() => _ExerciseListScreenState();
}

class _ExerciseListScreenState extends ConsumerState<ExerciseListScreen> {
  final _search = TextEditingController();
  String? _kit;

  /// Videos on their way to the phone.
  final _saving = <String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Everything a search looks at: both names, the muscles, the movement and the equipment.
  static String _words(ExerciseModel e, AppLocalizations l, String lang) => [
        e.nameEn,
        e.nameFr,
        for (final m in e.musclePrimary) ...[
          m.replaceAll('_', ' '),
          if (muscleGroupOf(m) case final g?) muscleGroupLabel(g, lang),
        ],
        movementOf(e).label(l),
        equipmentLabels(e.equipment, l),
      ].join(' ').toLowerCase();

  Future<void> _toggleSaved(ExerciseModel e, bool saved, bool isPro) async {
    if (!isPro) return showProPaywall(context, ref, PaywallFeature.general);
    final service = ref.read(videoDownloadServiceProvider), l = AppLocalizations.of(context);
    if (saved) {
      await service.removeDownload(e.slug);
    } else {
      setState(() => _saving.add(e.slug));
      try {
        await service.downloadExercise(e, isPro: true);
      } on Object {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.librarySaveFailed)));
      } finally {
        if (mounted) setState(() => _saving.remove(e.slug));
      }
    }
    ref.invalidate(exerciseDownloadProvider(e.slug));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(exercisesProvider);
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;
    final saved = isPro ? ref.watch(offlineExercisesProvider).value ?? const <String>{} : const <String>{};
    final query = _search.text.trim().toLowerCase();
    String name(ExerciseModel e) => lang == 'fr' ? e.nameFr : e.nameEn;

    final list = [
      for (final e in all.value ?? const <ExerciseModel>[])
        if ((_kit == null || e.equipment.contains(_kit)) && (query.isEmpty || _words(e, l, lang).contains(query))) e,
    ];
    final kits = {
      for (final k in const ['barbell', 'dumbbell', kBodyweight, ...kEquipmentChoices])
        if (all.value?.any((e) => e.equipment.contains(k)) ?? false) k,
    };
    // One flat list, so only what is on the screen is built: a group's head, then its rows.
    final rows = <Object>[
      for (final m in Movement.values)
        if (list.where((e) => movementOf(e) == m).toList() case final group when group.isNotEmpty) ...[
          (m, group.length),
          ...group,
        ],
    ];

    return LookPage(
      title: l.libraryNav,
      action:
          SlantIconButton(icon: LookIcons.grid, label: l.libraryShowGallery, onPressed: () => context.go('/library')),
      below: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: SearchField(
            hint: all.value == null ? l.librarySearchHint : l.librarySearchCount(all.value!.length),
            controller: _search,
            autofocus: widget.search,
            onChanged: (_) => setState(() {}),
            onClear: _search.text.isEmpty ? null : () => setState(_search.clear),
          ),
        ),
        FilterRow(gap: 2, children: [
          TekChip(
              label: l.libraryAllKit, fontSize: 16, selected: _kit == null, onTap: () => setState(() => _kit = null)),
          for (final k in kits)
            TekChip(
                key: ValueKey('filter-$k'),
                label: equipmentLabel(l, k),
                fontSize: 16,
                selected: _kit == k,
                onTap: () => setState(() => _kit = _kit == k ? null : k)),
        ]),
        const SizedBox(height: 8),
      ]),
      body: all.isLoading && !all.hasValue
          ? const Center(child: CircularProgressIndicator())
          : all.hasError && !all.hasValue
              ? EmptyState(
                  icon: TekIcons.exclamationmarkCircle,
                  title: l.libraryNav,
                  text: l.commonLoadError,
                  action: SmallButton(label: l.commonTryAgain, onPressed: () => ref.invalidate(exercisesProvider)),
                )
              : Column(children: [
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: list.isEmpty
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(20, 34, 20, 20),
                              child: Text(l.libraryNoMatch, style: context.t.bodyLarge!.copyWith(fontSize: 17)),
                            )
                          : ListView.builder(
                              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              itemCount: rows.length,
                              itemBuilder: (context, i) => switch (rows[i]) {
                                (final Movement m, final int n) => Padding(
                                    padding: EdgeInsets.fromLTRB(0, i == 0 ? 6 : 14, 0, 8),
                                    child: SectionHead(m.label(l), note: l.homeSessionCount(n)),
                                  ),
                                final ExerciseModel e => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: _Row(
                                      exercise: e,
                                      name: name(e),
                                      saved: saved.contains(e.slug),
                                      saving: _saving.contains(e.slug),
                                      onSave: e.videoFrontUrl == null
                                          ? null
                                          : () => _toggleSaved(e, saved.contains(e.slug), isPro),
                                    ),
                                  ),
                                _ => const SizedBox(),
                              },
                            ),
                    ),
                  ),
                  _TrainStrip(
                      text: isPro ? l.libraryOffline(saved.length) : l.libraryOfflinePro,
                      onTrain: () {
                        final path = ref.read(startWorkoutPathProvider);
                        path == '/plan' ? context.push(path) : context.go(path);
                      }),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
      {required this.exercise, required this.name, required this.saved, required this.saving, required this.onSave});
  final ExerciseModel exercise;
  final String name;
  final bool saved, saving;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    final level = exerciseLevel(exercise.slug);
    return ColoredBox(
      color: c.group,
      child: Row(children: [
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => context.push('/library/${exercise.slug}'),
              child: Row(children: [
                SlantPhoto(ExercisePhoto.asset(exercise.slug)),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: t.titleLarge!.copyWith(fontSize: 17, height: 1.1)),
                      const SizedBox(height: 5),
                      Row(children: [
                        LevelPlates(level, width: 34, label: levelLabel(l, level)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(equipmentLabels(exercise.equipment, l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelMedium!.copyWith(height: 1.1)),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        SizedBox(
          width: 52,
          height: 68,
          child: saving
              ? const Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.6)))
              : onSave == null
                  ? null
                  : Pressable(
                      key: ValueKey('save-${exercise.slug}'),
                      label: saved ? l.librarySaved(name) : l.librarySave(name),
                      selected: saved,
                      onTap: onSave,
                      child: LookGlyph(saved ? LookIcons.saved : LookIcons.download, color: saved ? c.text : c.text2),
                    ),
        ),
      ]),
    );
  }
}

/// Above the tab bar: what works without a network, and the way into the workout.
class _TrainStrip extends StatelessWidget {
  const _TrainStrip({required this.text, required this.onTrain});
  final String text;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).brightness == Brightness.dark ? AppTheme.chalk : AppTheme.dark,
        child: Builder(
          builder: (context) => Material(
            color: context.c.bg,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: double.infinity),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
                // Wraps under each other when the text is very large.
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(text, style: context.t.labelLarge!.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    SlantButton(
                        key: const ValueKey('library-train'),
                        label: AppLocalizations.of(context).libraryTrain,
                        primary: true,
                        onPressed: onTrain),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
