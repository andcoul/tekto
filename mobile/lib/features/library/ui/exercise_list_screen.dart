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

/// Library tab (FR-013): search, a large photo card per muscle, and one shelf of photos per muscle.
/// With a filter or a search, a plain list. [group] opens it on one muscle, as a wall of photos.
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
    // One muscle: a wall of photos. Very large text needs the full width of a row.
    final wall = pinned &&
        query.isEmpty &&
        _gear.isEmpty &&
        _groups.length == 1 &&
        MediaQuery.textScalerOf(context).scale(16) <= 22;
    final groups = [
      for (final g in kMuscleGroups)
        if (all.value?.any((e) => trainsGroup(e, g)) ?? false) g,
    ];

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
            SliverToBoxAdapter(child: _MuscleCards(all: all.value!, groups: groups, lang: lang)),
            SliverList.builder(
              itemCount: groups.length,
              itemBuilder: (context, i) => _Shelf(
                group: groups[i],
                lang: lang,
                items: [
                  for (final e in all.value!)
                    if (trainsGroup(e, groups[i])) e,
                ],
              ),
            ),
          ] else if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: CupertinoIcons.search, title: l.libraryEmpty, text: l.libraryEmptyBody),
            )
          else if (wall)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 240, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 3 / 4),
                itemCount: list.length,
                itemBuilder: (context, i) => _ExerciseCard(list[i], lang: lang),
              ),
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

/// Text on the lower, darkened part of a photo. Dark in both modes, like every photo card.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.slug, required this.onTap, required this.child, this.badge, this.pad = 14});
  final String slug;
  final VoidCallback onTap;
  final Widget child;
  final Widget? badge;
  final double pad;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.heroRadius),
      side: const BorderSide(color: Color(0x1FFFFFFF)),
    );
    return Theme(
      data: AppTheme.hero,
      child: Material(
        color: heroDark,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          ExercisePhoto(slug, radius: 0),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.5, 0.76, 1],
                colors: [Color(0x000D0B0A), Color(0xA60D0B0A), Color(0xF50D0B0A)],
              ),
            ),
          ),
          if (badge != null) Positioned(top: 12, left: 12, child: badge!),
          Positioned(left: pad, right: pad, bottom: pad, child: child),
          Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: onTap))),
        ]),
      ),
    );
  }
}

/// Shrinks a muscle name that is too wide, so large text never splits it in the middle.
class _OneLine extends StatelessWidget {
  const _OneLine(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: child);
}

/// How much a card grows with the text on it.
double _grow(BuildContext context) => (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1, 1.5);

/// The photo that stands for a muscle: one where that muscle is easy to see.
const _groupPhoto = {
  'chest': 'cable-fly', 'shoulders': 'arnold-press', 'triceps': 'rope-pushdown', 'back': 'barbell-row', //
  'biceps': 'concentration-curl', 'traps': 'upright-row', 'forearms': 'reverse-curl', 'quads': 'front-squat',
  'hamstrings': 'romanian-deadlift', 'glutes': 'curtsy-lunge', 'abductors': 'band-lateral-walk',
  'adductors': 'sumo-deadlift', 'calves': 'calf-raise', 'abs': 'russian-twist', 'lower_back': 'deadlift',
};

/// One large card per muscle; the next one shows at the edge.
class _MuscleCards extends StatelessWidget {
  const _MuscleCards({required this.all, required this.groups, required this.lang});
  final List<ExerciseModel> all;
  final List<String> groups;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final width = (MediaQuery.sizeOf(context).width * 0.68).clamp(220.0, 340.0);
    return SizedBox(
      height: width * 4 / 3,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: groups.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final g = groups[i], items = all.where((e) => trainsGroup(e, g));
          final photo = items.any((e) => e.slug == _groupPhoto[g]) ? _groupPhoto[g]! : items.first.slug;
          return SizedBox(
            width: width,
            child: MergeSemantics(
              child: _PhotoTile(
                key: ValueKey('muscle-$g'),
                slug: photo,
                pad: 18,
                onTap: () => context.push('/library/muscle/$g'),
                badge: ExcludeSemantics(child: MuscleTile(group: g, size: 52, round: true)),
                child: Builder(
                  builder: (context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _OneLine(Text(muscleGroupLabel(g, lang), style: context.t.headlineLarge)),
                        const SizedBox(height: 2),
                        Text(l.homeSessionCount(items.length), style: context.t.bodyMedium),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Icon(CupertinoIcons.arrow_right_circle_fill, size: 34, color: context.c.tint),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One exercise: its photo with the name and the equipment on it.
class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard(this.exercise, {required this.lang});
  final ExerciseModel exercise;
  final String lang;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: _PhotoTile(
          slug: exercise.slug,
          onTap: () => context.push('/library/${exercise.slug}'),
          child: Builder(
            builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_name(exercise, lang),
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.titleMedium!.copyWith(height: 1.2)),
              const SizedBox(height: 3),
              Text(equipmentLabels(exercise.equipment, AppLocalizations.of(context)),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.bodySmall),
            ]),
          ),
        ),
      );
}

class _Shelf extends StatelessWidget {
  const _Shelf({required this.group, required this.items, required this.lang});
  final String group, lang;
  final List<ExerciseModel> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), name = muscleGroupLabel(group, lang);
    final width = 172 * _grow(context), shown = items.take(7).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 8),
          child: Row(children: [
            Expanded(child: Semantics(header: true, child: _OneLine(Text(name, style: context.t.headlineSmall)))),
            Semantics(
              label: l.librarySeeAllLabel(name, items.length),
              excludeSemantics: true,
              button: true,
              child: TextButton(
                onPressed: () => context.push('/library/muscle/$group'),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(l.librarySeeAll(items.length)),
                  const SizedBox(width: 4),
                  Icon(CupertinoIcons.chevron_forward, size: 14, color: context.c.text2),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: width * 4 / 3,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: shown.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(width: width, child: _ExerciseCard(shown[i], lang: lang)),
          ),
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
