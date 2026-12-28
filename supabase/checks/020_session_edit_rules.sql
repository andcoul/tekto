-- Behaviour check for migration 020 (T251). Rolls everything back. Run on a local database:
--   docker exec -i supabase_db_tekto psql -U postgres -v ON_ERROR_STOP=1 < supabase/checks/020_session_edit_rules.sql
BEGIN;
INSERT INTO auth.users (id, email) VALUES ('00000000-0000-4000-8000-000000000020', 'check-020@example.test');
INSERT INTO public.users (id, goal, level, days_per_week, session_length_min, equipment, limitations)
VALUES ('00000000-0000-4000-8000-000000000020', 'muscle', 'beginner', 3, 45, ARRAY['dumbbell'], ARRAY['knee'])
ON CONFLICT (id) DO UPDATE SET equipment = EXCLUDED.equipment, limitations = EXCLUDED.limitations;
INSERT INTO public.exercises (slug, name_en, name_fr, equipment, muscle_primary, muscle_secondary, video_front_url, contraindications,
  video_duration_sec, captions_en_url, captions_fr_url)
SELECT v.slug, v.slug, v.slug, v.equipment, ARRAY['chest'], ARRAY[]::text[], v.video, v.contra,
  8, 'https://v.test/en.vtt', 'https://v.test/fr.vtt'
FROM (VALUES ('zz-ok', ARRAY['dumbbell','bodyweight'], 'https://v.test/a.mp4', ARRAY[]::text[]),
             ('zz-no-video', ARRAY['dumbbell'], NULL, ARRAY[]::text[]),
             ('zz-barbell', ARRAY['barbell'], 'https://v.test/a.mp4', ARRAY[]::text[]),
             ('zz-knee', ARRAY['dumbbell'], 'https://v.test/a.mp4', ARRAY['knee'])) AS v(slug, equipment, video, contra);
INSERT INTO public.plans (id, user_id, name, status, weeks_total, source, start_date)
VALUES ('00000000-0000-4000-8000-000000000021', '00000000-0000-4000-8000-000000000020', 'Check', 'active', 4, 'ai', current_date);
INSERT INTO public.sessions (id, plan_id, week_number, day_of_week, name_en, name_fr, muscle_groups)
VALUES ('00000000-0000-4000-8000-000000000022', '00000000-0000-4000-8000-000000000021', 1, 1, 'A', 'A', ARRAY['chest']);

SELECT set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000020","role":"authenticated"}', true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE
  s constant uuid := '00000000-0000-4000-8000-000000000022';
  c record;
  got text;
BEGIN
  INSERT INTO public.plan_exercises (session_id, exercise_slug, sets, reps_min, reps_max) VALUES (s, 'zz-ok', 3, 8, 12);
  FOR c IN SELECT * FROM (VALUES ('zz-no-video', 'EXERCISE_NO_VIDEO'), ('zz-barbell', 'EXERCISE_NOT_ALLOWED'),
                                 ('zz-knee', 'EXERCISE_NOT_ALLOWED')) AS t(slug, code) LOOP
    got := 'accepted';
    BEGIN
      INSERT INTO public.plan_exercises (session_id, exercise_slug, sets, reps_min, reps_max) VALUES (s, c.slug, 3, 8, 12);
    EXCEPTION WHEN check_violation THEN got := SQLERRM;
    END;
    ASSERT got = c.code, format('add %s: expected %s, got %s', c.slug, c.code, got);
    got := 'accepted';
    BEGIN
      UPDATE public.plan_exercises SET exercise_slug = c.slug WHERE session_id = s;
    EXCEPTION WHEN check_violation THEN got := SQLERRM;
    END;
    ASSERT got = c.code, format('change to %s: expected %s, got %s', c.slug, c.code, got);
  END LOOP;
  -- New numbers on an exercise already in the plan are always the user's choice.
  UPDATE public.users SET equipment = ARRAY[]::text[] WHERE id = '00000000-0000-4000-8000-000000000020';
  UPDATE public.plan_exercises SET sets = 5, sort_order = 2 WHERE session_id = s;
  ASSERT FOUND, 'sets and order can change after the equipment changed';
END $$;
RESET ROLE;
-- The server's own functions check plans themselves (plan-validator.ts, swap-exercise).
INSERT INTO public.plan_exercises (session_id, exercise_slug, sets, reps_min, reps_max)
VALUES ('00000000-0000-4000-8000-000000000022', 'zz-barbell', 3, 8, 12);
ROLLBACK;
\echo migration 020: all checks passed
