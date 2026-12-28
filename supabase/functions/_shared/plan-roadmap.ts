// Plan roadmap (FR-057): the phases of a plan and the estimated strength range for its last week.
// Pure and deterministic; used by the template builder, the AI prompt and generate-plan.
import type { DraftPlan } from './plan-draft.ts';
import { e1rm, LIFT_SLUGS } from './starting-weights.ts';
import type { StrengthEstimates } from './types.ts';

export type PhaseKey = 'find' | 'build' | 'push' | 'deload';
export interface PlanPhase {
  key: PhaseKey;
  from_week: number;
  to_week: number;
}
export interface PlanTarget {
  exercise_slug: string;
  now_kg: number;
  low_kg: number;
  high_kg: number;
}

/** Find your weights → build (more sets) → push (heavier sets) → one lighter week. */
export function phasesFor(weeksTotal: number): PlanPhase[] {
  const find = Math.max(1, Math.round(weeksTotal * 0.25));
  const middle = weeksTotal - find - 1;
  const push = Math.max(1, Math.floor(middle * 0.4));
  const build = middle - push;
  const out: PlanPhase[] = [];
  let week = 1;
  for (const [key, length] of [['find', find], ['build', build], ['push', push], ['deload', 1]] as [PhaseKey, number][]) {
    if (length < 1) continue;
    out.push({ key, from_week: week, to_week: week + length - 1 });
    week += length;
  }
  return out;
}

export const phaseOf = (phases: PlanPhase[], week: number): PhaseKey =>
  phases.find((p) => week >= p.from_week && week <= p.to_week)?.key ?? 'find';

/**
 * Estimated one-rep max gain over 8 weeks. Conservative range for steady training; it is shown as
 * an estimate and must be reviewed by a qualified coach before release (T229).
 */
const GAIN_8_WEEKS = { low: 0.05, high: 0.09 };

/** One range per lift the user entered that the plan really trains. */
export function targetsFor(plan: DraftPlan, estimates: StrengthEstimates | null | undefined): PlanTarget[] {
  const inPlan = new Set(plan.sessions.flatMap((s) => s.exercises.map((e) => e.exercise_slug)));
  const scale = plan.weeks_total / 8;
  const seen = new Set<string>();
  const out: PlanTarget[] = [];
  for (const [key, set] of Object.entries(estimates ?? {})) {
    const slug = LIFT_SLUGS[key] ?? key;
    if (!set || !(set.weight_kg > 0) || !(set.reps > 0) || !inPlan.has(slug) || seen.has(slug)) continue;
    seen.add(slug);
    const now = e1rm(set.weight_kg, set.reps);
    out.push({
      exercise_slug: slug,
      now_kg: Math.round(now),
      low_kg: Math.round(now * (1 + GAIN_8_WEEKS.low * scale)),
      high_kg: Math.round(now * (1 + GAIN_8_WEEKS.high * scale)),
    });
  }
  return out;
}
