// T220 — exact days, phases, reasons, targets and any known lift (FR-055–FR-058).
import { assert, assertEquals } from 'jsr:@std/assert@1';
import { reasonFor } from './exercise-reasons.ts';
import { estimateSessionMinutes, type LibraryExercise, libraryFrom } from './plan-draft.ts';
import { phaseOf, phasesFor, targetsFor } from './plan-roadmap.ts';
import { validatePlan } from './plan-validator.ts';
import { startingWeightKg } from './starting-weights.ts';
import { addFocusSets, type BuilderProfile, buildProgramPlan, buildTemplatePlan, type PlanTemplateDef } from './template-plan-builder.ts';
import { arrangeNear, arrangeOn, pickDays } from './training-days.ts';

const read = (path: string) => JSON.parse(Deno.readTextFileSync(new URL(path, import.meta.url)));
const dir = new URL('../../../content/templates/', import.meta.url);
const ALL: PlanTemplateDef[] = [...Deno.readDirSync(dir)]
  .filter((f) => f.name.endsWith('.json') && !f.name.startsWith('package')).map((f) => read(`../../../content/templates/${f.name}`));
const LIBRARY = libraryFrom(read('../../../content/exercises/exercises.json') as LibraryExercise[]);

const profile = (o: Partial<BuilderProfile> = {}): BuilderProfile => ({
  goal: 'muscle', level: 'intermediate', equipment: ['barbell', 'dumbbell', 'cable', 'bench', 'bodyweight'],
  limitations: [], session_length_min: 60, days_per_week: 3, strength_estimates: null, ...o,
});
const on = (days: number[], o: Partial<BuilderProfile> = {}) => profile({ ...o, training_days: days, days_per_week: days.length });
const daysOf = (r: ReturnType<typeof buildTemplatePlan>, week = 1) => r.plan.sessions.filter((s) => s.week_number === week).map((s) => s.day_of_week);

Deno.test('phases cover every week once, for every plan length', () => {
  assertEquals(phasesFor(8), [
    { key: 'find', from_week: 1, to_week: 2 }, { key: 'build', from_week: 3, to_week: 5 },
    { key: 'push', from_week: 6, to_week: 7 }, { key: 'deload', from_week: 8, to_week: 8 },
  ]);
  for (let w = 4; w <= 12; w++) {
    const p = phasesFor(w);
    assertEquals(p[0].from_week, 1);
    assertEquals(p.at(-1), { key: 'deload', from_week: w, to_week: w });
    for (let i = 1; i < p.length; i++) assertEquals(p[i].from_week, p[i - 1].to_week + 1);
  }
});

Deno.test('the plan follows its phases: more sets, then heavier, then a lighter week', () => {
  const r = buildTemplatePlan(ALL, on([1, 3, 5]), LIBRARY);
  const sets = (w: number) => r.plan.sessions.filter((s) => s.week_number === w).flatMap((s) => s.exercises).reduce((n, e) => n + e.sets, 0);
  const first = (w: number) => r.plan.sessions.find((s) => s.week_number === w)!.exercises[0];
  assert(sets(3) > sets(1), 'build adds sets');
  assert(first(6).reps_max < first(1).reps_max, 'push lowers the reps of the main lift');
  assert(first(6).suggested_weight_kg! >= first(1).suggested_weight_kg!);
  assert(sets(8) < sets(1), 'the last week is lighter');
  assert(first(8).suggested_weight_kg! < first(1).suggested_weight_kg!);
});

Deno.test('sessions land on the chosen days; every combination gives a valid plan', () => {
  let exact = 0, total = 0;
  for (const equipment of [['barbell', 'dumbbell', 'cable', 'bench', 'bodyweight'], ['dumbbell', 'bodyweight']]) {
    for (const level of ['beginner', 'intermediate', 'advanced'] as const) {
      for (let mask = 1; mask < 127; mask++) {
        const days = [1, 2, 3, 4, 5, 6, 7].filter((d) => mask & (1 << (d - 1)));
        for (const minutes of [30, 60, 90]) {
          const p = on(days, { equipment, level, session_length_min: minutes });
          const r = buildTemplatePlan(ALL, p, LIBRARY);
          const v = validatePlan(r.plan, p, LIBRARY, 'template');
          assert(v.valid, `${equipment} ${level} ${days} ${minutes}: ${v.errors.map((e) => e.message).join('; ')}`);
          assertEquals(daysOf(r).length, Math.min(4, days.length));
          const kept = daysOf(r).every((d) => days.includes(d));
          assertEquals(r.notices.includes('training_days_adjusted'), !kept, `${days}`);
          total++;
          if (kept) exact++;
          for (const s of r.plan.sessions) assert(estimateSessionMinutes(s.exercises) <= minutes, `${days} ${s.week_number}`);
        }
      }
    }
  }
  assert(exact / total > 0.95, `only ${exact} of ${total} plans use the chosen days`);
});

Deno.test('Saturday and Sunday train the whole body over the two days', () => {
  const r = buildTemplatePlan(ALL, on([6, 7]), LIBRARY);
  assertEquals(daysOf(r), [6, 7]);
  const muscles = new Set(r.plan.sessions.filter((s) => s.week_number === 1)
    .flatMap((s) => s.exercises.flatMap((e) => LIBRARY.get(e.exercise_slug)!.muscle_primary)));
  for (const m of ['chest', 'lats', 'quadriceps']) assert(muscles.has(m), m);
});

Deno.test('pickDays spreads the days; arrangeNear moves as little as possible', () => {
  assertEquals(pickDays([1, 2, 3, 4, 5, 6], 3), [1, 3, 5]);
  assertEquals(pickDays([1, 2, 3, 4, 5, 6], 4).length, 4);
  assertEquals(pickDays([5, 1, 3], 4), [1, 3, 5]);
  const full = (d: number) => ({ day_of_week: d, exercises: [{ exercise_slug: 'barbell-squat', sets: 3, reps_min: 5, reps_max: 5, rest_sec: 90 }] });
  assertEquals(arrangeOn([full(1), full(2)], [1, 2], LIBRARY), null);
  assertEquals(arrangeNear([full(1), full(2)], [1, 2], LIBRARY)!.map((s) => s.day_of_week), [1, 3]);
});

Deno.test('a library program moves to the chosen days when it can', () => {
  const p = on([2, 3, 5, 6], { session_length_min: 75, equipment: ['barbell', 'dumbbell', 'cable', 'machine', 'bench', 'bodyweight'] });
  const r = buildProgramPlan(ALL, 'upper-lower-4x', p, LIBRARY);
  assertEquals(daysOf(r), [2, 3, 5, 6]);
  assert(validatePlan(r.plan, p, LIBRARY, 'template').valid);
  // A different number of days: the program keeps its own schedule.
  assertEquals(daysOf(buildProgramPlan(ALL, 'upper-lower-4x', on([1, 3], { session_length_min: 75 }), LIBRARY)), [1, 2, 4, 5]);
});

Deno.test('three focus muscles all get extra sets', () => {
  const ex = (exercise_slug: string) => ({ exercise_slug, sets: 3, reps_min: 8, reps_max: 10, rest_sec: 90 });
  const week = [{ ref: 'a', day_of_week: 1, name_en: 'A', name_fr: 'A', exercises: [ex('hip-thrust'), ex('bench-press'), ex('barbell-row')] }];
  assertEquals(addFocusSets(week, ['glutes', 'chest', 'back'], LIBRARY)[0].exercises.map((e) => e.sets), [5, 5, 5]);
});

Deno.test('every exercise has a reason in both languages; replacements and focus are named', () => {
  const r = buildTemplatePlan(ALL, on([1, 3, 5], { limitations: ['knee'], focus_muscles: ['chest'] }), LIBRARY);
  for (const s of r.plan.sessions) for (const e of s.exercises) assert(e.reason_en && e.reason_fr, e.exercise_slug);
  const bench = LIBRARY.get('bench-press')!;
  assertEquals(reasonFor(bench, { order: 2, focusMuscles: ['chest'], limitations: [] }).reason_en, 'Works your chest, one of your focus muscles.');
  const swapped = reasonFor(LIBRARY.get('hip-thrust')!, {
    order: 1, focusMuscles: [], limitations: ['knee'],
    replaced: { ...LIBRARY.get('barbell-squat')!, contraindications: ['knee'] },
  });
  assert(swapped.reason_en.includes('knee') && swapped.reason_fr.includes('genou'));
});

Deno.test('any known lift sets its own starting weight and the lifts that scale from it', () => {
  const press = LIBRARY.get('leg-press')!;
  const at8 = { reps_min: 6, reps_max: 8 };
  const known = startingWeightKg(press, at8, 'intermediate', { 'leg-press': { weight_kg: 120, reps: 10 } });
  assert(known > 100 && known < 130, `${known}`);
  const bench = LIBRARY.get('bench-press')!;
  const none = startingWeightKg(bench, at8, 'intermediate', null);
  const fromPress = startingWeightKg(bench, at8, 'intermediate', { 'overhead-press': { weight_kg: 60, reps: 5 } });
  assert(fromPress > none, `${fromPress} vs ${none}`);
  // The original keys still work.
  assertEquals(
    startingWeightKg(bench, at8, 'intermediate', { bench_press: { weight_kg: 80, reps: 5 } }),
    startingWeightKg(bench, at8, 'intermediate', { 'bench-press': { weight_kg: 80, reps: 5 } }),
  );
});

Deno.test('targets are given only for known lifts that the plan trains', () => {
  const p = on([1, 3, 5], { strength_estimates: { squat: { weight_kg: 60, reps: 8 }, 'leg-press': { weight_kg: 100, reps: 10 } } });
  const r = buildTemplatePlan(ALL, p, LIBRARY);
  assertEquals(targetsFor(r.plan, p.strength_estimates), [{ exercise_slug: 'barbell-squat', now_kg: 76, low_kg: 80, high_kg: 83 }]);
  assertEquals(targetsFor(r.plan, null), []);
  assertEquals(phaseOf(r.phases, 8), 'deload');
});

Deno.test('AI plans must use the chosen days; the lighter last week has no minimum', () => {
  const day = (w: number, d: number, sets: number) => ({
    week_number: w, day_of_week: d, name_en: 'x', name_fr: 'x',
    exercises: ['bench-press', 'barbell-row', 'barbell-squat', 'overhead-press'].map((s) => ({ exercise_slug: s, sets, reps_min: 6, reps_max: 8, rest_sec: 90 })),
  });
  const plan = { name_en: 'a', name_fr: 'a', weeks_total: 4, sessions: [1, 2, 3, 4].flatMap((w) => [1, 3, 5].map((d) => day(w, d, w === 4 ? 3 : 5))) };
  assert(validatePlan(plan, on([1, 3, 5]), LIBRARY, 'ai').valid, JSON.stringify(validatePlan(plan, on([1, 3, 5]), LIBRARY, 'ai').errors));
  const wrong = validatePlan(plan, on([2, 4, 6]), LIBRARY, 'ai');
  assert(wrong.errors.some((e) => e.code === 'TRAINING_DAYS'));
});
