// Free-tier rule-based plans (T036; FR-002, research §11). No AI call. Also the Pro fallback (FR-003b).
import { findSubstitute, isAllowed } from './exercise-substitution.ts';
import {
  type DraftExercise,
  type DraftPlan,
  type DraftSession,
  estimateSessionMinutes,
  type Library,
  type LibraryExercise,
  type PlanProfile,
} from './plan-draft.ts';
import { withReasons } from './exercise-reasons.ts';
import { type PhaseKey, phaseOf, phasesFor, type PlanPhase } from './plan-roadmap.ts';
import { VOLUME_BOUNDS } from './plan-validator.ts';
import { startingWeightKg } from './starting-weights.ts';
import { arrangeNear, arrangeOn, pickDays } from './training-days.ts';
import type { StrengthEstimates, TrainingGoal, TrainingLevel } from './types.ts';

export interface TemplateSessionDef {
  ref: string;
  day_of_week: number;
  name_en: string;
  name_fr: string;
  exercises: DraftExercise[];
}

/** Shape of content/templates/*.json and plan_templates.body. */
export interface PlanTemplateDef {
  slug: string;
  level: TrainingLevel;
  days_per_week: number;
  equipment_required: string[];
  name_en: string;
  name_fr: string;
  weeks_total: number;
  rationale_en: string;
  rationale_fr: string;
  sessions: TemplateSessionDef[];
  /** Present when the template is offered in the Pro plan library (FR-047). */
  catalog?: { order: number; goal: string; image: string; summary_en: string; summary_fr: string };
}

export interface BuilderProfile extends PlanProfile {
  goal: TrainingGoal;
  strength_estimates?: StrengthEstimates | null;
  /** Up to 3 focus muscles (FR-052); flow.ts passes them for Pro users only. */
  focus_muscles?: string[];
}

/** Focus-muscle choices (FR-052) → library `muscle_primary` values. */
export const FOCUS_MUSCLES: Record<string, string[]> = {
  chest: ['chest', 'upper_chest'],
  shoulders: ['shoulders', 'front_deltoid', 'rear_deltoid'],
  triceps: ['triceps'],
  back: ['lats', 'rhomboids'],
  biceps: ['biceps'],
  traps: ['traps'],
  forearms: ['forearms'],
  quads: ['quadriceps'],
  hamstrings: ['hamstrings'],
  glutes: ['glutes'],
  abductors: ['abductors'],
  adductors: ['adductors'],
  calves: ['calves'],
  abs: ['core'],
  lower_back: ['erectors'],
};
/** Extra weekly sets per focus muscle (FR-052). */
export const FOCUS_EXTRA_SETS = 2;
export const MAX_FOCUS_MUSCLES = 3;
const MAX_SETS_PER_EXERCISE = 6;
/** Share of the usual weight and sets in the lighter last week (FR-057). */
export const DELOAD_WEIGHT = 0.9;
const DELOAD_SETS = 0.6;

export interface TemplatePlanResult {
  plan: DraftPlan;
  template_slug: string;
  phases: PlanPhase[];
  rationale_en: string;
  rationale_fr: string;
  /** Localization keys for non-blocking cards (contracts/backend-api.md §1). */
  notices: string[];
}

export const MAX_FREE_SESSIONS = 4;
const MIN_EXERCISES = 3;
const MIN_SETS = 2;
const MIN_REST_SEC = 60;
const FULL_BODY = 'beginner-full-body-3x';
const DUMBBELL = 'home-dumbbell-3x';
const SPLIT = 'intermediate-ppl-4x';

/** Equipment first, then level, then goal. */
export function selectTemplateSlug(p: BuilderProfile): string {
  if (!p.equipment.includes('barbell')) return DUMBBELL;
  if (p.level === 'beginner') return FULL_BODY;
  return p.goal === 'muscle' || p.goal === 'strength' ? SPLIT : FULL_BODY;
}

export function buildTemplatePlan(
  templates: PlanTemplateDef[],
  profile: BuilderProfile,
  library: Library,
): TemplatePlanResult {
  const bySlug = new Map(templates.map((t) => [t.slug, t]));
  let template = mustGet(bySlug, selectTemplateSlug(profile));
  // A 4-day split is a poor fit for 1–2 days a week: use full body instead.
  if (profile.days_per_week <= 2 && template.sessions.length > 3) template = mustGet(bySlug, FULL_BODY);

  const notices: string[] = [];
  if (profile.days_per_week > MAX_FREE_SESSIONS) notices.push('free_plan_days_capped');

  const count = Math.min(profile.days_per_week, MAX_FREE_SESSIONS);
  const chosen = profile.training_days?.length ? pickDays(profile.training_days, count) : null;
  if (!chosen) return expand(template, weekPattern(scheduleWeek(template, count), profile, library), profile, library, notices);

  // FR-055: exact days. The best-fitting template first; when its sessions cannot sit on days next
  // to each other, a split that can (push/pull/legs, or upper and lower body in turn).
  const usual = weekPattern(scheduleWeek(template, count), profile, library);
  const options: Array<[PlanTemplateDef, () => TemplateSessionDef[] | null]> = [
    [template, () => usual],
    ...(count >= 3 && template.slug !== SPLIT && bySlug.has(SPLIT)
      ? [[bySlug.get(SPLIT)!, () => weekPattern(scheduleWeek(bySlug.get(SPLIT)!, count), profile, library)] as [PlanTemplateDef, () => TemplateSessionDef[]]]
      : []),
    [template, () => {
      const split = upperLower(template, count, profile, library);
      return split && weekPattern(split, profile, library);
    }],
  ];
  for (const [source, build] of options) {
    const week = build();
    const placed = week && arrangeOn(week, chosen, library);
    if (placed) return expand(source, placed, profile, library, notices);
  }
  const near = arrangeNear(usual, chosen, library) ?? usual;
  return expand(template, near, profile, library, [...notices, 'training_days_adjusted']);
}

const LOWER_BODY = new Set(['quadriceps', 'hamstrings', 'glutes', 'calves', 'adductors', 'abductors', 'erectors', 'core']);

/** The template's own exercises as alternating upper and lower sessions; null when a half is too thin. */
function upperLower(template: PlanTemplateDef, count: number, profile: BuilderProfile, library: Library): TemplateSessionDef[] | null {
  const seen = new Set<string>();
  const all = template.sessions.flatMap((s) => adaptExercises(s.exercises, profile, library))
    .filter((e) => !seen.has(e.exercise_slug) && seen.add(e.exercise_slug));
  const isLower = (e: DraftExercise) => (library.get(e.exercise_slug)?.muscle_primary ?? []).some((m) => LOWER_BODY.has(m));
  const halves = [
    { ref: 'upper', day_of_week: 1, name_en: 'Upper body strength', name_fr: 'Force du haut du corps', exercises: all.filter((e) => !isLower(e)).slice(0, 5) },
    { ref: 'lower', day_of_week: 2, name_en: 'Lower body strength', name_fr: 'Force du bas du corps', exercises: all.filter(isLower).slice(0, 5) },
  ];
  if (halves.some((h) => h.exercises.length < MIN_EXERCISES)) return null;
  return Array.from({ length: count }, (_, i) => halves[i % 2]);
}

/**
 * A program the Pro user picked from the plan library (FR-047): its own days and sessions, adapted
 * to the user's equipment, limitations, session length and level volume maximum, with starting
 * weights. Throws when the slug is not a library program.
 */
export function buildProgramPlan(
  templates: PlanTemplateDef[],
  programSlug: string,
  profile: BuilderProfile,
  library: Library,
): TemplatePlanResult {
  const template = templates.find((t) => t.slug === programSlug && t.catalog);
  if (!template) throw new Error(`Program '${programSlug}' is not in the plan library`);
  const own = weekPattern(template.sessions, profile, library);
  // FR-055: the chosen days when their number matches the program's; otherwise its own schedule.
  const placed = profile.training_days?.length === own.length
    ? arrangeOn(own, pickDays(profile.training_days, own.length), library)
    : null;
  return expand(template, placed ?? own, profile, library, []);
}

/** One week of sessions fitted to the user: equipment, limitations, length, focus and volume. */
function weekPattern(week: TemplateSessionDef[], profile: BuilderProfile, library: Library): TemplateSessionDef[] {
  const fitted = week
    .map((s) => ({ ...s, exercises: fitSession(adaptExercises(s.exercises, profile, library), profile.session_length_min) }));
  const focused = addFocusSets(fitted, profile.focus_muscles ?? [], library);
  return capWeeklyVolume(focused, VOLUME_BOUNDS[profile.level].max, library);
}

/** Repeats the week for the whole plan, following its phases (FR-057), with weights and reasons. */
function expand(
  template: PlanTemplateDef,
  pattern: TemplateSessionDef[],
  profile: BuilderProfile,
  library: Library,
  notices: string[],
): TemplatePlanResult {
  const phases = phasesFor(template.weeks_total);
  const byPhase = new Map<PhaseKey, TemplateSessionDef[]>(
    phases.map((p) => [p.key, withWeights(applyPhase(pattern, p.key, profile, library), p.key, profile, library)]),
  );
  const sessions: DraftSession[] = [];
  for (let week = 1; week <= template.weeks_total; week++) {
    for (const s of byPhase.get(phaseOf(phases, week))!) {
      sessions.push({
        week_number: week,
        day_of_week: s.day_of_week,
        name_en: s.name_en,
        name_fr: s.name_fr,
        exercises: s.exercises.map((e) => ({ ...e })),
      });
    }
  }
  const plan = { name_en: template.name_en, name_fr: template.name_fr, weeks_total: template.weeks_total, sessions };
  return {
    plan: withReasons(plan, library, { focusMuscles: focusLibraryMuscles(profile), limitations: profile.limitations }),
    template_slug: template.slug,
    phases,
    rationale_en: template.rationale_en,
    rationale_fr: template.rationale_fr,
    notices,
  };
}

/** Library muscles of the user's focus groups. */
export const focusLibraryMuscles = (p: BuilderProfile): string[] =>
  (p.focus_muscles ?? []).slice(0, MAX_FOCUS_MUSCLES).flatMap((f) => FOCUS_MUSCLES[f] ?? []);

/**
 * Build: one more set on the first exercise of each session, when it still fits the session length.
 * Push: that lift two reps lower and slightly harder. Lighter week: fewer sets, less effort.
 */
function applyPhase(week: TemplateSessionDef[], phase: PhaseKey, profile: BuilderProfile, library: Library): TemplateSessionDef[] {
  if (phase === 'find') return week;
  const effort = (e: DraftExercise, by: number) =>
    typeof e.rpe_target === 'number' ? { rpe_target: Math.min(9, Math.max(5, e.rpe_target + by)) } : {};
  if (phase === 'deload') {
    return week.map((s) => ({
      ...s,
      exercises: s.exercises.map((e) => ({ ...e, sets: Math.max(MIN_SETS, Math.ceil(e.sets * DELOAD_SETS)), ...effort(e, -1) })),
    }));
  }
  const out = week.map((s) => {
    const [main, ...rest] = s.exercises;
    if (!main) return s;
    const more = { ...main, sets: Math.min(MAX_SETS_PER_EXERCISE, main.sets + 1) };
    const fits = estimateSessionMinutes([more, ...rest]) <= profile.session_length_min;
    const lead = fits ? more : { ...main };
    const loaded = startingWeightKg(library.get(main.exercise_slug)!, main, profile.level, null) > 0;
    if (phase === 'push' && loaded) {
      lead.reps_min = Math.max(3, main.reps_min - 2);
      lead.reps_max = Math.max(lead.reps_min, main.reps_max - 2);
      Object.assign(lead, effort(main, 0.5));
    }
    return { ...s, exercises: [lead, ...rest] };
  });
  return capWeeklyVolume(out, VOLUME_BOUNDS[profile.level].max, library);
}

function withWeights(week: TemplateSessionDef[], phase: PhaseKey, profile: BuilderProfile, library: Library): TemplateSessionDef[] {
  return week.map((s) => ({
    ...s,
    exercises: s.exercises.map((e) => ({
      ...e,
      suggested_weight_kg: phaseWeightKg(library.get(e.exercise_slug)!, e, phase, profile),
    })),
  }));
}

/** The starting weight, a tenth lighter in the last week. */
export function phaseWeightKg(ex: LibraryExercise, e: DraftExercise, phase: PhaseKey, profile: BuilderProfile): number {
  return startingWeightKg(ex, e, profile.level, profile.strength_estimates, phase === 'deload' ? DELOAD_WEIGHT : 1);
}

function mustGet(map: Map<string, PlanTemplateDef>, slug: string): PlanTemplateDef {
  const t = map.get(slug);
  if (!t) throw new Error(`Template '${slug}' is not loaded`);
  return t;
}

/** Picks the sessions for `count` days and their weekdays (no two consecutive days for full body). */
function scheduleWeek(template: PlanTemplateDef, count: number): TemplateSessionDef[] {
  const s = template.sessions;
  if (count <= s.length) {
    if (count === 1) return [{ ...s[0], day_of_week: 1 }];
    if (count === 2) return [{ ...s[0], day_of_week: 1 }, { ...s[1], day_of_week: 4 }];
    return s.slice(0, count);
  }
  // More days than the template has: repeat from the start on the free days, Sunday first.
  const used = new Set(s.map((x) => x.day_of_week));
  const freeDays = [7, 6, 4, 2].filter((d) => !used.has(d));
  const extra = Array.from({ length: count - s.length }, (_, i) => ({ ...s[i % s.length], day_of_week: freeDays[i] }));
  return [...s, ...extra].sort((a, b) => a.day_of_week - b.day_of_week);
}

/** Replaces exercises the user cannot do; drops one with no valid substitute. */
function adaptExercises(exercises: DraftExercise[], profile: PlanProfile, library: Library): DraftExercise[] {
  const out: DraftExercise[] = [];
  const inSession = new Set<string>();
  for (const e of exercises) {
    const ex = library.get(e.exercise_slug);
    if (ex && ex.video_front_url && isAllowed(ex, profile) && !inSession.has(ex.slug)) {
      out.push({ ...e });
      inSession.add(ex.slug);
      continue;
    }
    const sub = findSubstitute(e.exercise_slug, profile, library, { exclude: new Set(inSession) });
    if (sub) {
      out.push({ ...e, exercise_slug: sub.slug, replaced_slug: e.exercise_slug });
      inSession.add(sub.slug);
    }
  }
  return out;
}

/**
 * Keeps weekly sets per primary muscle at or below the level maximum (FR-002a, Constitution III):
 * a repeated session or a substitution can push a template over it. Takes one set at a time from
 * the exercise with the most sets that trains the over-limit muscle, never below MIN_SETS.
 */
function capWeeklyVolume(sessions: TemplateSessionDef[], max: number, library: Library): TemplateSessionDef[] {
  const out = sessions.map((s) => ({ ...s, exercises: s.exercises.map((e) => ({ ...e })) }));
  const all = out.flatMap((s) => s.exercises);
  const muscles = (e: DraftExercise) => library.get(e.exercise_slug)?.muscle_primary ?? [];
  const setsFor = (m: string) => all.filter((e) => muscles(e).includes(m)).reduce((n, e) => n + e.sets, 0);
  for (;;) {
    const over = [...new Set(all.flatMap(muscles))].find((m) => setsFor(m) > max);
    if (!over) return out;
    const candidates = all.filter((e) => muscles(e).includes(over) && e.sets > MIN_SETS);
    if (candidates.length === 0) return out; // cannot trim further; the validator reports it
    candidates.reduce((a, b) => (b.sets > a.sets ? b : a)).sets--;
  }
}

/** Trims accessories from the end (keeping ≥ 3), then sets, then rest, until the session fits. */
function fitSession(exercises: DraftExercise[], minutes: number): DraftExercise[] {
  const list = exercises.map((e) => ({ ...e }));
  const fits = () => estimateSessionMinutes(list) <= minutes;
  while (!fits() && list.length > MIN_EXERCISES) list.pop();
  while (!fits() && list.some((e) => e.sets > MIN_SETS)) {
    const biggest = list.reduce((a, b) => (b.sets > a.sets ? b : a));
    biggest.sets--;
  }
  while (!fits() && list.some((e) => e.rest_sec > MIN_REST_SEC)) {
    const longest = list.reduce((a, b) => (b.rest_sec > a.rest_sec ? b : a));
    longest.rest_sec = Math.max(MIN_REST_SEC, longest.rest_sec - 15);
  }
  return list;
}

/**
 * FR-052: up to FOCUS_EXTRA_SETS more sets a week for each focus muscle, one set at a time on the
 * first exercise of each session that trains it, spread across the week. The level maximum is
 * applied afterwards by capWeeklyVolume, so focus never pushes a plan past it.
 */
export function addFocusSets(sessions: TemplateSessionDef[], focus: string[], library: Library): TemplateSessionDef[] {
  const out = sessions.map((s) => ({ ...s, exercises: s.exercises.map((e) => ({ ...e })) }));
  for (const f of focus.slice(0, MAX_FOCUS_MUSCLES)) {
    const muscles = FOCUS_MUSCLES[f] ?? [];
    let added = 0;
    for (let pass = 0; pass < FOCUS_EXTRA_SETS && added < FOCUS_EXTRA_SETS; pass++) {
      for (const s of out) {
        if (added >= FOCUS_EXTRA_SETS) break;
        const target = s.exercises.find((e) =>
          (library.get(e.exercise_slug)?.muscle_primary ?? []).some((m) => muscles.includes(m)) &&
          e.sets < MAX_SETS_PER_EXERCISE
        );
        if (target) [target.sets, added] = [target.sets + 1, added + 1];
      }
    }
  }
  return out;
}
