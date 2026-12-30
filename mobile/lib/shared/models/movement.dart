// How the gallery and the library sort the exercises (design of 2026-12-30): by movement, and by
// how hard a move is to learn.
import '../../core/l10n/gen/app_localizations.dart';
import 'exercise_model.dart';
import 'muscle_groups.dart';

enum Movement {
  legs,
  push,
  pull,
  core,
  fullBody;

  String label(AppLocalizations l) => switch (this) {
        Movement.legs => l.galleryLegs,
        Movement.push => l.galleryPush,
        Movement.pull => l.galleryPull,
        Movement.core => l.galleryCore,
        Movement.fullBody => l.galleryFullBody,
      };
}

/// Lifts that load the legs and the upper body together.
const _fullBody = {
  'deadlift', 'sumo-deadlift', 'deficit-deadlift', 'trap-bar-deadlift',
  'rack-pull', 'kettlebell-deadlift', //
  'kettlebell-swing', 'push-press',
};

const _groups = {
  Movement.legs: {'quads', 'hamstrings', 'glutes', 'abductors', 'adductors', 'calves'},
  Movement.push: {'chest', 'shoulders', 'triceps'},
  Movement.pull: {'back', 'biceps', 'traps', 'forearms'},
  Movement.core: {'abs', 'lower_back'},
};

/// Rear shoulders are trained by pulling.
const _pulls = {
  'face-pull', 'band-face-pull', 'band-pull-apart', 'rear-delt-fly',
  'reverse-pec-deck', 'upright-row', //
};

/// Where the exercise stands in a list that shows it once.
Movement movementOf(ExerciseModel e) => _fullBody.contains(e.slug) ? Movement.fullBody : _byMuscle(e);

/// A full-body lift also answers to the muscles it trains most.
bool isMovement(ExerciseModel e, Movement m) => movementOf(e) == m || _byMuscle(e) == m;

Movement _byMuscle(ExerciseModel e) {
  if (_pulls.contains(e.slug)) return Movement.pull;
  final group = e.musclePrimary.map(muscleGroupOf).nonNulls.firstOrNull;
  return _groups.entries.where((g) => g.value.contains(group)).firstOrNull?.key ?? Movement.fullBody;
}

const _hard = {
  'ab-wheel-rollout', 'chest-dip', 'chin-up', 'deadlift', 'deficit-deadlift',
  'front-squat', 'hanging-leg-raise', //
  'pause-squat', 'pendlay-row', 'pull-up', 'push-press', 'single-leg-rdl',
  'sumo-deadlift', 'z-press',
};

const _easy = {
  'band-chest-press', 'band-curl', 'band-face-pull', 'band-lateral-walk',
  'band-overhead-press', 'band-pull-apart', //
  'band-row', 'band-triceps-pushdown', 'barbell-curl', 'bench-dip',
  'bodyweight-lunge', 'bodyweight-squat',
  'cable-crunch', 'cable-curl', 'cable-fly', 'cable-kickback',
  'cable-lateral-raise', 'calf-raise',
  'concentration-curl', 'crunch', 'dumbbell-bench-press', 'dumbbell-curl',
  'dumbbell-floor-press', 'dumbbell-row',
  'dumbbell-shoulder-press', 'face-pull', 'front-raise', 'glute-bridge',
  'goblet-squat', 'hammer-curl',
  'incline-dumbbell-curl', 'incline-push-up', 'kettlebell-deadlift',
  'kettlebell-sumo-squat', 'lat-pulldown',
  'lateral-raise', 'leg-extension', 'leg-press', 'lying-leg-curl',
  'machine-chest-press',
  'overhead-triceps-extension', 'pallof-press', 'pec-deck', 'plank',
  'preacher-curl', 'push-up', 'rear-delt-fly',
  'reverse-crunch', 'reverse-curl', 'reverse-pec-deck', 'rope-pushdown',
  'seated-cable-row', 'seated-leg-curl',
  'side-plank', 'sit-up', 'straight-arm-pulldown',
};

/// How hard the move is to learn: 1 easy, 2 intermediate, 3 advanced.
int exerciseLevel(String slug) => _easy.contains(slug)
    ? 1
    : _hard.contains(slug)
        ? 3
        : 2;

String levelLabel(AppLocalizations l, int level) =>
    switch (level) { 1 => l.levelEasy, 3 => l.levelHard, _ => l.levelMedium };
