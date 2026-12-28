-- Behaviour check for migration 021 (T265). Rolls everything back. Run on a local database:
--   docker exec -i supabase_db_tekto psql -U postgres -v ON_ERROR_STOP=1 < supabase/checks/021_coach_chat_cleanup.sql
BEGIN;
INSERT INTO auth.users (id, email) VALUES ('00000000-0000-4000-8000-000000000210', 'check-021@example.test');
INSERT INTO public.users (id, goal, level, days_per_week, session_length_min, equipment, limitations)
VALUES ('00000000-0000-4000-8000-000000000210', 'muscle', 'beginner', 3, 45, ARRAY['dumbbell'], ARRAY[]::text[])
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.coach_conversations (id, user_id, updated_at) VALUES
  ('00000000-0000-4000-8000-000000000211', '00000000-0000-4000-8000-000000000210', now() - interval '91 days'),
  ('00000000-0000-4000-8000-000000000212', '00000000-0000-4000-8000-000000000210', now() - interval '89 days'),
  ('00000000-0000-4000-8000-000000000213', '00000000-0000-4000-8000-000000000210', now());
INSERT INTO public.coach_messages (conversation_id, role, content)
SELECT id, 'user', 'check' FROM public.coach_conversations WHERE user_id = '00000000-0000-4000-8000-000000000210';

DO $$
DECLARE job text; n int;
BEGIN
  SELECT command INTO STRICT job FROM cron.job WHERE jobname = 'delete-old-coach-chats' AND active;
  EXECUTE job;
  SELECT count(*) INTO n FROM public.coach_conversations WHERE user_id = '00000000-0000-4000-8000-000000000210';
  IF n <> 2 THEN RAISE EXCEPTION 'expected 2 chats left, got %', n; END IF;
  SELECT count(*) INTO n FROM public.coach_messages m WHERE m.conversation_id::text LIKE '00000000-0000-4000-8000-00000000021_';
  IF n <> 2 THEN RAISE EXCEPTION 'expected 2 messages left, got %', n; END IF;
END $$;

-- The owner can delete a chat with its messages; someone else cannot.
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000999","role":"authenticated"}';
DELETE FROM public.coach_conversations WHERE id = '00000000-0000-4000-8000-000000000212';
RESET ROLE;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.coach_conversations WHERE id = '00000000-0000-4000-8000-000000000212') THEN
    RAISE EXCEPTION 'someone else deleted the chat'; END IF;
END $$;
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000210","role":"authenticated"}';
DELETE FROM public.coach_conversations WHERE id = '00000000-0000-4000-8000-000000000212';
RESET ROLE;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM public.coach_messages WHERE conversation_id = '00000000-0000-4000-8000-000000000212') THEN
    RAISE EXCEPTION 'the owner could not delete the chat'; END IF;
END $$;
SELECT 'migration 021 ok' AS result;
ROLLBACK;
