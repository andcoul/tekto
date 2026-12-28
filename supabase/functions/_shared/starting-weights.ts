// Starting weights (T113; US1 scenario 3, FR-009). Conservative by design: the first sessions
// should feel easy, and weekly adaptation (US5) progresses from there.
import type { LibraryExercise } from './plan-draft.ts';
import type { StrengthEstimates, StrengthLift, TrainingLevel } from './types.ts';

/** The original strength-check keys → library exercises. Every other key is an exercise slug (FR-056). */
export const LIFT_SLUGS: Record<string, string> = { squat: 'barbell-squat', bench_press: 'bench-press', deadlift: 'deadlift' };

/** Reps kept in reserve when converting an e1RM into a working weight (≈ RPE 7). */
const RESERVE_REPS = 3;

/**
 * Exercise → the strength-check lift it scales from, and the fraction of that lift's e1RM.
 * Dumbbell ratios are per hand. Exercises not listed use level defaults.
 */
const RATIOS: Record<string, { lift: StrengthLift; ratio: number }> = {
  'barbell-squat': { lift: 'squat', ratio: 1.0 },
  'goblet-squat': { lift: 'squat', ratio: 0.35 },
  'dumbbell-lunge': { lift: 'squat', ratio: 0.15 },
  'bench-press': { lift: 'bench_press', ratio: 1.0 },
  'dumbbell-bench-press': { lift: 'bench_press', ratio: 0.35 },
  'overhead-press': { lift: 'bench_press', ratio: 0.6 },
  'dumbbell-shoulder-press': { lift: 'bench_press', ratio: 0.22 },
  'barbell-row': { lift: 'bench_press', ratio: 0.7 },
  'dumbbell-row': { lift: 'bench_press', ratio: 0.3 },
  'lat-pulldown': { lift: 'bench_press', ratio: 0.65 },
  'deadlift': { lift: 'deadlift', ratio: 1.0 },
  'romanian-deadlift': { lift: 'deadlift', ratio: 0.6 },
  'hip-thrust': { lift: 'deadlift', ratio: 0.8 },
};

type Kind = 'barbell' | 'dumbbell' | 'cable' | 'bodyweight';

/** Conservative defaults when the lift was not estimated. */
const DEFAULTS: Record<Kind, Record<TrainingLevel, number>> = {
  barbell: { beginner: 20, intermediate: 40, advanced: 60 },
  dumbbell: { beginner: 4, intermediate: 10, advanced: 16 },
  cable: { beginner: 15, intermediate: 30, advanced: 45 },
  bodyweight: { beginner: 0, intermediate: 0, advanced: 0 },
};

const INCREMENT: Record<Kind, number> = { barbell: 2.5, dumbbell: 1, cable: 2.5, bodyweight: 0 };
const EMPTY_BAR_KG = 20;

function kindOf(ex: LibraryExercise): Kind {
  // A bodyweight move stays unloaded even when it needs a bar, bench or machine (inverted row,
  // pull-up, back extension), and band resistance is not in kilograms (T156, T157).
  if (ex.equipment.includes('bodyweight') || ex.equipment.includes('bands')) return 'bodyweight';
  if (ex.equipment.includes('barbell') || ex.equipment.includes('trap_bar')) return 'barbell';
  if (ex.equipment.includes('dumbbell')) return 'dumbbell';
  // Smith bars are counterbalanced and vary by model, so they start like a machine, not a 20 kg bar.
  if (ex.equipment.some((e) => e === 'cable' || e === 'machine' || e === 'smith_machine')) return 'cable';
  return 'bodyweight';
}

/** Epley estimate of a one-rep max. */
export const e1rm = (weightKg: number, reps: number) => weightKg * (1 + reps / 30);

type Estimate = { weight_kg: number; reps: number };
const usable = (e: Estimate | undefined): e is Estimate => !!e && e.weight_kg > 0 && e.reps > 0;

/** The one-rep max the known lifts imply for `slug`, or null: the lift itself, then a related one. */
function impliedMax(slug: string, estimates: StrengthEstimates | null | undefined): number | null {
  if (!estimates) return null;
  const known = new Map(
    Object.entries(estimates).filter(([, e]) => usable(e)).map(([key, e]) => [LIFT_SLUGS[key] ?? key, e1rm(e!.weight_kg, e!.reps)]),
  );
  const own = known.get(slug);
  if (own) return own;
  const target = RATIOS[slug];
  if (!target) return null;
  const base = known.get(LIFT_SLUGS[target.lift]);
  if (base) return base * target.ratio;
  // No base lift: scale from known relatives, taking the lowest estimate (conservative by design).
  const implied = [...known].filter(([k]) => RATIOS[k]?.lift === target.lift).map(([k, max]) => max / RATIOS[k].ratio * target.ratio);
  return implied.length ? Math.min(...implied) : null;
}

export function startingWeightKg(
  ex: LibraryExercise,
  reps: { reps_min: number; reps_max: number },
  level: TrainingLevel,
  estimates: StrengthEstimates | null | undefined,
  /** Share of the usual weight, below 1 in a lighter week (FR-057). */
  share = 1,
): number {
  const kind = kindOf(ex);
  if (kind === 'bodyweight') return 0;

  let weight = DEFAULTS[kind][level];
  const max = impliedMax(ex.slug, estimates);
  if (max) weight = max / (1 + (reps.reps_max + RESERVE_REPS) / 30);

  const step = INCREMENT[kind];
  const rounded = Math.floor(weight * share / step) * step;
  const floor = kind === 'barbell' ? EMPTY_BAR_KG : step;
  return Math.max(rounded, floor, 0);
}
