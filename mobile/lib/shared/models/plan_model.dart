import 'package:freezed_annotation/freezed_annotation.dart';

part 'plan_model.freezed.dart';
part 'plan_model.g.dart';

@freezed
abstract class PlanModel with _$PlanModel {
  const factory PlanModel({
    required String id,
    required String userId,
    required String name,
    required String status,
    required int weeksTotal,
    required int currentWeek,

    /// Monday in the user's time zone; week N = startDate + 7·(N−1) … +6.
    required DateTime startDate,
    @Default(0) int lastAdaptedWeek,

    /// 'ai' | 'template' | 'template_fallback'
    required String source,
    String? templateSlug,

    /// Deprecated: superseded by [source] / [templateSlug].
    String? generatedBy,
    String? rationaleEn,
    String? rationaleFr,
    @Default([]) List<PlanPhase> phases,
    @Default([]) List<StrengthTarget> targets,
    @Default([]) List<Map<String, dynamic>> adaptationLog,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _PlanModel;

  factory PlanModel.fromJson(Map<String, dynamic> json) => _$PlanModelFromJson(json);
}

@freezed
abstract class SessionModel with _$SessionModel {
  const factory SessionModel({
    required String id,
    required String planId,
    required int weekNumber,
    required int dayOfWeek,
    required String nameEn,
    required String nameFr,
    required List<String> muscleGroups,
    int? estimatedMin,
    required DateTime createdAt,
  }) = _SessionModel;

  factory SessionModel.fromJson(Map<String, dynamic> json) => _$SessionModelFromJson(json);
}

@freezed
abstract class PlanExerciseModel with _$PlanExerciseModel {
  const factory PlanExerciseModel({
    required String id,
    required String sessionId,
    required String exerciseSlug,
    required int sortOrder,
    required int sets,
    required int repsMin,
    required int repsMax,
    double? rpeTarget,
    required int restSec,
    double? suggestedWeightKg,
    String? reasonEn,
    String? reasonFr,
  }) = _PlanExerciseModel;

  factory PlanExerciseModel.fromJson(Map<String, dynamic> json) => _$PlanExerciseModelFromJson(json);
}

/// One phase of a plan (FR-057): 'find' | 'build' | 'push' | 'deload'.
@freezed
abstract class PlanPhase with _$PlanPhase {
  const PlanPhase._();
  const factory PlanPhase({
    required String key,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'from_week') required int fromWeek,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'to_week') required int toWeek,
  }) = _PlanPhase;

  factory PlanPhase.fromJson(Map<String, dynamic> json) => _$PlanPhaseFromJson(json);

  bool contains(int week) => week >= fromWeek && week <= toWeek;
}

/// Estimated one-rep-max range for the end of the plan (FR-057). Always shown as an estimate.
@freezed
abstract class StrengthTarget with _$StrengthTarget {
  const factory StrengthTarget({
    // ignore: invalid_annotation_target
    @JsonKey(name: 'exercise_slug') required String exerciseSlug,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'now_kg') required double nowKg,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'low_kg') required double lowKg,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'high_kg') required double highKg,
  }) = _StrengthTarget;

  factory StrengthTarget.fromJson(Map<String, dynamic> json) => _$StrengthTargetFromJson(json);
}

/// The phase that covers [week], or null for plans saved before phases existed.
PlanPhase? phaseAt(List<PlanPhase> phases, int week) {
  for (final p in phases) {
    if (p.contains(week)) return p;
  }
  return null;
}
