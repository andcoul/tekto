import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/tek.dart';
import '../../recovery/data/local_training_history.dart';
import '../../workout/domain/workout_providers.dart';
import '../data/progress_repository.dart';
import '../domain/progress_providers.dart';

/// Logs today's body weight and lists the entries (FR-041). Stored in kg; private to the user.
Future<void> showBodyWeightSheet(BuildContext context, WidgetRef ref) async {
  final unit = ref.read(userPrefsProvider).value?.unit ?? 'kg';
  final userId = ref.read(currentUserIdProvider);
  final repository = ref.read(progressRepositoryProvider);
  final now = ref.read(clockProvider)();
  final loaded = ref.read(progressDataProvider).value;
  final last =
      loaded != null || userId == null ? null : await ref.read(localTrainingHistoryProvider).latestBodyWeightKg(userId);
  if (!context.mounted) return;
  final entries = loaded?.bodyWeight ?? [if (last != null) BodyWeightPoint(now, last)];
  final value = await showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _BodyWeightSheet(unit: unit, entries: entries),
  );
  if (value == null || userId == null) return;
  await repository.logBodyWeight(userId, unitToKg(value, unit), day: now);
  if (context.mounted) ref.invalidate(progressDataProvider);
}

class _BodyWeightSheet extends StatefulWidget {
  const _BodyWeightSheet({required this.unit, required this.entries});
  final String unit;

  /// Oldest first.
  final List<BodyWeightPoint> entries;

  @override
  State<_BodyWeightSheet> createState() => _BodyWeightSheetState();
}

class _BodyWeightSheetState extends State<_BodyWeightSheet> {
  late final _controller = TextEditingController(
      text: widget.entries.isEmpty ? '' : formatWeight(kgToUnit(widget.entries.last.weightKg, widget.unit)));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _nudge(double by) => setState(
      () => _controller.text = formatWeight(((parseWeight(_controller.text) ?? 0) + by).clamp(0, 999).toDouble()));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, unit = widget.unit;
    final date = DateFormat.yMMMd(Localizations.localeOf(context).languageCode);
    final value = parseWeight(_controller.text);
    final last = widget.entries.lastOrNull;
    String text(BodyWeightPoint b) => '${formatWeight(kgToUnit(b.weightKg, unit))} $unit';
    return SheetFrame(
      title: l.progressLogBodyWeight,
      subtitle: last == null ? null : l.weightLast(text(last), date.format(last.day)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          RoundButton(
              icon: CupertinoIcons.minus,
              size: 56,
              iconSize: 22,
              label: l.weightLess(unit),
              onPressed: () => _nudge(-0.1)),
          Expanded(
            child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: IntrinsicWidth(
                      child: Semantics(
                        label: l.progressBodyWeight,
                        child: TextField(
                          key: const Key('body-weight-input'),
                          controller: _controller,
                          autofocus: last == null,
                          textAlign: TextAlign.center,
                          style: AppText.hero(64, color: c.text),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: AppText.hero(64, color: c.text2),
                              filled: false,
                              isCollapsed: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(unit, style: context.t.headlineSmall!.copyWith(color: c.text2)),
                ]),
          ),
          RoundButton(
              icon: CupertinoIcons.plus,
              size: 56,
              iconSize: 22,
              label: l.weightMore(unit),
              onPressed: () => _nudge(0.1)),
        ]),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: value != null && value > 0 ? () => Navigator.of(context).pop(value) : null,
          child: Text(l.progressSave),
        ),
        const SizedBox(height: 8),
        Text(l.weightPrivate, textAlign: TextAlign.center, style: context.t.bodySmall),
        if (widget.entries.length > 1) ...[
          const SizedBox(height: 18),
          TekGroup(header: l.weightEntries, children: [
            for (final b in widget.entries.reversed.take(8)) TekRow(title: date.format(b.day), value: text(b)),
          ]),
        ],
      ]),
    );
  }
}
