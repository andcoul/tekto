/// Read models for a live workout, built from the device cache only (Constitution I).
library;

/// One exercise slot of today's session, with the exercise text in both languages.
class LiveExercise {
  const LiveExercise({
    required this.planExerciseId,
    required this.slug,
    required this.nameEn,
    required this.nameFr,
    required this.cuesEn,
    required this.cuesFr,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSec,
    this.rpeTarget,
    this.rirTarget,
    this.suggestedWeightKg,
    this.startWeightKg,
    this.videoUrl,
    this.captions = const {},
    this.localVideoPath,
    this.localCaptions = const {},
    this.formCheckSupported = false,
    this.equipment = const [],
    this.last,
    this.weightReason,
    this.adaptReasonEn,
    this.adaptReasonFr,
    this.reasonEn,
    this.reasonFr,
  });

  final String planExerciseId;
  final String slug;
  final String nameEn;
  final String nameFr;
  final List<String> cuesEn;
  final List<String> cuesFr;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSec;
  final double? rpeTarget;

  /// Reps in reserve target (0–5). Effort is always logged as RPE (FR-007).
  final int? rirTarget;
  final double? suggestedWeightKg;

  /// What the first set is pre-filled with (FR-009, T136): the last weight lifted for this
  /// exercise in an earlier workout, unless the plan was adapted after it; else the plan value.
  final double? startWeightKg;
  final String? videoUrl;
  final Map<String, String> captions;
  final String? localVideoPath;
  final Map<String, String> localCaptions;
  final bool formCheckSupported;

  /// The last set logged for this exercise in a finished workout; null without history (FR-060).
  final LastSet? last;

  /// Why today's start weight is higher, equal or lower than [last]; null without history.
  final WeightReason? weightReason;

  /// What the weekly adaptation said about this exercise, when it changed the weight.
  final String? adaptReasonEn;
  final String? adaptReasonFr;

  /// Why the exercise is in the plan (FR-058).
  final String? reasonEn;
  final String? reasonFr;

  String? adaptReason(String lang) => lang == 'fr' ? adaptReasonFr : adaptReasonEn;

  /// Equipment the exercise needs; barbell exercises offer the plate calculator (FR-042).
  final List<String> equipment;
  // A bodyweight move on a bar (inverted row) is not loaded, so it gets no plate calculator (T156).
  bool get usesBarbell => equipment.contains('barbell') && !equipment.contains('bodyweight');

  String name(String lang) => lang == 'fr' ? nameFr : nameEn;

  /// The first 3 technique cues (US2 acceptance scenario 2).
  List<String> keyCues(String lang) => (lang == 'fr' ? cuesFr : cuesEn).take(3).toList();
}

/// The newest logged set of an exercise from an earlier workout.
class LastSet {
  const LastSet({required this.weightKg, required this.reps, this.rpe});
  final double weightKg;
  final int reps;
  final double? rpe;
}

/// Why today's start weight differs from last time (FR-060).
enum WeightReason { higher, same, lower, lighterWeek }

/// Today's start weight and why, from the last set and the plan (FR-009, FR-057, FR-060).
///
/// History wins over the plan, unless the plan was adapted after that workout ([adapted]). In a
/// lighter week the start is 90 % of the last working weight, unless the last set was already
/// logged in a lighter week ([lastWasLighter]).
({double? startKg, WeightReason? reason}) startWeight({
  required LastSet? last,
  required double? suggestedKg,
  required bool adapted,
  required bool lighterWeek,
  required bool lastWasLighter,
  double stepKg = 2.5,
}) {
  if (last == null) return (startKg: suggestedKg, reason: null);
  double start;
  if (adapted && suggestedKg != null) {
    start = suggestedKg;
  } else if (lighterWeek && !lastWasLighter) {
    start = (last.weightKg * 0.9 / stepKg).round() * stepKg;
  } else {
    start = last.weightKg;
  }
  final diff = start - last.weightKg;
  final reason = diff.abs() < 0.05
      ? WeightReason.same
      : diff > 0
          ? WeightReason.higher
          : lighterWeek
              ? WeightReason.lighterWeek
              : WeightReason.lower;
  return (startKg: start, reason: reason);
}

class LiveSession {
  const LiveSession(
      {required this.sessionId,
      required this.nameEn,
      required this.nameFr,
      required this.exercises,
      this.estimatedMin,
      this.dayOfWeek = 1});

  final String sessionId;
  final String nameEn;
  final String nameFr;
  final int? estimatedMin;

  /// 1 = Monday … 7 = Sunday.
  final int dayOfWeek;
  final List<LiveExercise> exercises;

  String name(String lang) => lang == 'fr' ? nameFr : nameEn;
}

/// A set already saved on the device.
class LoggedSet {
  const LoggedSet({
    required this.id,
    required this.planExerciseId,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.rpe,
    this.isPr = false,
  });

  final String id;
  final String planExerciseId;
  final int setNumber;
  final double weightKg;
  final int reps;
  final double? rpe;
  final bool isPr;
}

/// Today's entry on the home screen.
sealed class TodayStatus {
  const TodayStatus();
}

class NoActivePlan extends TodayStatus {
  const NoActivePlan();
}

class RestDay extends TodayStatus {
  const RestDay();
}

class TrainingDay extends TodayStatus {
  const TrainingDay({
    required this.sessionId,
    required this.nameEn,
    required this.nameFr,
    required this.muscleGroups,
    required this.estimatedMin,
    this.exerciseSlugs = const [],
  });

  final String sessionId;
  final String nameEn;
  final String nameFr;
  final List<String> muscleGroups;
  final int? estimatedMin;

  /// The session's exercises in order; the first one's photo stands for the session.
  final List<String> exerciseSlugs;

  String name(String lang) => lang == 'fr' ? nameFr : nameEn;
}

/// Totals shown on the workout summary (US2 acceptance scenario 4).
class WorkoutSummary {
  const WorkoutSummary({
    required this.workoutLogId,
    required this.startedAt,
    required this.totalVolumeKg,
    required this.exercisesCompleted,
    required this.prCount,
    this.setCount = 0,
    this.records = const [],
    this.setsPerExercise = const {},
    this.setsPerMuscle = const {},
  });

  final String workoutLogId;
  final DateTime startedAt;

  /// Σ weight × reps over every logged set, in kg.
  final double totalVolumeKg;
  final int exercisesCompleted;
  final int prCount;
  final int setCount;

  /// The best record of each exercise that set one.
  final List<({String nameEn, String nameFr, double weightKg, int reps})> records;

  /// Sets by exercise, in the order they were done.
  final Map<({String slug, String nameEn, String nameFr}), int> setsPerExercise;

  /// Sets by muscle group (primary muscles).
  final Map<String, int> setsPerMuscle;
}

/// The profile settings the workout screens need, with safe defaults offline.
class UserPrefs {
  const UserPrefs(
      {this.unit = 'kg', this.healthSyncEnabled = false, this.equipment = const [], this.limitations = const []});

  /// 'kg' | 'lb' (FR-034).
  final String unit;
  final bool healthSyncEnabled;

  /// Used to list swap alternatives (FR-028).
  final List<String> equipment;
  final List<String> limitations;
}
