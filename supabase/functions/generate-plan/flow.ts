// generate-plan decision flow (T037; FR-002, FR-002a, FR-003b; research §11–§12).
// Pure apart from the injected AI call and clock, so every branch is unit-tested.
import { findSubstitute, isAllowed } from '../_shared/exercise-substitution.ts';
import type { DraftPlan, Library } from '../_shared/plan-draft.ts';
import { MAX_SESSIONS_PER_WEEK, validatePlan } from '../_shared/plan-validator.ts';
import {
  type BuilderProfile,
  buildProgramPlan,
  buildTemplatePlan,
  focusLibraryMuscles,
  phaseWeightKg,
  type PlanTemplateDef,
} from '../_shared/template-plan-builder.ts';
import { withReasons } from '../_shared/exercise-reasons.ts';
import { phaseOf, phasesFor, type PlanPhase, type PlanTarget, targetsFor } from '../_shared/plan-roadmap.ts';
import type { PlanSource } from '../_shared/types.ts';

export type AiPlan = DraftPlan & {
  rationale_en: string;
  rationale_fr: string;
  /** One per distinct exercise (FR-058); missing ones get the rule-based text. */
  exercise_reasons?: { exercise_slug: string; reason_en: string; reason_fr: string }[];
};

export interface FlowInput {
  profile: BuilderProfile;
  isPro: boolean;
  consentAt: string | null;
  hasActivePlan: boolean;
  forceRegenerate: boolean;
  /** A program from the Pro plan library (FR-047); replaces the AI plan for this request. */
  programSlug?: string | null;
}

export interface FlowDeps {
  templates: PlanTemplateDef[];
  library: Library;
  /**
   * One Claude attempt for `profile` (days already capped at MAX_SESSIONS_PER_WEEK).
   * `previousErrors` is null on the first attempt. Throws when unavailable.
   */
  generateAiPlan: (previousErrors: string[] | null, profile: BuilderProfile) => Promise<AiPlan>;
  nowMs: () => number;
}

export type FlowResult =
  | {
    ok: true;
    plan: DraftPlan;
    source: PlanSource;
    template_slug: string | null;
    phases: PlanPhase[];
    targets: PlanTarget[];
    rationale_en: string;
    rationale_fr: string;
    fallback_notice: boolean;
    notices: string[];
    attempts: number;
  }
  | {
    ok: false;
    status: number;
    code: 'CONSENT_REQUIRED' | 'ACTIVE_PLAN_EXISTS' | 'PRO_REQUIRED' | 'PROGRAM_NOT_FOUND' | 'PROGRAM_NOT_SUITABLE';
    message: string;
    errors?: string[];
  };

/** 1 attempt + 2 retries (Constitution III). */
export const MAX_ATTEMPTS = 3;
/** No new attempt after this much of the 30 s budget (SC-002) is spent; the fallback is instant. */
export const RETRY_CUTOFF_MS = 20_000;

export async function runGeneratePlan(input: FlowInput, deps: FlowDeps): Promise<FlowResult> {
  if (!input.consentAt) {
    return { ok: false, status: 403, code: 'CONSENT_REQUIRED', message: 'Health-data consent is required before a plan is generated.' };
  }
  if (input.hasActivePlan && !input.forceRegenerate) {
    return { ok: false, status: 409, code: 'ACTIVE_PLAN_EXISTS', message: 'An active plan exists; pass force_regenerate to replace it.' };
  }

  // Focus muscles shape Pro plans only (FR-052).
  if (!input.isPro && input.profile.focus_muscles?.length) input = { ...input, profile: { ...input.profile, focus_muscles: [] } };
  if (input.programSlug) return programResult(input, input.programSlug, deps);
  if (!input.isPro) return templateResult(input, deps, 'template', 0);

  // At least one rest day per week (FR-002a): a Pro user who chose 7 days gets 6 sessions and a note.
  const notices: string[] = [];
  if (input.profile.days_per_week > MAX_SESSIONS_PER_WEEK) {
    input = { ...input, profile: { ...input.profile, days_per_week: MAX_SESSIONS_PER_WEEK } };
    notices.push('pro_plan_days_capped');
  }

  const started = deps.nowMs();
  let previousErrors: string[] | null = null;
  let attempts = 0;
  while (attempts < MAX_ATTEMPTS) {
    if (attempts > 0 && deps.nowMs() - started > RETRY_CUTOFF_MS) break;
    attempts++;
    let ai: AiPlan;
    try {
      ai = await deps.generateAiPlan(previousErrors, input.profile);
    } catch (err) {
      console.log(JSON.stringify({ event: 'plan_ai_unavailable', attempts, error: String(err) }));
      break;
    }

    const plan = withStartingWeights(substituteDisallowed(ai, input.profile, deps.library), input.profile, deps.library);
    const result = validatePlan(plan, input.profile, deps.library, 'ai');
    if (result.valid) {
      const reasons = new Map((ai.exercise_reasons ?? []).map((r) => [r.exercise_slug, r]));
      return {
        ok: true, source: 'ai', template_slug: null,
        plan: withReasons(plan, deps.library, { focusMuscles: focusLibraryMuscles(input.profile), limitations: input.profile.limitations }, reasons),
        phases: phasesFor(plan.weeks_total), targets: targetsFor(plan, input.profile.strength_estimates),
        rationale_en: ai.rationale_en, rationale_fr: ai.rationale_fr,
        fallback_notice: false, notices, attempts,
      };
    }
    previousErrors = result.errors.map((e) => e.message);
    console.log(JSON.stringify({ event: 'plan_validation_failed', attempts, errors: previousErrors }));
  }

  return templateResult(input, deps, 'template_fallback', attempts);
}

/** FR-047: a Pro user's chosen program, adapted and validated like any template plan. */
function programResult(input: FlowInput, slug: string, deps: FlowDeps): FlowResult {
  if (!input.isPro) {
    return { ok: false, status: 402, code: 'PRO_REQUIRED', message: 'The plan library is a Pro feature.' };
  }
  if (!deps.templates.some((t) => t.slug === slug && t.catalog)) {
    return { ok: false, status: 404, code: 'PROGRAM_NOT_FOUND', message: `No program '${slug}' in the plan library.` };
  }
  const t = buildProgramPlan(deps.templates, slug, input.profile, deps.library);
  const check = validatePlan(t.plan, input.profile, deps.library, 'template');
  if (!check.valid) {
    // The current plan stays active; the app says this program does not fit and why.
    return {
      ok: false, status: 422, code: 'PROGRAM_NOT_SUITABLE',
      message: 'This program cannot be fitted to your equipment and limitations.',
      errors: check.errors.map((e) => e.message),
    };
  }
  return {
    ok: true, plan: t.plan, source: 'template', template_slug: t.template_slug,
    phases: t.phases, targets: targetsFor(t.plan, input.profile.strength_estimates),
    rationale_en: t.rationale_en, rationale_fr: t.rationale_fr,
    fallback_notice: false, notices: [], attempts: 0,
  };
}

function templateResult(input: FlowInput, deps: FlowDeps, source: PlanSource, attempts: number): FlowResult {
  const t = buildTemplatePlan(deps.templates, input.profile, deps.library);
  return {
    ok: true,
    plan: t.plan,
    source,
    template_slug: t.template_slug,
    phases: t.phases,
    targets: targetsFor(t.plan, input.profile.strength_estimates),
    rationale_en: t.rationale_en,
    rationale_fr: t.rationale_fr,
    fallback_notice: source === 'template_fallback',
    notices: t.notices,
    attempts,
  };
}

/**
 * Replaces exercises that are unknown-but-substitutable, have no video, need unavailable equipment
 * or are contraindicated (FR-003b step 1) — no AI call. Anything without a substitute is left for
 * the validator to report.
 */
function substituteDisallowed(plan: AiPlan, profile: BuilderProfile, library: Library): DraftPlan {
  return {
    name_en: plan.name_en,
    name_fr: plan.name_fr,
    weeks_total: plan.weeks_total,
    sessions: plan.sessions.map((s) => {
      const used = new Set<string>();
      const exercises = s.exercises.map((e) => {
        const ex = library.get(e.exercise_slug);
        const ok = ex && ex.video_front_url && isAllowed(ex, profile);
        if (ok) {
          used.add(e.exercise_slug);
          return { ...e };
        }
        const sub = findSubstitute(e.exercise_slug, profile, library, { exclude: used });
        if (!sub) return { ...e };
        used.add(sub.slug);
        return { ...e, exercise_slug: sub.slug, replaced_slug: e.exercise_slug };
      });
      return { ...s, exercises };
    }),
  };
}

/** Fills `suggested_weight_kg` where the AI left it empty (US1 scenario 3). */
function withStartingWeights(plan: DraftPlan, profile: BuilderProfile, library: Library): DraftPlan {
  const phases = phasesFor(plan.weeks_total);
  return {
    ...plan,
    sessions: plan.sessions.map((s) => ({
      ...s,
      exercises: s.exercises.map((e) => {
        const ex = library.get(e.exercise_slug);
        if (!ex || typeof e.suggested_weight_kg === 'number') return e;
        return { ...e, suggested_weight_kg: phaseWeightKg(ex, e, phaseOf(phases, s.week_number), profile) };
      }),
    })),
  };
}
