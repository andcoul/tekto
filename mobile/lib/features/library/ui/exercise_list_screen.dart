import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/equipment.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/models/muscle_groups.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../domain/exercise_provider.dart';

/// The quiz vocabulary plus bodyweight (FR-001, FR-013).
const _equipment = [...kEquipmentChoices, kBodyweight];

bool trainsGroup(ExerciseModel e, String group) => e.musclePrimary.any((m) => muscleGroupOf(m) == group);

/// Library tab (FR-013): search, muscles, and one shelf of photos per muscle. With a filter or a
/// search, a plain list. [group] opens it on one muscle.
class ExerciseListScreen extends ConsumerStatefulWidget {
  const ExerciseListScreen({super.key, this.group});
  final String? group;

  @override
  ConsumerState<ExerciseListScreen> createState() => _ExerciseListScreenState();
}

class _ExerciseListScreenState extends ConsumerState<ExerciseListScreen> {
  final _search = TextEditingController();
  late Set<String> _groups = {if (widget.group != null) widget.group!};
  Set<String> _gear = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static List<ExerciseModel> _match(List<ExerciseModel> all, Set<String> groups, Set<String> gear) => [
        for (final e in all)
          if ((groups.isEmpty || groups.any((g) => trainsGroup(e, g))) &&
              (gear.isEmpty || gear.any((k) => e.equipment.contains(k))))
            e,
      ];

  Future<void> _filter(List<ExerciseModel> all) async {
    final picked = await showModalBottomSheet<(Set<String>, Set<String>)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        groups: _groups,
        gear: _gear,
        available: kMuscleGroups.where((g) => all.any((e) => trainsGroup(e, g))).toList(),
        count: (g, k) => _match(all, g, k).length,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _groups = picked.$1;
        _gear = picked.$2;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(exercisesProvider);
    final query = _search.text.trim();
    // Search goes through the shared filter, which reads names in both languages.
    final found = query.isEmpty ? all : ref.watch(filteredExercisesProvider(query: query));
    final list = [..._match(found.value ?? const [], _groups, _gear)]
      ..sort((a, b) => _name(a, lang).compareTo(_name(b, lang)));
    final browsing = query.isEmpty && _groups.isEmpty && _gear.isEmpty;
    final total = all.value?.length ?? 0;
    final pinned = widget.group != null;

    return Scaffold(
      appBar: pinned
          ? AppBar(leading: const TekBack(fallback: '/library'), title: Text(muscleGroupLabel(widget.group!, lang)))
          : null,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: pinned
                        ? SearchField(
                            hint: l.librarySearchHint,
                            controller: _search,
                            onChanged: (_) => setState(() {}),
                            onClear: () => setState(_search.clear),
                          )
                        : Semantics(header: true, child: Text(l.libraryNav, style: context.t.headlineLarge)),
                  ),
                  const SizedBox(width: 8),
                  RoundButton(
                    key: const ValueKey('library-filter'),
                    icon: CupertinoIcons.slider_horizontal_3,
                    label: l.libraryFilter,
                    onPressed: all.hasValue ? () => _filter(all.value!) : null,
                  ),
                ]),
                if (!pinned) ...[
                  const SizedBox(height: 12),
                  SearchField(
                    hint: total > 0 ? l.librarySearchCount(total) : l.librarySearchHint,
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    onClear: _search.text.isEmpty ? null : () => setState(_search.clear),
                  ),
                ],
                if (!pinned && (_groups.isNotEmpty || _gear.isNotEmpty)) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final g in _groups)
                      TekChip(
                          label: muscleGroupLabel(g, lang),
                          icon: CupertinoIcons.xmark,
                          selected: true,
                          onTap: () => setState(() => _groups = {..._groups}..remove(g))),
                    for (final k in _gear)
                      TekChip(
                          label: equipmentLabel(l, k),
                          icon: CupertinoIcons.xmark,
                          selected: true,
                          onTap: () => setState(() => _gear = {..._gear}..remove(k))),
                  ]),
                ],
              ]),
            ),
          ),
          if (all.isLoading && !all.hasValue)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (all.hasError && !all.hasValue)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: CupertinoIcons.exclamationmark_circle,
                title: l.libraryNav,
                text: l.commonLoadError,
                action: SmallButton(label: l.commonTryAgain, onPressed: () => ref.invalidate(exercisesProvider)),
              ),
            )
          else if (browsing) ...[
            SliverToBoxAdapter(child: _MuscleRow(all: all.value!, lang: lang)),
            for (final g in kMuscleGroups)
              if (all.value!.any((e) => trainsGroup(e, g)))
                SliverToBoxAdapter(
                  child: _Shelf(
                    group: g,
                    lang: lang,
                    items: [
                      for (final e in all.value!)
                        if (trainsGroup(e, g)) e,
                    ],
                  ),
                ),
          ] else if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: CupertinoIcons.search, title: l.libraryEmpty, text: l.libraryEmptyBody),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              sliver: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (context, i) => TekRow(
                  photo: list[i].slug,
                  title: _name(list[i], lang),
                  subtitle: equipmentLabels(list[i].equipment, l),
                  onTap: () => context.push('/library/${list[i].slug}'),
                ),
              ),
            ),
          SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24)),
        ]),
      ),
    );
  }
}

String _name(ExerciseModel e, String lang) => lang == 'fr' ? e.nameFr : e.nameEn;

class _MuscleRow extends StatelessWidget {
  const _MuscleRow({required this.all, required this.lang});
  final List<ExerciseModel> all;
  final String lang;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final g in kMuscleGroups)
            if (all.any((e) => trainsGroup(e, g)))
              InkWell(
                key: ValueKey('muscle-$g'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => context.push('/library/muscle/$g'),
                child: SizedBox(
                  width: 88,
                  child: Column(children: [
                    ExcludeSemantics(child: MuscleTile(group: g, size: 72, round: true)),
                    const SizedBox(height: 6),
                    Text(muscleGroupLabel(g, lang),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: context.t.bodyMedium!.copyWith(color: context.c.text)),
                  ]),
                ),
              ),
        ]),
      );
}

class _Shelf extends StatelessWidget {
  const _Shelf({required this.group, required this.items, required this.lang});
  final String group, lang;
  final List<ExerciseModel> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), name = muscleGroupLabel(group, lang);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 8),
          child: Row(children: [
            Expanded(child: Semantics(header: true, child: Text(name, style: context.t.headlineSmall))),
            Semantics(
              label: l.librarySeeAllLabel(name, items.length),
              excludeSemantics: true,
              button: true,
              child: TextButton(
                  onPressed: () => context.push('/library/muscle/$group'), child: Text(l.librarySeeAll(items.length))),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final e in items.take(7))
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.push('/library/${e.slug}'),
                  child: SizedBox(
                    width: 158,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      ExercisePhoto(e.slug, width: 158, height: 204, radius: 20),
                      const SizedBox(height: 8),
                      Text(_name(e, lang), style: context.t.bodyMedium!.copyWith(color: context.c.text)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.groups, required this.gear, required this.available, required this.count});
  final Set<String> groups, gear;
  final List<String> available;
  final int Function(Set<String> groups, Set<String> gear) count;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Set<String> _groups = {...widget.groups}, _gear = {...widget.gear};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final n = widget.count(_groups, _gear);
    void toggle(Set<String> set, String v) => setState(() => set.contains(v) ? set.remove(v) : set.add(v));
    return SheetFrame(
      title: l.libraryFilterTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.libraryFilterMuscle, style: context.t.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in widget.available)
            TekChip(
                key: ValueKey('filter-$g'),
                label: muscleGroupLabel(g, lang),
                selected: _groups.contains(g),
                onTap: () => toggle(_groups, g)),
        ]),
        const SizedBox(height: 20),
        Text(l.libraryFilterEquipment, style: context.t.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in _equipment)
            TekChip(
                key: ValueKey('filter-$k'),
                label: equipmentLabel(l, k),
                selected: _gear.contains(k),
                onTap: () => toggle(_gear, k)),
        ]),
        const SizedBox(height: 20),
        ElevatedButton(
            key: const ValueKey('filter-show'),
            onPressed: n == 0 ? null : () => Navigator.pop(context, (_groups, _gear)),
            child: Text(l.libraryFilterShow(n))),
        TextButton(
            onPressed: _groups.isEmpty && _gear.isEmpty
                ? null
                : () => setState(() {
                      _groups.clear();
                      _gear.clear();
                    }),
            child: Text(l.libraryFilterClear)),
      ]),
    );
  }
}
