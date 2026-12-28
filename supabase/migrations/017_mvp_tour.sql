-- 017 — confirmed MVP tour (2026-12-26; FR-052, FR-055–FR-058): exact training days, up to 3 focus
-- muscles, plan phases and strength targets, and a reason per exercise.

-- ── users ─────────────────────────────────────────────────────────────────────────────────
-- 1 = Monday … 7 = Sunday. Null for accounts created before this migration: their plans keep the
-- schedule derived from days_per_week. At least one day stays free (FR-002a).
ALTER TABLE public.users
  ADD COLUMN training_days smallint[] CHECK (
    training_days IS NULL
    OR (cardinality(training_days) BETWEEN 1 AND 6
        AND training_days <@ ARRAY[1, 2, 3, 4, 5, 6, 7]::smallint[])
  );

-- FR-052: up to 3 focus muscles (was 2). Same vocabulary as migration 016.
ALTER TABLE public.users DROP CONSTRAINT IF EXISTS users_focus_muscles_check;
ALTER TABLE public.users ADD CONSTRAINT users_focus_muscles_check CHECK (
  cardinality(focus_muscles) <= 3 AND focus_muscles <@ ARRAY['chest', 'shoulders', 'triceps', 'back', 'biceps',
    'traps', 'forearms', 'quads', 'hamstrings', 'glutes', 'abductors', 'adductors', 'calves', 'abs', 'lower_back']
);

-- ── plans ─────────────────────────────────────────────────────────────────────────────────
ALTER TABLE public.plans
  ADD COLUMN phases  jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(phases) = 'array'),
  ADD COLUMN targets jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(targets) = 'array');

-- ── plan_exercises ────────────────────────────────────────────────────────────────────────
ALTER TABLE public.plan_exercises
  ADD COLUMN reason_en text,
  ADD COLUMN reason_fr text;
