-- Migration 018: explicit Data API permissions.
-- Hosted projects no longer expose new tables or functions to the API by themselves, so every
-- permission is written down here. Row level security (002 onwards) still decides which rows.

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

-- Edge Functions and seed scripts
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- Signed-out visitors: the exercise library only
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;
GRANT SELECT ON public.exercises TO anon;

-- Signed-in users
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM authenticated;
GRANT SELECT ON
  public.exercises, public.plan_templates, public.subscriptions, public.coach_quota_usage,
  public.support_threads, public.support_messages
TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON
  public.users, public.plans, public.sessions, public.plan_exercises, public.workout_logs, public.set_logs,
  public.personal_records, public.coach_conversations, public.coach_messages, public.form_check_sessions,
  public.body_weight_entries, public.friendships, public.workout_reactions
TO authenticated;

-- Functions the app and the row rules call
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM anon;
REVOKE EXECUTE ON FUNCTION
  public.accept_invite, public.add_friend_by_username, public.are_friends, public.feed_visible, public.friend_feed,
  public.friend_leaderboard, public.friend_requests, public.week_start_for, public.weekly_scores,
  public.purge_expired_cache_entries, public.update_personal_record
FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.purge_expired_cache_entries, public.update_personal_record FROM authenticated;
GRANT EXECUTE ON FUNCTION
  public.accept_invite, public.add_friend_by_username, public.are_friends, public.feed_visible, public.friend_feed,
  public.friend_leaderboard, public.friend_requests, public.week_start_for, public.weekly_scores
TO authenticated;
