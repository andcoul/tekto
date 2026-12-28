-- Migration 019: fixed search_path on the remaining functions (Supabase security advisor 0011).
ALTER FUNCTION public.increment_coach_quota SET search_path = public, extensions;
ALTER FUNCTION public.match_coach_cache SET search_path = public, extensions;
ALTER FUNCTION public.activate_plan SET search_path = public, extensions;
ALTER FUNCTION public.purge_expired_cache_entries SET search_path = public, extensions;
ALTER FUNCTION public.update_personal_record SET search_path = public, extensions;
