// T277 — how the gallery and the library sort the exercises, and names inside a sentence.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/models/movement.dart';
import 'package:tekto/shared/utils/names.dart';

void main() {
  final source =
      (jsonDecode(File('../content/exercises/exercises.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
  final all = [
    for (final e in source)
      ExerciseModel(
        slug: e['slug'] as String, nameEn: e['name_en'] as String, nameFr: e['name_fr'] as String, //
        equipment: (e['equipment'] as List).cast(), musclePrimary: (e['muscle_primary'] as List).cast(),
        muscleSecondary: (e['muscle_secondary'] as List).cast(), cuesEn: const [], cuesFr: const [],
        commonMistakesEn: const [], commonMistakesFr: const [], formCheckSupported: false, //
      ),
  ];
  ExerciseModel get(String slug) => all.firstWhere((e) => e.slug == slug);

  test('every exercise of the library has a movement, and each movement has exercises', () {
    expect(all.length, greaterThan(100));
    for (final (slug, movement) in [
      ('barbell-squat', Movement.legs),
      ('bench-press', Movement.push),
      ('pull-up', Movement.pull),
      ('face-pull', Movement.pull), // rear shoulders are trained by pulling
      ('crunch', Movement.core),
      ('deadlift', Movement.fullBody),
    ]) {
      expect(movementOf(get(slug)), movement, reason: slug);
    }
    for (final m in Movement.values) {
      expect(all.where((e) => movementOf(e) == m).length, greaterThan(4), reason: m.name);
    }
    // Only the lifts that load legs and upper body together are full body, not leftovers.
    expect(all.where((e) => movementOf(e) == Movement.fullBody).length, lessThan(12));
  });

  test('a full-body lift also shows under the muscles it trains most', () {
    final deadlift = get('deadlift');
    expect(isMovement(deadlift, Movement.fullBody), isTrue);
    expect([Movement.legs, Movement.pull, Movement.core].any((m) => isMovement(deadlift, m)), isTrue);
    expect(isMovement(deadlift, Movement.push), isFalse);
  });

  test('every level is used, and the obvious ones are right', () {
    expect(exerciseLevel('goblet-squat'), 1);
    expect(exerciseLevel('barbell-squat'), 2);
    expect(exerciseLevel('pull-up'), 3);
    final counts = [
      for (final n in [1, 2, 3]) all.where((e) => exerciseLevel(e.slug) == n).length
    ];
    expect(counts.every((n) => n > 8), isTrue, reason: '$counts');
  });

  test('a name inside a sentence keeps only the capitals it needs', () {
    expect(nameInSentence('Barbell Back Squat'), 'barbell back squat');
    expect(nameInSentence('Romanian Deadlift'), 'Romanian deadlift');
    expect(nameInSentence('EZ-Bar Curl'), 'EZ-Bar curl');
    expect(lowerFirst('Build'), 'build');
    expect(lowerFirst(''), '');
  });
}
