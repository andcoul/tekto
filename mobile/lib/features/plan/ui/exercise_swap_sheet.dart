import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/utils/equipment_labels.dart';
import '../../../shared/widgets/tek.dart';
import '../../library/domain/exercise_provider.dart';
import '../domain/swap_alternatives.dart';

/// Bottom sheet for swapping an exercise in the plan (FR-028, T087). Available to every tier.
/// Lists only alternatives the server accepts (see [swapAlternatives]) and calls
/// `swap-exercise` with the chosen slug. Pops with the chosen exercise on success.
class ExerciseSwapSheet extends ConsumerStatefulWidget {
  const ExerciseSwapSheet({
    super.key,
    required this.planExerciseId,
    required this.currentExerciseSlug,
    this.currentName,
    required this.userEquipment,
    required this.userLimitations,
  });

  final String planExerciseId;
  final String currentExerciseSlug;

  /// Shown in the title; the generic title without it.
  final String? currentName;
  final List<String> userEquipment;
  final List<String> userLimitations;

  @override
  ConsumerState<ExerciseSwapSheet> createState() => _ExerciseSwapSheetState();
}

class _ExerciseSwapSheetState extends ConsumerState<ExerciseSwapSheet> {
  String? _swapping;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercisesAsync = ref.watch(exercisesProvider);

    final name = widget.currentName;
    return SheetFrame(
      height: 0.7,
      title: name == null ? l10n.swapTitle : l10n.swapFor(name),
      subtitle: l10n.swapSame,
      child: exercisesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => EmptyState(icon: CupertinoIcons.wifi_slash, title: l10n.swapTitle, text: l10n.swapFailed),
        data: (library) {
          final current = library.where((e) => e.slug == widget.currentExerciseSlug).firstOrNull;
          final alternatives = current == null
              ? const <ExerciseModel>[]
              : swapAlternatives(library,
                  current: current, equipment: widget.userEquipment, limitations: widget.userLimitations);
          if (alternatives.isEmpty) {
            return EmptyState(icon: CupertinoIcons.search, title: l10n.swapTitle, text: l10n.swapNoAlternatives);
          }
          final fr = Localizations.localeOf(context).languageCode == 'fr';
          return ListView(children: [
            TekGroup(inset: 84, footer: l10n.swapFree, children: [
              for (final e in alternatives)
                TekRow(
                  photo: e.slug,
                  title: fr ? e.nameFr : e.nameEn,
                  subtitle: equipmentLabels(e.equipment, l10n),
                  chevron: false,
                  trailing: _swapping == e.slug
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : null,
                  onTap: _swapping != null ? null : () => _swap(e),
                ),
            ]),
          ]);
        },
      ),
    );
  }

  Future<void> _swap(ExerciseModel exercise) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _swapping = exercise.slug);
    try {
      await ref.read(dioClientProvider).post<Map<String, dynamic>>(
        '/functions/v1/swap-exercise',
        data: {'plan_exercise_id': widget.planExerciseId, 'new_exercise_slug': exercise.slug},
      );
      if (mounted) Navigator.of(context).pop(exercise);
    } on DioException catch (e) {
      final code = (e.response?.data is Map) ? (e.response!.data as Map)['code'] : null;
      final message = switch (code) {
        'EXERCISE_NO_VIDEO' || 'EXERCISE_NOT_ALLOWED' || 'EXERCISE_NOT_EQUIVALENT' => l10n.swapNotAllowed,
        _ => l10n.swapFailed,
      };
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _swapping = null);
    }
  }
}
