// Why each exercise is in the plan (FR-058). Rule-based text for template plans, substitutes and
// any reason the model left out. Plain words, no medical advice (FR-019).
import type { DraftPlan, Library, LibraryExercise } from './plan-draft.ts';
import type { LimitationTag } from './types.ts';

const MUSCLE: Record<string, [string, string]> = {
  chest: ['chest', 'les pectoraux'], upper_chest: ['upper chest', 'le haut des pectoraux'],
  lats: ['back', 'le dos'], rhomboids: ['upper back', 'le haut du dos'], traps: ['traps', 'les trapèzes'],
  erectors: ['lower back', 'le bas du dos'], shoulders: ['shoulders', 'les épaules'],
  front_deltoid: ['front shoulders', "l'avant des épaules"], rear_deltoid: ['rear shoulders', "l'arrière des épaules"],
  quadriceps: ['quads', 'les quadriceps'], hamstrings: ['hamstrings', 'les ischio-jambiers'], glutes: ['glutes', 'les fessiers'],
  calves: ['calves', 'les mollets'], adductors: ['inner thighs', 'les adducteurs'], abductors: ['outer hips', 'les abducteurs'],
  biceps: ['biceps', 'les biceps'], triceps: ['triceps', 'les triceps'], forearms: ['forearms', 'les avant-bras'],
  core: ['core', 'les abdominaux'],
};
const AREA: Record<LimitationTag, [string, string]> = {
  knee: ['knee', 'votre genou'], lower_back: ['lower back', 'le bas de votre dos'], shoulder: ['shoulder', 'votre épaule'],
  wrist: ['wrist', 'votre poignet'], elbow: ['elbow', 'votre coude'], hip: ['hip', 'votre hanche'],
  ankle: ['ankle', 'votre cheville'], neck: ['neck', 'votre nuque'],
};

export interface ReasonContext {
  /** Position in the session, 0 = first. */
  order: number;
  /** Library muscles of the user's focus groups. */
  focusMuscles: string[];
  limitations: LimitationTag[];
  /** The planned exercise this one replaced, if any. */
  replaced?: LibraryExercise;
}

export function reasonFor(ex: LibraryExercise, c: ReasonContext): { reason_en: string; reason_fr: string } {
  const names = ex.muscle_primary.slice(0, 2).map((m) => MUSCLE[m] ?? [m.replaceAll('_', ' '), m.replaceAll('_', ' ')]);
  const en = names.map((n) => n[0]).join(' and ') || 'whole body';
  const fr = names.map((n) => n[1]).join(' et ') || 'tout le corps';

  const avoided = c.replaced?.contraindications.find((t) => c.limitations.includes(t));
  if (avoided) {
    return {
      reason_en: `Trains your ${en}, in place of a move that loads your ${AREA[avoided][0]} more.`,
      reason_fr: `Travaille ${fr}, à la place d'un mouvement qui sollicite plus ${AREA[avoided][1]}.`,
    };
  }
  const focus = ex.muscle_primary.find((m) => c.focusMuscles.includes(m));
  if (focus) {
    const f = MUSCLE[focus] ?? [focus, focus];
    return {
      reason_en: `Works your ${f[0]}, one of your focus muscles.`,
      reason_fr: `Travaille ${f[1]}, un de vos muscles prioritaires.`,
    };
  }
  if (c.order === 0) {
    return {
      reason_en: `The main lift of this session, for your ${en}.`,
      reason_fr: `L'exercice principal de la séance, pour ${fr}.`,
    };
  }
  if (ex.muscle_primary[0] === 'core') {
    return {
      reason_en: 'A stronger core helps you hold heavier lifts.',
      reason_fr: 'Un tronc plus solide aide à tenir des charges plus lourdes.',
    };
  }
  if (ex.equipment.includes('bodyweight')) {
    return { reason_en: `Trains your ${en} with your own bodyweight.`, reason_fr: `Travaille ${fr} au poids du corps.` };
  }
  if (ex.equipment.includes('machine') || ex.equipment.includes('smith_machine')) {
    return {
      reason_en: `Trains your ${en} on a stable machine, so you can focus on the effort.`,
      reason_fr: `Travaille ${fr} sur une machine stable, pour vous concentrer sur l'effort.`,
    };
  }
  return {
    reason_en: `Adds weekly work for your ${en}.`,
    reason_fr: `Ajoute du travail hebdomadaire pour ${fr}.`,
  };
}

/** Saved with a swap (FR-028): the old reason described another exercise. */
export const SWAPPED_REASON = {
  reason_en: 'You chose this in place of another exercise for the same muscles.',
  reason_fr: 'Vous avez choisi cet exercice à la place d\'un autre pour les mêmes muscles.',
};

/** Fills every missing reason; `given` holds reasons the model wrote per exercise. */
export function withReasons(
  plan: DraftPlan,
  library: Library,
  ctx: { focusMuscles: string[]; limitations: LimitationTag[] },
  given: Map<string, { reason_en: string; reason_fr: string }> = new Map(),
): DraftPlan {
  return {
    ...plan,
    sessions: plan.sessions.map((s) => ({
      ...s,
      exercises: s.exercises.map((e, order) => {
        const { replaced_slug, ...rest } = e;
        const ex = library.get(e.exercise_slug);
        const written = given.get(e.exercise_slug);
        if (written?.reason_en.trim() && written.reason_fr.trim()) {
          return { ...rest, reason_en: written.reason_en.trim(), reason_fr: written.reason_fr.trim() };
        }
        if (!ex) return rest;
        return { ...rest, ...reasonFor(ex, { ...ctx, order, replaced: replaced_slug ? library.get(replaced_slug) : undefined }) };
      }),
    })),
  };
}
