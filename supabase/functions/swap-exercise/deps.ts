// Supabase wiring for the swap rules in handler.ts; shared by swap-exercise and
// coach-confirm-change (a coach `exercise_swap` follows the same rules — FR-018, FR-028).
import { SWAPPED_REASON } from '../_shared/exercise-reasons.ts';
import type { SwapDeps } from './handler.ts';

/** `exercises` is keyed by slug and has no `id` column; the contract's id is the slug. */
const EXERCISE_COLUMNS = 'slug, name_en, name_fr, video_front_url, equipment, muscle_primary, contraindications';

// deno-lint-ignore no-explicit-any -- supabase-js client
export function buildSwapDeps(db: any): SwapDeps {
  return {
    loadExercise: async (id) => {
      const { data, error } = await db
        .from('exercises')
        .select(EXERCISE_COLUMNS)
        .eq('slug', id)
        .maybeSingle();
      if (error) throw new Error(error.message);
      return data && { ...data, id: data.slug };
    },
    loadExerciseBySlug: async (slug) => {
      const { data, error } = await db
        .from('exercises')
        .select(EXERCISE_COLUMNS)
        .eq('slug', slug)
        .maybeSingle();
      if (error) throw new Error(error.message);
      return data && { ...data, id: data.slug };
    },
    loadPlanExercise: async (id) => {
      const { data } = await db
        .from('plan_exercises')
        .select('id, exercise_slug, sessions!inner(plans!inner(user_id, status))')
        .eq('id', id)
        .maybeSingle();
      if (!data) return null;
      // deno-lint-ignore no-explicit-any -- nested select shape
      const plan = (data as any).sessions?.plans;
      return { id: data.id, exercise_slug: data.exercise_slug, user_id: plan?.user_id, plan_status: plan?.status };
    },
    loadProfile: async (userId) => {
      const [{ data: profile }, { data: sub }] = await Promise.all([
        db.from('users').select('equipment, limitations').eq('id', userId).single(),
        db.from('subscriptions').select('tier').eq('user_id', userId).maybeSingle(),
      ]);
      return {
        equipment: profile?.equipment ?? [],
        limitations: profile?.limitations ?? [],
        tier: sub?.tier ?? 'free',
      };
    },
    applySwap: async (planExerciseId, newExerciseSlug) => {
      const { error } = await db.from('plan_exercises').update({ exercise_slug: newExerciseSlug, ...SWAPPED_REASON }).eq(
        'id',
        planExerciseId,
      );
      if (error) throw new Error(error.message);
    },
  };
}
