-- Migration 021: coach chats unused for 90 days are deleted every night (FR-016, T265).
-- Messages go with their chat (ON DELETE CASCADE). The app applies the same period on the phone
-- (CoachConversationRepository.keptDays). v_coach_thumbs_up therefore covers the last 90 days.
-- cron.schedule replaces a job of the same name, so this file can run twice.

SELECT cron.schedule(
  'delete-old-coach-chats',
  '30 3 * * *',
  $job$DELETE FROM public.coach_conversations WHERE updated_at < now() - interval '90 days'$job$
);
