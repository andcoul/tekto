-- Behaviour check for migration 022 (T197). Rolls everything back. Run on a local database:
--   docker exec -i supabase_db_tekto psql -U postgres -v ON_ERROR_STOP=1 < supabase/checks/022_profile_photos.sql
BEGIN;
INSERT INTO auth.users (id, email)
SELECT ('00000000-0000-4000-8000-00000000022' || n)::uuid, 'check-022-' || n || '@example.test' FROM generate_series(1, 3) n;
INSERT INTO public.users (id, goal, level, days_per_week, session_length_min, equipment, limitations)
SELECT ('00000000-0000-4000-8000-00000000022' || n)::uuid, 'muscle', 'beginner', 3, 45, ARRAY['dumbbell'], ARRAY[]::text[]
  FROM generate_series(1, 3) n ON CONFLICT (id) DO NOTHING;
-- 1 and 2 are friends; 3 has only asked 1.
INSERT INTO public.friendships (requester_id, addressee_id, status) VALUES
  ('00000000-0000-4000-8000-000000000221', '00000000-0000-4000-8000-000000000222', 'accepted'),
  ('00000000-0000-4000-8000-000000000223', '00000000-0000-4000-8000-000000000221', 'pending');

DO $$ BEGIN
  IF (SELECT public FROM storage.buckets WHERE id = 'avatars') THEN RAISE EXCEPTION 'the bucket is public'; END IF;
END $$;

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000221","role":"authenticated"}';
INSERT INTO storage.objects (bucket_id, name) VALUES ('avatars', '00000000-0000-4000-8000-000000000221/avatar.jpg');
DO $$ BEGIN
  BEGIN
    INSERT INTO storage.objects (bucket_id, name) VALUES ('avatars', '00000000-0000-4000-8000-000000000222/avatar.jpg');
    RAISE EXCEPTION 'wrote the photo of someone else';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    INSERT INTO storage.objects (bucket_id, name) VALUES ('avatars', '00000000-0000-4000-8000-000000000221/other.jpg');
    RAISE EXCEPTION 'wrote a second file';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000222","role":"authenticated"}';
DO $$ DECLARE n int; BEGIN
  SELECT count(*) INTO n FROM storage.objects WHERE bucket_id = 'avatars' AND name LIKE '00000000-0000-4000-8000-000000000221/%';
  IF n <> 1 THEN RAISE EXCEPTION 'a friend cannot see the photo'; END IF;
  UPDATE storage.objects SET metadata = '{}' WHERE bucket_id = 'avatars' AND name LIKE '00000000-0000-4000-8000-000000000221/%';
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'a friend changed the photo'; END IF;
END $$;

SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000223","role":"authenticated"}';
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id = 'avatars' AND name LIKE '00000000-0000-4000-8000-000000000221/%') THEN
    RAISE EXCEPTION 'someone with only a request sees the photo'; END IF;
END $$;
RESET ROLE;
ROLLBACK;
\echo '022 ok'
