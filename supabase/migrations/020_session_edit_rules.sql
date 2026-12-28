-- 020 — server rules for exercises a user puts in their own session (T251; FR-061; Constitution III, IV).
-- The app writes session edits straight to plan_exercises. Edge Functions use the service role and
-- validate plans and swaps themselves, so only direct writes are checked here. Same rules as
-- isAllowed() in _shared/exercise-substitution.ts.
CREATE FUNCTION public.check_session_edit() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
  ex record;
  profile record;
BEGIN
  IF current_user NOT IN ('authenticated', 'anon') THEN RETURN NEW; END IF;
  SELECT e.video_front_url, e.equipment, e.contraindications INTO ex FROM exercises e WHERE e.slug = NEW.exercise_slug;
  IF ex.video_front_url IS NULL THEN
    RAISE EXCEPTION 'EXERCISE_NO_VIDEO' USING ERRCODE = 'check_violation';
  END IF;
  SELECT u.equipment, u.limitations INTO profile
    FROM sessions s JOIN plans p ON p.id = s.plan_id JOIN users u ON u.id = p.user_id
   WHERE s.id = NEW.session_id;
  IF NOT (ex.equipment <@ (COALESCE(profile.equipment, '{}') || ARRAY['bodyweight']))
     OR ex.contraindications && COALESCE(profile.limitations, '{}') THEN
    RAISE EXCEPTION 'EXERCISE_NOT_ALLOWED' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $$;
REVOKE EXECUTE ON FUNCTION public.check_session_edit FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_check_session_edit
  BEFORE INSERT OR UPDATE OF exercise_slug, session_id ON public.plan_exercises
  FOR EACH ROW EXECUTE FUNCTION public.check_session_edit();
