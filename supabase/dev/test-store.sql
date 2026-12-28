-- LOCAL STACK ONLY. Never a migration, never run on staging or production.
-- Backs the app's test store (--dart-define=TEST_STORE=true, never in release builds): "buying" Pro
-- starts a real 14-day trial row for the signed-in user, so Pro can be tried on a phone before the
-- App Store products exist. Nothing is charged.
--   docker exec -i supabase_db_tekto psql -U postgres < supabase/dev/test-store.sql
create or replace function public.dev_start_trial() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Not signed in'; end if;
  update public.subscriptions
     set tier = 'pro', is_trial = true, trial_started_at = now(), trial_ends_at = now() + interval '14 days',
         current_period_ends_at = now() + interval '14 days', cancelled_at = null, updated_at = now()
   where user_id = auth.uid();
  if not found then
    insert into public.subscriptions (user_id, tier, is_trial, trial_started_at, trial_ends_at, current_period_ends_at)
    values (auth.uid(), 'pro', true, now(), now() + interval '14 days', now() + interval '14 days');
  end if;
end $$;
revoke all on function public.dev_start_trial() from public, anon;
grant execute on function public.dev_start_trial() to authenticated;
notify pgrst, 'reload schema';
