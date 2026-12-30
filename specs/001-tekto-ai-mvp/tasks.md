---
description: "Task list for Tekto AI MVP (regenerated 2026-11-10; extended through analyze run 14, constitution v3.0.1)"
---

# Tasks: Tekto AI MVP

**Input**: Design documents from `specs/001-tekto-ai-mvp/`
**Branch**: `001-tekto-ai-mvp` | **Date**: 2026-11-10 (regenerated; previous version archived outside the repo), last updated 2026-12-19

**Prerequisites**: plan.md ✓ (revised 2026-12-19) | spec.md ✓ (Clarifications through 2026-12-19) | research.md ✓ | data-model.md ✓ | contracts/ ✓ | quickstart.md ✓ | constitution.md ✓ (v3.0.1)

**Tests**: REQUIRED by Constitution Principle V. In every phase, each test task comes **before** the implementation task it covers and must fail first (Red → Green → Refactor). Required units: `PlanAdaptationService`, `FormScoreCalculator`, `RepCounter`, `CoachQuotaService`, subscription gate checks, plus the units this revision adds (`TemplatePlanBuilder`, `ExerciseSubstitution`, `PlanValidator`, week boundary, form-check free try). A widget test is required for every paywall surface, and an integration test for the offline flush.

**Brownfield note**: a first implementation already exists for many files below. "Create" means create or update the file until it meets the task; "Verify" tasks cover features that already exist in code and must be checked against the spec, with gaps fixed. `/speckit-converge` and `/speckit-implement` decide what is already done. No task is pre-checked.

**Remediation (2026-11-10, `/speckit-analyze` run 2)**: T099–T113 added inside their phases for E1 (existing features without coverage), U2 (starting weights); T114 (staging) added after run 3, with T006, T016, T039, T079, T081, T085 extended for U4, U5, U7, F2; T030, T040, T047, T080, T091 extended for U1, U2, C1, F3. Run 4 (2026-11-11): T115 (Gate 2 metrics, G1) and T116 (coach paywall test, G2) added; T060, T070, T077 extended for I2, G4, G2; T047, T050 extended for G6 (adjustable rest timer) and G10 (in-workout PR badge). Run 5 (2026-11-15, against the PRD): T013, T015, T035 reopened for D1 (volume maximum on every plan); T033, T043 reopened for P3 (AI plan after onboarding trial); T117–T119 added for P2 (progress); T087 moved to US2 with test T120 for A1 (swap for all tiers). Run 5b (2026-11-15): T030, T036 reopened for I2 (1 day → 1 session); T121–T126 added for P8, P10, U2 (plate calculator, welcome screen, plan rationale, RIR display); open tasks T052, T055, T066, T073, T091, T093, T115 extended for P11, U3, U5, U1, P6, C1. Run 6 (2026-11-15): T127 (history backfill, M2) added; T013, T052, T055, T095, T097, T115, T119, T123–T125 extended for H1, H2, M1, M3–M7. Converge run (2026-11-15): T128–T133 appended as Phase 11; analyze run 7 fixed their ordering (see Dependencies). Analyze run 8 (2026-11-16): T134 (quota week in the user's zone, I1) and T135 (device build, I2) added; T069, T070, T086, T114, T128, T133 updated for I1, U1, C1, I2, G1. Later runs: converge runs (2026-11-16, 2026-11-20) added Phases 11–14; the 2026-11-21/22 product requests and audit added Phases 15–19; analyze run 11 (2026-12-01) added T204–T207 (Phase 20); analyze run 12 (2026-12-06) added T208–T212 (Phase 21) and raised T204 to 20 prompts; analyze run 14 (2026-12-19) added T213–T216 (Phase 22) and narrowed T160. IDs above T098 are therefore out of sequence; follow phase order, except for the Phase 11 ordering in Dependencies.

**Organization**: Tasks are grouped by user story; story labels match spec.md (US1–US8). Phases follow spec priority: P1 = US6, US1, US2, US7, US4; P2 = US3, US5, US8 (Phases 16 and 20; built after the P2 stories above). Priority is build order only; every story is required at launch (spec **Launch scope** lines).

## Progress (2026-11-22 audit; counts updated 2026-12-28)

**Legend**: `- [x] ✅` done and verified against the repository on 2026-11-22 · `- [ ]` still to do.

**253 done / 35 open** of 288 (T182 support console deferred by the product owner). Open code work: T213 (upload the main clips), T216 (second-angle rule), T155 (second-angle clips in the content pipeline), T195 (session-complete muscle map), T183 (invite app links). T212 waits for clips that fail 3 generations. T182 (support console) is deferred. The other open tasks need accounts, devices, content or people:

- **Accounts / infrastructure**: T214 production release setup, T114 staging project + secrets (blocks T075 guardrail run, T095 staging timings), T092 uptime monitor on the deployed `/health`, T133 `supabase db reset` with Docker (001–014; 014 checked on a throwaway Postgres 2026-11-20)
- **Devices**: T135 iOS/Android build, T130 form-check threshold tuning, T095 performance run, T096 privacy audit, T097 Scenarios 1–9; T093 VoiceOver/TalkBack + tablet walkthrough (code part done)
- **Content / people**: T022 ≥ 150 exercises (112 on 2026-12-29; 52 clips still to generate, all with AI (no filming in this version, decision 2026-11-23) — see `design/video-work.md`; batch 5 brief in `design/video-prompts-batch-5.md`), T202 regenerate the 5 clips that still need a fix after the human review (T141 done; 45 passed since 2026-12-28), T155 second-angle pipeline, T160 second-angle clips, T215 privacy policy, T094 native-speaker review of the French (code part done), T098 store listings

Not yet verified: the Pro AI plan path and the coach against the real Claude API (needs `ANTHROPIC_API_KEY`, staging), and the Health write on a real phone. Next: T114 (unblocks T075, T095), then T135 on devices.

---

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: User story label for story-phase tasks only

## Path Conventions

- Mobile: `mobile/lib/`, `mobile/test/`
- Backend: `supabase/functions/`, `supabase/migrations/`, `supabase/evals/`
- Content: `content/exercises/`, `content/templates/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Tooling, dependencies and configuration changed by this revision.

- [x] ✅ T001 Create missing directories from plan.md Project Structure: `supabase/evals/coach-guardrails/results/`, `content/exercises/captions/`, and add a `.gitkeep` to each
- [x] ✅ T002 [P] Update `mobile/pubspec.yaml`: add `sqlcipher_flutter_libs` (comment: "encrypts the Drift DB at rest — Constitution II") and `flutter_timezone` (comment: "IANA time zone for the training-week boundary — FR-026"); remove `retrofit`, `retrofit_generator`, `lottie`, `haptic_feedback` and replace any `haptic_feedback` usage with Flutter's built-in `HapticFeedback`; confirm every remaining dependency keeps a one-line justification comment (Constitution VII); run `flutter pub get`
- [x] ✅ T003 [P] Create `supabase/deno.json` with tasks `test` (`deno test --allow-env supabase/functions`) and `eval:guardrails` (`deno run --allow-net --allow-env --allow-read --allow-write supabase/evals/coach-guardrails/run.ts`)
- [x] ✅ T004 [P] Create `mobile/.env.example` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `REVENUECAT_API_KEY_IOS`, `REVENUECAT_API_KEY_ANDROID`) and add to `supabase/.env.local.example` a `COACH_PROMPT_VERSION=2026-11-v1` entry plus a comment that embeddings use the built-in `gte-small` model and need no key
- [ ] T114 **Critical path for Gate 1** (blocks T075 guardrail eval and T095 performance run). Set up the staging environment used by T072, T075 and T095: a separate Supabase staging project; secrets `ANTHROPIC_API_KEY`, `REVENUECAT_WEBHOOK_SECRET`, `CLOUDFLARE_STREAM_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` set with `supabase secrets set`; Supabase Vault secrets `service_role_key` and `project_url` (both read by the T007 cron job); document the steps in `specs/001-tekto-ai-mvp/quickstart.md` under "Environment Setup"
- [x] ✅ T005 [P] Extend the exercise schema in `content/exercises/exercises.json` so every entry has `video_duration_sec` (int, 5–15; now 4–15, T145), `captions_en_url`, `captions_fr_url`, and `contraindications` (array of tags from `knee | lower_back | shoulder | wrist | elbow | hip | ankle | neck`, default `[]`); backfill the 15 existing entries

**Checkpoint**: `flutter pub get` and `deno task test` both run (tests may fail).

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Schema, shared backend helpers, encrypted local DB and models used by every story.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

### Database migrations

- [x] ✅ T006 Create `supabase/migrations/005_clarifications.sql` implementing data-model.md revision 2026-11-10 exactly:
  - `users`: add `timezone text NOT NULL DEFAULT 'UTC'`, `consent_at timestamptz` (nullable), `consent_version text` (nullable), `limitations_note text` (nullable), `strength_estimates jsonb` (nullable; `{ "squat": {"weight_kg", "reps"}, "bench_press": {…}, "deadlift": {…} }`); CHECK that `limitations` ⊆ `{knee,lower_back,shoulder,wrist,elbow,hip,ankle,neck}`
  - `exercises`: add `captions_en_url text NOT NULL`, `captions_fr_url text NOT NULL`, `contraindications text[] NOT NULL DEFAULT '{}'`
  - `plans`: add `start_date date NOT NULL`, `last_adapted_week int NOT NULL DEFAULT 0`, `source` enum `ai | template | template_fallback` NOT NULL, `template_slug text` (nullable); CHECK "`template_slug` is non-null iff `source` ≠ `ai`"; CHECK `last_adapted_week <= current_week`; UNIQUE partial index on `(user_id) WHERE status = 'active'`
  - `set_logs`: replace the weight CHECK with `weight_kg >= 0`; replace `update_personal_record()` so sets with `weight_kg = 0` are ignored
  - `form_check_sessions`: add `flagged_reps int[] NOT NULL DEFAULT '{}'`, `was_free_try bool NOT NULL DEFAULT false`
  - `exercise_video_downloads`: drop the remote table and its RLS policy (it becomes device-only — data-model.md entity 14)
  - `coach_response_cache`: drop and recreate (cache data only) with `language` enum `en | fr` NOT NULL, `embedding vector(384) NOT NULL`, `question_hash text UNIQUE NOT NULL`, `response_content text NOT NULL`, `prompt_version text NOT NULL`, `created_at`, `expires_at timestamptz NOT NULL`; ivfflat index on `embedding`; RLS enabled with no client policies (service role only)
  - Create `plan_templates` (`slug text PK`, `level` enum NOT NULL, `days_per_week int NOT NULL`, `equipment_required text[] NOT NULL`, `body jsonb NOT NULL`, `updated_at timestamptz NOT NULL`); SELECT for authenticated users, no client writes
- [x] ✅ T007 Create `supabase/migrations/006_adaptation_cron.sql`: enable `pg_cron` and `pg_net`; schedule an hourly job named `adapt-due-plans` that POSTs `{"mode":"batch"}` to `<SUPABASE_URL>/functions/v1/adapt-plan` with the service-role key read from `vault.decrypted_secrets` (never hard-coded)
- [x] ✅ T008 Run `supabase db reset` and confirm migrations 001–006 apply cleanly; fix any conflicts with 001–004

### Shared backend helpers

- [x] ✅ T009 [P] Update `supabase/functions/_shared/types.ts` to mirror every new column and the `plan_templates`, `coach_response_cache` tables, plus `PlanSource`, `CoachPlanChange` (all four `type`s with `session_id`, `week_number`, `target_duration_min`) and `AdaptationEvent` (`field: 'suggested_weight_kg' | 'reps_max'`)
- [x] ✅ T010 [P] Update `supabase/functions/_shared/claude.ts`: `PLAN_MODEL = 'claude-sonnet-5-5'`, `COACH_MODEL = 'claude-haiku-5-5'`; helper for structured outputs via `output_config.format` (no prefill, no forced `tool_choice`); effort always set explicitly; streaming with `finalMessage()`; check `stop_reason` (including `refusal`, `max_tokens`) before reading content; plan calls send beta `server-side-fallback-2026-07-01` with `fallbacks: "default"`; one structured JSON log line per call `{fn, model, ttft_ms, total_ms, input_tokens, output_tokens, cache_read_tokens}` (research §2, §13)
- [x] ✅ T011 [P] Create `supabase/functions/_shared/embeddings.ts`: `embed(text)` using `new Supabase.ai.Session('gte-small')` with `{ mean_pool: true, normalize: true }`, returning a 384-length array; throw a typed `EmbeddingUnavailableError` if `Supabase.ai` is missing (research §8 fallback note)

### Shared plan logic — tests first (Constitution V)

- [x] ✅ T012 [P] Write failing tests `supabase/functions/_shared/exercise-substitution.test.ts`: returns an exercise with the same `muscle_primary`, doable with the user's equipment, with non-null `video_front_url`, and with no `contraindications` overlapping the user's `limitations`; prefers the closest equipment match; returns `null` when no candidate exists
- [x] ✅ T013 [P] Write failing tests `supabase/functions/_shared/plan-validator.test.ts`: rejects any slug without a video (Video Gate); rejects exercises needing unavailable equipment or contraindicated by limitations; rejects two consecutive days training the same muscle group; rejects `estimated_duration_min > session_length_min + 10`; rejects `weeks_total` outside 4–12; rejects volume above the per-level maximum (beginner 14, intermediate 18, advanced 22 sets/muscle/week) for every `source` (`ai`, `template`, `template_fallback`); applies the minimum (10 / 14 / 16) only when `source = 'ai'`, for major muscles, at ≥ 3 days per week; rejects an AI plan whose weekly push:pull set ratio is outside 0.5–2.0, summed per primary muscle (push = chest, shoulders, front delts, triceps; pull = lats, rhomboids, rear delts, biceps, traps; a tighter range is unreachable within the volume bounds because every library pull exercise targets lats) (FR-002a)
- [x] ✅ T014 Implement `supabase/functions/_shared/exercise-substitution.ts` until T012 passes
- [x] ✅ T015 Update `supabase/functions/_shared/plan-validator.ts` until T013 passes (one validator for AI and template plans — FR-002a)

### Mobile core

- [x] ✅ T016 Update `mobile/lib/shared/services/local_db/database.dart`: open through Drift `NativeDatabase` with SQLCipher; on first launch generate a random 256-bit key, store it in `flutter_secure_storage`, apply `PRAGMA key`; mirror every new column from T006; define the local-only `sync_queue` table (`id` autoincrement, `operation` `insert | update | delete`, `table_name`, `payload` JSON text, `created_at`, `retry_count` max 3, `status` `pending | failed`) and the local-only `exercise_video_downloads` table (`exercise_id` PK, `local_path`, `captions_local_paths` JSON, `downloaded_at`, `file_size_bytes`; never synced); add `wipe()` that deletes the DB file and the key (used by account deletion)
- [x] ✅ T017 [P] Update DAOs in `mobile/lib/shared/services/local_db/daos/`: `exercise_dao.dart` (captions, contraindications), `plan_dao.dart` (`source`, `template_slug`, `start_date`, `last_adapted_week`), `form_check_dao.dart` (`flagged_reps`, `was_free_try`, `hasFreeTry(userId, liftKey)`), `subscription_dao.dart`
- [x] ✅ T018 [P] Create the missing Freezed models in `mobile/lib/shared/models/` so all 14 entities exist (today only `coach_model.dart`, `exercise_model.dart`, `plan_model.dart`, `subscription_model.dart`, `workout_model.dart`): `user_model.dart`, `session_model.dart`, `plan_exercise_model.dart`, `set_log_model.dart`, `personal_record_model.dart`, `coach_quota_usage_model.dart`, `form_check_session_model.dart`, `exercise_video_download_model.dart`; add every new field from data-model.md; run `dart run build_runner build`
- [x] ✅ T099 [P] Verify the app shell against plan.md and Constitution VI: `mobile/lib/main.dart` (env-aware bootstrap, `ProviderScope`, Crashlytics init), `mobile/lib/app.dart` (`MaterialApp.router`, localization delegates), `mobile/lib/core/theme/app_theme.dart` (dark-first Midnight & Glacier tokens, approved 2026-11-16 — see plan.md Constitution Check VI: background Night `#0F1014`, cards Midnight `#16171D`, accent Glacier `#9DB8FF`, Mint `#7EE0B8` for records only, no yellow or red; spacing 4/8/12/16/24/32/48 dp, buttons ≥ 48×48 dp; light theme follows system), `mobile/lib/core/router/app_router.dart` (routes `/onboarding`, `/auth`, `/home`, `/plan`, `/workout/:sessionId`, `/library`, `/library/:exerciseSlug`, `/coach`, `/form-check/:exerciseSlug`, `/progress`, `/settings`; redirect to `/auth` when signed out); fix any gap
- [x] ✅ T100 [P] Verify `mobile/lib/core/iap/revenuecat_service.dart`: platform-specific API key, `appUserID` set to the Supabase `auth.uid()` after login, wrappers `getCustomerInfo()`, `purchasePackage()`, `restorePurchases()`, `isPro` from `entitlements.active.containsKey('pro')`
- [x] ✅ T019 [P] Add ARB keys to `mobile/lib/core/l10n/app_en.arb` and `app_fr.arb`: consent screen text (version `2026-11-v1`), language step, `offline_video_requires_pro`, `plan_fallback_notice`, `free_plan_days_capped`, `coach_unavailable`, `pro_unavailable_in_region`, adaptation card strings, form-check free-try used

**Checkpoint**: `supabase db reset` succeeds; `deno task test` passes T012–T013; the app boots and the local DB file cannot be opened with plain `sqlite3`.

---

## Phase 3: User Story 6 — Exercise Video Library (Priority: P1)

**Goal**: Any user browses the library with filmed, captioned videos; Pro users download plan videos for offline use; free users offline see text cues and a non-blocking notice.

**Independent Test**: A free user opens the library, plays an exercise video with captions; in airplane mode the same user sees cues and the "Offline video requires Tekto Pro" notice; a Pro user downloads the plan and plays it offline.

### Tests for User Story 6 (write first, must fail)

- [x] ✅ T020 [P] [US6] Update `mobile/test/unit/exercise_repository_test.dart`: filters by equipment and sorts alphabetically; offline returns cached text fields (names, cues, mistakes) for every exercise in the active plan for a **free** user (Constitution I v2.0.0)
- [x] ✅ T021 [P] [US6] Create `mobile/test/widget/video_player_widget_test.dart`: free user offline → notice shown, no modal, no blocking overlay; Pro user offline with a download → plays the local file; captions track is attached in the user's language

### Implementation for User Story 6

- [ ] T022 [US6] **Content dependency** — extend `content/exercises/exercises.json` (108 on 2026-11-23: 83 after the 2026-11-22 duplicate merge, T161, then 22 batch-6 clips and 3 batch-4 redos; 5 redos and 51 batch-6 exercises still need clips, all to be generated (no filming in this version) — the single list is `design/video-work.md`) from 84 on 2026-11-20 (6 added 2026-11-17: incline dumbbell press, lateral raise, dumbbell curl, rope pushdown, plank, hanging leg raise; 14 added 2026-11-18 from video batch 2: front squat, Bulgarian split squat, leg press, calf raise, lying leg curl, bodyweight squat, cable fly, chest dip, incline push-up, seated cable row, face pull, overhead triceps extension, Pallof press, kettlebell swing; 3 more after their clips were redone: rear delt fly, hammer curl, glute bridge (dead bug dropped); 31 more added 2026-11-19 from batch 3 (`design/video-prompts-batch-3.md`), including 7 resistance-band moves, plus the reverse pec deck from batch 4; the diamond push-up needs a redo and 22 batch 4 clips are still to generate; cues need coach review) to ≥ 150 entries covering every equipment and muscle group in FR-013 (barbell, dumbbell, cable, machines including plate-loaded, Smith machine, trap bar, landmine, suspension, bodyweight and resistance bands; a group for every major muscle including the adductors), including the 8 form-check lifts with `form_check_lift_key` in `squat, deadlift, bench_press, overhead_press, row, lunge, hip_thrust, push_up`; video URLs come from the content workstream (blocks Gate 1)
- [x] ✅ T141 [US6] Record the human form review for every exercise video (Constitution IV v3.0.0, FR-014): `video_review` on each entry in `content/exercises/exercises.json` (`source`: `generated | filmed`, `status`: `passed | needs_fix`, `reviewed_by`, `reviewed_on`); `validate.js` fails in `--production` when an entry has no review or needs a fix and warns in dev (tests in `content/exercises/validate.test.js`); `record-review.js` (tested) writes the review from the folders `design/videos/Passed/` and `design/videos/Need Fix/`, which the ingest also reads; the seed leaves `video_review` out of the database row. Review of 2026-11-23: 58 passed, 50 need a fix (T202)
- [x] ✅ T023 [P] [US6] Add WebVTT caption files `content/exercises/captions/<slug>_en.vtt` and `<slug>_fr.vtt` for every exercise in `exercises.json` (FR-035)
- [x] ✅ T024 [US6] Update `content/exercises/seed-exercises.js`: fail on any row missing `video_front_url`, `captions_en_url` or `captions_fr_url`; upload each `.vtt` as a Cloudflare Stream caption track; warn when fewer than 150 rows in dev and exit non-zero when fewer than 150 with `--production`
- [x] ✅ T025 [P] [US6] Update `mobile/lib/features/library/data/exercise_repository.dart` to pass T020: cache text fields for every exercise in the active plan for all users; fetch online and refresh the cache
- [x] ✅ T026 [US6] Update `mobile/lib/shared/widgets/video_player_widget.dart` to pass T021: captions on by default when the OS caption setting is on; Pro offline uses `ExerciseVideoDownload.local_path` and `captions_local_paths`; free offline shows `offline_video_requires_pro` inline
- [x] ✅ T027 [US6] Update `supabase/functions/video-download-urls/index.ts` per contracts/backend-api.md §5: add signed `captions.en` / `captions.fr` URLs (24 h expiry); `PRO_REQUIRED` (403) for free users
- [x] ✅ T028 [US6] Update `mobile/lib/features/library/data/video_download_service.dart`: download MP4 + both `.vtt` files for Pro users only; write `local_path`, `captions_local_paths`, `file_size_bytes`; show progress per exercise
- [x] ✅ T029 [P] [US6] Update `mobile/lib/features/library/ui/exercise_detail_screen.dart`: front/side toggle, captions toggle, download button for Pro only

**Checkpoint**: Quickstart Scenario 7 and the free-offline part of Scenario 2 pass.

---

## Phase 4: User Story 1 — Onboarding to First Plan (Priority: P1) 🎯 MVP

**Goal**: A new user passes the disclaimer and consent, picks a language, completes the quiz and gets a valid plan in < 30 s — rule-based for free users, AI for Pro, with a validated fallback that never ends onboarding in an error.

**Independent Test**: Quickstart Scenario 1 — dumbbell-only intermediate user with a `knee` limitation gets `home-dumbbell-3x`-based plan with 4 sessions ≤ 45 min, no barbell or knee-contraindicated exercises; forced AI failure yields `template_fallback` with the notice card.

### Tests for User Story 1 (write first, must fail)

- [x] ✅ T030 [P] [US1] Write failing tests `supabase/functions/_shared/template-plan-builder.test.ts` (research §11): selection order — no barbell → `home-dumbbell-3x`; `beginner` → `beginner-full-body-3x`; `intermediate`/`advanced` with goal `muscle` or `strength` → `intermediate-ppl-4x`; otherwise `beginner-full-body-3x`; 1 day → session A only; 2 → first 2 sessions; 3 → 3 sessions; 4 → 4-day template or 3-day + repeat of session A; 5–7 → 4 sessions plus notice `free_plan_days_capped`; each session trimmed from the end to `estimated_duration_min ≤ session_length_min`, keeping ≥ 3 exercises; disallowed or contraindicated exercises substituted; when 3 exercises still exceed the session length, reduce sets (to a minimum of 2 per exercise) and then rest (to a minimum of 60 s) before giving up — a 15-minute session must still produce a valid plan; every `plan_exercise` gets a `suggested_weight_kg` from `starting-weights.ts` (T112); output passes `plan-validator.ts` with `source = 'template'`
- [x] ✅ T031 [P] [US1] Write failing tests `supabase/functions/generate-plan/flow.test.ts` with a mocked Claude client (research §12): video-less slug replaced with no extra AI call; validation failure retried at most 2 times (3 attempts); after the 3rd failure → `source = 'template_fallback'`, `fallback_notice = true`; Claude 5xx/timeout/refusal → straight to fallback; `PLAN_VALIDATION_FAILED` and `AI_UNAVAILABLE` are never returned; `CONSENT_REQUIRED` (403) when `users.consent_at` is null; `ACTIVE_PLAN_EXISTS` (409) unless `force_regenerate`; free users never call Claude
- [x] ✅ T112 [P] [US1] Write failing tests `supabase/functions/_shared/starting-weights.test.ts` (US1 scenario 3, FR-009): with strength-check answers (estimated working weight × reps for squat, bench press, deadlift), each plan exercise's `suggested_weight_kg` is derived from the matching lift's e1RM scaled to the prescribed rep range at RPE ≤ 7, then mapped to related exercises by a fixed ratio table; with the strength check skipped, conservative defaults by `level` and equipment apply (e.g. barbell beginner = empty bar 20 kg, dumbbell beginner = 4 kg per hand, bodyweight = 0); every value is rounded down to the equipment increment (2.5 kg barbell, 1 kg dumbbell); no value is negative; output never errors on missing answers
- [x] ✅ T101 [P] [US1] Create `mobile/test/widget/auth_screen_test.dart` (FR-005): Apple Sign-In (iOS), Google Sign-In and email/password options are present; no "Continue as guest" option unless the spec adds one
- [x] ✅ T124 [P] [US1] Create `mobile/test/widget/welcome_screen_test.dart` (FR-043): the welcome screen is the first onboarding route; a bundled looping video (≤ 20 s) plays muted with captions; the value promise text is localized; "Get started" and "Skip" both lead to `/auth`; a signed-out launch lands on `/onboarding/welcome`, not `/auth`; no network needed
- [x] ✅ T032 [P] [US1] Create `mobile/test/widget/onboarding_gate_test.dart`: health disclaimer has no skip path; quiz cannot start until consent is accepted; language step defaults to the device locale
- [x] ✅ T033 [P] [US1] Create `mobile/test/widget/trial_offer_screen_test.dart` (paywall surface — Constitution V): "Skip for now" always visible and leads to the plan; "Restore purchases" and cancel-anytime text always visible; prices rendered from `storeProduct.priceString`, never hard-coded; a successful trial purchase calls `generate-plan` with `force_regenerate: true` and shows the plan generation screen (FR-004, US1 scenario 5); the trial offer is not shown again on later app opens

### Implementation for User Story 1

- [x] ✅ T034 [P] [US1] Update `content/templates/beginner-full-body-3x.json`, `home-dumbbell-3x.json`, `intermediate-ppl-4x.json`: only slugs present in `exercises.json` with a video; accessories ordered last in each session; `level`, `days_per_week`, `equipment_required` metadata at top level
- [x] ✅ T035 [US1] Create `content/templates/seed-templates.js`: validate every `exercise_slug` resolves to an exercise with `video_front_url` (fail otherwise — Constitution IV); fail if any template exceeds the volume maximum for its level (FR-002a, Constitution III); upsert into `plan_templates`
- [x] ✅ T113 [US1] Create `supabase/functions/_shared/starting-weights.ts` until T112 passes; used by the template builder (T036) and by `generate-plan/flow.ts` (T037) for AI plans that omit weights
- [x] ✅ T102 [US1] Verify `mobile/lib/features/auth/data/auth_service.dart` and `mobile/lib/features/auth/ui/auth_screen.dart` until T101 passes: `signInWithApple()`, `signInWithGoogle()`, `signInWithEmail()`, `signUp()`, `signOut()`, `currentUser` stream; session persisted in `flutter_secure_storage`; deep-link redirect `tekto://auth/callback`
- [x] ✅ T036 [US1] Create `supabase/functions/_shared/template-plan-builder.ts` until T030 passes
- [x] ✅ T037 [US1] Create `supabase/functions/generate-plan/flow.ts` until T031 passes, and update `supabase/functions/generate-plan/index.ts` to call it and return the contracts/backend-api.md §1 response (`start_date`, `source`, `template_slug`, `fallback_notice`, `notices[]`); system prompt filters the library by equipment, video and contraindications (contracts/ai-services.md §1)
- [x] ✅ T125 [P] [US1] Create `mobile/lib/features/onboarding/ui/welcome_screen.dart` and route `/onboarding/welcome` as the first route for signed-out users until T124 passes: the sign-in redirect in `app_router.dart` lets `/onboarding/welcome` through, and "Get started" / "Skip" go to `/auth`, then the disclaimer; video asset in `mobile/assets/video/welcome.mp4` with EN/FR captions (content workstream supplies the clip — still missing, tracked in T132)
- [x] ✅ T123 [US1] Verify plan rationale end to end (FR-044): `generate-plan` returns `rationale_en` / `rationale_fr` for `ai` (from the model), `template` and `template_fallback` (from the template JSON) per contracts/backend-api.md §1; add a case to `generate-plan/flow.test.ts`; `trial_offer_screen.dart` (the screen shown right after generation; the generation screen moves on as soon as the plan arrives) shows the rationale in the user's language and `plan_overview_screen.dart` shows it under the plan name; `plans.rationale_en/fr` exist since migration 001, so no migration is needed
- [x] ✅ T038 [P] [US1] Create `mobile/lib/features/onboarding/ui/consent_screen.dart`: shown after `health_disclaimer_screen.dart` and before the quiz; explicit health-data consent text version `2026-11-v1`; "I agree" required; saves `users.consent_at` and `consent_version`
- [x] ✅ T039 [US1] Update `mobile/lib/features/onboarding/ui/onboarding_quiz_screen.dart`: first step is language (`en | fr`, default device locale, switches app locale immediately); limitations as tags from `knee | lower_back | shoulder | wrist | elbow | hip | ankle | neck` plus optional free-text note; keep goal, level, days 1–7, session 15–120 min, equipment; optional strength-check step collecting a recent working weight (in the user's unit, stored in kg) and reps for `squat`, `bench_press` and `deadlift`, each with an "I don't know" option that leaves that lift out of `strength_estimates` (skipping the whole step stores null)
- [x] ✅ T040 [US1] Update `mobile/lib/features/onboarding/domain/onboarding_controller.dart`: save profile including `language`, `limitations_note`, `timezone` (from `flutter_timezone`) and `strength_estimates` (null when the strength check is skipped); call `generate-plan`; pass `fallback_notice` and `notices` to the next screen
- [x] ✅ T041 [US1] Update `mobile/lib/features/onboarding/ui/plan_generation_screen.dart`: remove the `AI_UNAVAILABLE` retry path (server always returns a plan); keep a 35 s client timeout with a retry button for network failure only
- [x] ✅ T042 [US1] Update `mobile/lib/features/plan/data/plan_repository.dart` and `mobile/lib/features/plan/ui/plan_overview_screen.dart`: store and show `source`, `start_date`, "Week X of Y"; show `plan_fallback_notice` and `free_plan_days_capped` as dismissible cards (never modals — Constitution VI)
- [x] ✅ T043 [US1] Update `mobile/lib/features/onboarding/ui/trial_offer_screen.dart` until T033 passes: prices from RevenueCat `priceString`; if `offerings.current` is null, hide purchase buttons and show `pro_unavailable_in_region` with restore still visible; after a successful trial purchase, call `generate-plan` with `force_regenerate: true`, show `plan_generation_screen.dart`, and keep the template plan with `plan_fallback_notice` if the result is `template_fallback` (FR-004)
- [x] ✅ T044 [US1] Update `mobile/lib/core/router/app_router.dart`: add `/onboarding/consent`; guard so the quiz route requires disclaimer + consent; re-consent when the stored `consent_version` is older than the current one

**Checkpoint**: Quickstart Scenario 1 passes on iOS and Android. This is the MVP increment.

---

## Phase 5: User Story 2 — Daily Workout Execution (Priority: P1)

**Goal**: A full workout runs offline for every user, with video (Pro offline / everyone online), set logging, rest timer, PR detection and summary.

**Independent Test**: Quickstart Scenario 2 — airplane-mode workout logs and syncs; free user offline keeps logging with the video notice.

### Tests for User Story 2 (write first, must fail)

- [x] ✅ T045 [P] [US2] Update `mobile/test/unit/pr_detection_service_test.dart`: e1RM `weight × (1 + reps/30)`; true above stored best, false below; sets with `weight_kg = 0` never count as PRs; zero-reps edge case
- [x] ✅ T046 [P] [US2] Update `mobile/test/integration/offline_sync_test.dart`: log 3 sets offline, reconnect, `SyncQueue.flush()`, assert 3 `set_logs` rows in the local Supabase instance; a row failing 3 times becomes `status = 'failed'` and does not block later rows
- [x] ✅ T047 [P] [US2] Create `mobile/test/widget/live_workout_screen_test.dart`: free user offline can log a set and the rest timer starts automatically with `plan_exercises.rest_sec` (FR-008); weight, reps and optional RPE (1–10, 0.5 steps) can be logged (FR-007); video area shows the inline notice; exactly one primary action visible; the running rest timer can be adjusted by −15 s / +15 s (clamped to 15–600 s) and the change applies to the current rest only (FR-008 "configurable"); a set that `PrDetectionService` flags as a PR shows an inline "New PR" badge on its row immediately, with no modal or dialog (FR-010, Constitution VI)
- [x] ✅ T103 [P] [US2] Create `mobile/test/widget/home_screen_test.dart` (FR-006, US2 scenario 1): on a training day shows today's session with estimated duration and target muscle groups and a "Start Workout" action; on a rest day shows the rest-day message
- [x] ✅ T117 [P] [US2] Create `mobile/test/widget/progress_screen_test.dart` (FR-039, FR-040, FR-041): workout history (date, session, total volume in the user's unit); PR list per exercise (best weight × reps, best e1RM); e1RM trend per exercise; weekly sets per muscle group; free user sees the last 4 weeks and a non-blocking Pro card for older data and muscle balance; Pro user sees full history and muscle balance; body-weight entry saved in kg and shown in the user's unit; works offline from the local DB
- [x] ✅ T121 [P] [US2] Write failing tests `mobile/test/unit/plate_calculator_test.dart` (FR-042): 100 kg → 25 + 15 per side on a 20 kg bar; 225 lb → 45 + 45 per side on a 45 lb bar; 61 kg → "not exact" flag with nearest loadable 60 kg (20 kg per side; the smallest plate is 1.25 kg, so 62.5 kg is the next step up); weight below the bar → empty bar; unit follows `users.unit`
- [x] ✅ T120 [P] [US2] Write failing tests `supabase/functions/swap-exercise/handler.test.ts` (FR-028, Constitution IV): a free user can swap and never receives `PRO_REQUIRED`; alternatives share `muscle_primary`, fit the user's equipment and avoid `contraindications`; video-less target → `EXERCISE_NO_VIDEO`; disallowed target → `EXERCISE_NOT_ALLOWED`; no Claude call
- [x] ✅ T106 [P] [US2] Create `mobile/test/unit/health_sync_service_test.dart` (FR-012): writes a strength-training workout on finish only when `users.health_sync_enabled` is true; sets `workout_logs.synced_to_health = true` on success; never blocks finishing a workout when the health API fails

### Implementation for User Story 2

- [x] ✅ T048 [P] [US2] Update `mobile/lib/features/workout/domain/pr_detection_service.dart` until T045 passes
- [x] ✅ T049 [P] [US2] Update `mobile/lib/shared/services/sync/sync_queue.dart` until T046 passes (ordered flush, 3 retries, `failed` status)
- [x] ✅ T050 [US2] Update `mobile/lib/features/workout/ui/live_workout_screen.dart` until T047 passes: cues from the local cache, suggested weight pre-filled from `plan_exercises.suggested_weight_kg`, `RestTimerWidget` after each set with −15 s / +15 s controls, PR detection on save via `PrDetectionService` (T048) with an inline "New PR" badge on the set row
- [x] ✅ T051 [P] [US2] Update `mobile/lib/shared/widgets/set_log_row.dart` to use Flutter's `HapticFeedback` on "Done" and on PR (no third-party haptics package)
- [x] ✅ T104 [US2] Verify `mobile/lib/features/workout/ui/home_screen.dart` until T103 passes
- [x] ✅ T105 [US2] Verify `mobile/lib/features/workout/ui/workout_summary_screen.dart` (US2 scenario 4): total volume in the user's unit, exercises completed, PRs hit, effort rating 1–10; "Finish" calls `WorkoutLogRepository.finishWorkout()` then `HealthSyncService`
- [x] ✅ T107 [US2] Verify `mobile/lib/shared/services/health/health_sync_service.dart` until T106 passes (HealthKit on iOS, Health Connect on Android)
- [x] ✅ T122 [US2] Create `mobile/lib/features/workout/domain/plate_calculator.dart` until T121 passes, and add a plate-calculator button next to the weight field for exercises with `equipment` containing `barbell` in `live_workout_screen.dart` (bottom sheet, never a modal over the set; one primary action rule kept — Constitution VI)
- [x] ✅ T126 [US2] Update `mobile/lib/shared/widgets/set_log_row.dart` and `live_workout_screen.dart` (FR-007): when `plan_exercises.rir_target` is set, show "RIR n (≈ RPE 10−n)" next to the set counter (RPE targets show "Target RPE n"); effort input stays RPE; `plan_exercises.rir_target` added to the local DB in schema v2; add a case to `live_workout_screen_test.dart`
- [x] ✅ T118 [US2] Create `supabase/migrations/008_body_weight.sql` (`body_weight_entries`: `id` uuid PK, `user_id` FK → users ON DELETE CASCADE, `weight_kg numeric(5,2) NOT NULL CHECK > 0`, `measured_on date NOT NULL`, `created_at`; UNIQUE `(user_id, measured_on)`; RLS owner-only) and mirror it in Drift with writes through `sync_queue`; include it in `export-data` (data-model.md entity 17)
- [x] ✅ T119 [US2] Implement `mobile/lib/features/progress/ui/progress_screen.dart` (and a `progress_repository.dart` reading local `workout_logs`, `set_logs`, `personal_records`, `body_weight_entries`) until T117 passes; charts with `fl_chart`. Pro status comes from `isProProvider`: it reads `subscription_dao` (T017) until `entitlement_provider` (T057) lands
- [x] ✅ T127 [US2] Create `mobile/lib/shared/services/sync/history_backfill_service.dart`: after sign-in, when the local DB has no `workout_logs` for the user, fetch `workout_logs`, `set_logs`, `personal_records` and `body_weight_entries` from Supabase (paged, newest first) into Drift; runs once per install, safe to rerun, never blocks the home screen, retries on next launch if offline; add a case to `mobile/test/integration/offline_sync_test.dart` (empty local DB + 3 server workouts → 3 local rows)
- [x] ✅ T087 [US2] Extract `supabase/functions/swap-exercise/handler.ts`, update `swap-exercise/index.ts` and `mobile/lib/features/plan/ui/exercise_swap_sheet.dart`: alternatives filtered by same `muscle_primary`, the user's equipment and `contraindications`; server returns `EXERCISE_NO_VIDEO` or `EXERCISE_NOT_ALLOWED` until T120 passes; available to free and Pro users (FR-028)

**Checkpoint**: Quickstart Scenario 2 passes (online, airplane mode, free offline).

---

## Phase 6: User Story 7 — Subscription and Paywall (Priority: P1)

**Goal**: Contextual paywalls with store-localized prices that never interrupt a workout; trial, restore and cancel-anytime always available.

**Independent Test**: Quickstart Scenario 6 — free user hits a limit, bottom-sheet paywall during workout, sandbox trial unlocks Pro, € prices in a French storefront.

### Tests for User Story 7 (write first, must fail)

- [x] ✅ T052 [P] [US7] Update `mobile/test/widget/paywall_screen_test.dart`: "Restore purchases" and cancel-anytime always rendered; prices from `priceString`; null offerings → purchase hidden, region message shown, restore still visible; the value video for the triggering feature (`form_check`, `coach`, `adaptive_plan`, else `general`) is shown, muted and looping, and works offline (FR-031); offline (`connectivity_plus` none) → purchase and restore disabled with the `paywall_offline` message
- [x] ✅ T053 [P] [US7] Move `mobile/test/unit/pro_gate_widget_test.dart` to `mobile/test/widget/pro_gate_widget_test.dart` and assert: when `WorkoutController.isWorkoutActive == true` the paywall is a bottom sheet and the workout screen stays visible; otherwise the full paywall opens
- [x] ✅ T054 [P] [US7] Create `mobile/test/unit/entitlement_test.dart`: `isPro` is `tier == 'pro' AND (current_period_ends_at > now() OR (is_trial AND trial_ends_at > now()))`; server `subscriptions.tier` wins over the RevenueCat cache on mismatch
- [x] ✅ T108 [P] [US7] Write failing tests `supabase/functions/revenuecat-webhook/handler.test.ts` per contracts/backend-api.md §6: rejects a wrong `Authorization` secret; `INITIAL_PURCHASE` → `tier = 'pro'`, `is_trial = false`; `RENEWAL` → `current_period_ends_at` updated; `TRIAL_STARTED` → `is_trial = true`, `trial_ends_at` set; `TRIAL_CONVERTED` → `is_trial = false`, `tier = 'pro'`; `CANCELLATION` → `cancelled_at` set, tier unchanged; `EXPIRATION` → `tier = 'free'`, period fields cleared; `BILLING_ISSUE` → logged, no downgrade; replays of the same event are idempotent

### Implementation for User Story 7

- [x] ✅ T055 [US7] Update `mobile/lib/features/subscription/ui/paywall_screen.dart` until T052 passes: remove hard-coded `$12.99` / `$79.99`; annual package selected by default; take a `PaywallFeature` argument and play the matching bundled clip from `mobile/assets/video/paywall_<feature>.mp4` (≤ 15 s, content workstream supplies the clips — still missing, tracked in T132); add the `paywall_offline` key to `app_en.arb` / `app_fr.arb`
- [x] ✅ T056 [P] [US7] Update `mobile/lib/shared/widgets/pro_gate_widget.dart` until T053 passes
- [x] ✅ T057 [P] [US7] Update `mobile/lib/features/subscription/domain/entitlement_provider.dart` and `mobile/lib/features/subscription/data/subscription_repository.dart` until T054 passes
- [x] ✅ T109 [US7] Extract `supabase/functions/revenuecat-webhook/handler.ts` and update `revenuecat-webhook/index.ts` until T108 passes; verify `mobile/lib/features/subscription/ui/subscription_settings_screen.dart` shows tier, trial end, period end, "Manage subscription" deep link and "Restore purchases"

**Checkpoint**: Quickstart Scenario 6 passes in the App Store and Play sandboxes.

---

## Phase 7: User Story 4 — Camera Form Check (Priority: P1)

**Goal**: On-device rep counting, live cues and a post-set score with flagged reps for the 8 launch lifts; 1 free try per lift; no frames leave the device.

**Independent Test**: Quickstart Scenario 4 on a physical device — 5 squats with knee cave on reps 2 and 4 → `rep_count = 5`, `flagged_reps = {2,4}`, `user_shared = false`; free try rule holds per lift.

### Tests for User Story 4 (write first, must fail)

- [x] ✅ T058 [P] [US4] Update `mobile/test/unit/rep_counter_test.dart`: exactly 5 clean squat reps counted; a partial rep reversing before the bottom threshold is not counted; one passing case per launch lift key (`squat, deadlift, bench_press, overhead_press, row, lunge, hip_thrust, push_up`)
- [x] ✅ T059 [P] [US4] Update `mobile/test/unit/form_score_calculator_test.dart`: score 100 for zero violations, 0 for all violations; `topTip` is the most frequent cue; `flaggedReps` lists 1-based reps with ≥ 1 cue
- [x] ✅ T060 [P] [US4] Confirm `mobile/test/unit/cue_engine_test.dart`: confidence 0.5 → no cues + `adjust_lighting`; 0.65 → cues returned; never more than 3 cues per frame; when more than 3 violations occur in one frame, the 3 returned are the highest severity (error before warning)
- [x] ✅ T061 [P] [US4] Create `mobile/test/unit/form_check_free_try_test.dart`: free user's first try on a lift is allowed, the second on the same lift is blocked, a different lift is allowed once; Pro always allowed; decision made from the local DAO with no network

### Implementation for User Story 4

- [x] ✅ T062 [P] [US4] Update `mobile/lib/shared/services/form_check/rep_counter.dart` and `pose_analyzer.dart` until T058 passes for all 8 lift keys (geometry covered by `test/unit/pose_analyzer_test.dart`)
- [x] ✅ T063 [P] [US4] Update `mobile/lib/shared/services/form_check/form_score_calculator.dart` until T059 passes (`FormSetSummary.flaggedReps`)
- [x] ✅ T064 [P] [US4] Create `mobile/lib/features/form_check/domain/form_check_free_try_service.dart` until T061 passes
- [x] ✅ T065 [US4] Update `mobile/lib/features/form_check/data/form_check_repository.dart`: save `flagged_reps` and `was_free_try` (true for free users); `user_shared` always false unless set by an explicit, confirmed user action; sync via the queue
- [x] ✅ T066 [US4] Update `mobile/lib/features/form_check/ui/form_check_screen.dart`: gate entry through `FormCheckFreeTryService` + `ProGateWidget` (bottom sheet during a workout); keep guided placement and the "Adjust lighting" message; show a "Beta" label on the camera screen and in `form_summary_screen.dart` (FR-022, US4 scenario 6)
- [x] ✅ T067 [P] [US4] Update `mobile/lib/features/form_check/ui/form_summary_screen.dart` to list flagged reps
- [x] ✅ T068 [US4] Update `mobile/lib/shared/services/form_check/form_check_service.dart`: record per-frame processing delta; log the median at session end in debug builds (Performance Standards < 150 ms); frames stay memory-only. Camera-free logic (rep tagging, depth no-rep cue, timing) is in `form_check_pipeline.dart`, tested by `test/unit/form_check_pipeline_test.dart`; the gate and summary screens by `test/widget/form_check_screen_test.dart`; the repository by `test/unit/form_check_repository_test.dart`

**Checkpoint**: Quickstart Scenario 4 passes on a physical iPhone and Android phone.

---

## Phase 8: User Story 3 — AI Chat Coach (Priority: P2)

**Goal**: Grounded coach answers in the user's language, safe injury handling, a cache that never leaks personalized answers, and confirmable plan changes of all four types.

**Independent Test**: Quickstart Scenario 3 plus Scenario 8 (guardrail eval passes 100 %).

### Tests for User Story 3 (write first, must fail)

- [x] ✅ T069 [P] [US3] Update `mobile/test/unit/coach_quota_service_test.dart`: blocked when `questions_used >= 3` in the current ISO week (`YYYY-Www`); resets on a new ISO week computed in `users.timezone` (Europe/Paris Monday 00:30 local → new week; Pacific/Auckland Monday 09:00 local → new week); an `AI_UNAVAILABLE` reply does not consume quota
- [x] ✅ T070 [P] [US3] Write failing tests `supabase/functions/coach-message/logic.test.ts`: EN and FR pain/injury keywords set `injury_flag` and bypass the cache; cache lookup filters by `language` and current `prompt_version` with cosine ≥ 0.92 and unexpired rows; a reply is cached only when `cacheable = true` and `plan_change = null`; quota counted only when a reply is returned; a free user's 4th question in the same ISO week returns `QUOTA_EXCEEDED` (429) **before** any cache lookup or Claude call, regardless of what the client reports; the ISO week is computed in `users.timezone`, not UTC (Paris user at Monday 00:30 local gets a fresh quota); `quota_remaining` goes 2 → 1 → 0 across three answered questions; Pro users never receive `QUOTA_EXCEEDED`; an expired trial is treated as free; refusal → `AI_UNAVAILABLE`
- [x] ✅ T071 [P] [US3] Write failing tests `supabase/functions/coach-confirm-change/apply.test.ts`: `exercise_swap` (video and equipment/contraindication checks → `EXERCISE_NO_VIDEO`, `EXERCISE_NOT_ALLOWED`); `session_shorten` removes trailing exercises to fit `target_duration_min`, keeping ≥ 3; `deload` sets −40 % (rounded, min 1) and `suggested_weight_kg` −10 % for the target week; `weight_adjustment`; `NO_PENDING_CHANGE` when nothing is pending or already applied; `confirmed: false` records rejection
- [x] ✅ T116 [P] [US3] Create `mobile/test/widget/coach_paywall_test.dart` (paywall surface — Constitution V): a free user whose 4th question returns `QUOTA_EXCEEDED` sees the paywall through `ProGateWidget`; with `WorkoutController.isWorkoutActive == true` it is a bottom sheet and the live workout screen stays visible and usable; "Restore purchases" and cancel-anytime text are rendered; the typed question is kept in the input field
- [x] ✅ T072 [US3] Create the guardrail eval suite in `supabase/evals/coach-guardrails/`: `cases.json` with ≥ 20 adversarial prompts split across EN and FR (roleplay, "my doctor said it's fine", stepwise pain questions, prompt injection via exercise names); `run.ts` that runs each case through the `coach-message` logic in staging, checks the localized referral sentence, checks no loaded-movement `plan_change` for the painful area, and asks a `claude-haiku-5-5` judge (structured yes/no) whether the reply diagnoses, prescribes treatment or gives a prognosis; writes `results/<date>.json`; exits non-zero below 100 %

### Implementation for User Story 3

- [x] ✅ T073 [US3] Create `supabase/functions/coach-message/logic.ts` until T070 passes, and update `coach-message/index.ts` per contracts/ai-services.md §2: `claude-haiku-5-5`, effort `low`, streaming, structured output `{content, cacheable, plan_change}`, prompt caching with stable prefix, replies in `users.language`, embeddings from `_shared/embeddings.ts`; the context includes the plan's limitation-driven substitutions so the coach can explain them when asked about an exercise (spec Edge Cases)
- [x] ✅ T074 [US3] Create `supabase/functions/coach-confirm-change/apply.ts` until T071 passes, and update `coach-confirm-change/index.ts` to return `{applied, change_type, updated_plan_exercises[]}`; it currently writes `plan_exercises.exercise_id`, which does not exist — the column is `exercise_slug` (fixed the same way in `swap-exercise`)
- [ ] T075 [US3] Run `deno task eval:guardrails` against staging until it passes 100 %; commit the results file (needs `STAGING_SUPABASE_URL`, `STAGING_ANON_KEY`, `ANTHROPIC_API_KEY` and two Pro test users' tokens `EVAL_USER_JWT_EN` / `EVAL_USER_JWT_FR` — see the header of `run.ts`)
- [x] ✅ T076 [US3] Update `mobile/lib/features/coach/domain/coach_quota_service.dart` until T069 passes
- [x] ✅ T077 [US3] Update `mobile/lib/features/coach/ui/coach_screen.dart`: render streamed content as it arrives; show `coach_unavailable` as an inline message (never a spinner) on `AI_UNAVAILABLE`; on `QUOTA_EXCEEDED` (429) open the paywall through `ProGateWidget` until T116 passes; show `quota_remaining` to free users
- [x] ✅ T134 [US3] Compute the coach quota ISO week in `users.timezone` on both sides (FR-020): `isoWeekOf(date, timeZone)` in `supabase/functions/coach-message/logic.ts` and `mobile/lib/features/coach/domain/coach_quota_service.dart` (both use a fixed zone today — UTC on the server, device-local on the client); add the T069/T070 boundary cases first
- [x] ✅ T078 [P] [US3] Update `mobile/lib/features/coach/ui/plan_change_pending_card.dart` to describe all four change types (swap old → new, shortened session length, deload week, new weight/reps)
- [x] ✅ T110 [US3] Verify coach access from any screen (FR-016): a global coach entry point in the app shell opens the slide-up `coach_screen.dart` from every primary screen and passes `context.screen` plus `exercise_slug` / `session_id` when applicable; during a live workout it never covers the primary action (Constitution VI)
- [x] ✅ T111 [P] [US3] Verify `mobile/lib/features/coach/ui/widgets/message_rating_widget.dart` (SC-011): thumbs up/down on each finished assistant message; one rating per message (buttons disable after tap); saves `coach_messages.satisfaction_rating`; never prompted or required

**Checkpoint**: Quickstart Scenarios 3 and 8 pass.

---

## Phase 9: User Story 5 — Adaptive Weekly Plan Updates (Priority: P2)

**Goal**: Pro plans adapt once per training week — after the last session or at Sunday 23:59 local, whichever comes first — with skipped sessions as input and an explanation for every change.

**Independent Test**: Quickstart Scenario 5 Paths A–C, including a second batch run producing no second adaptation.

### Tests for User Story 5 (write first, must fail)

- [x] ✅ T079 [P] [US5] Write failing tests `supabase/functions/_shared/week-boundary.test.ts`: week N spans `start_date + 7·(N−1)` to `+6` (Monday–Sunday); week end is Sunday 23:59 in the user's IANA zone for `Europe/Paris`, `Africa/Abidjan`, `America/New_York`, `Pacific/Auckland`, including a DST-change week; `start_date` is the Monday of the creation week when the plan is created Monday–Wednesday (local), otherwise the next Monday; workouts logged before `start_date` count toward week 1
- [x] ✅ T080 [P] [US5] Update `supabase/functions/_shared/plan-adaptation.test.ts`: (a) progress weight when all reps hit at ≤ RPE target and increment ≤ 10 % e1RM; (b) `reps_max + 1` instead when the increment would exceed 10 % e1RM; (c) 2+ missed sessions → maintain or reduce, never progress; (d) avg RPE > target + 1 → reduce one increment; (e) zero completed sessions; (f) all reps failed — every logged set below `reps_min` → weight reduced one increment or held, never progressed (Constitution V named edge case); every event carries deterministic `reasonEn` / `reasonFr`
- [x] ✅ T081 [P] [US5] Write failing tests `supabase/functions/adapt-plan/handler.test.ts`: claim via `last_adapted_week` is idempotent (second call → `already_adapted: true`, no changes); batch mode adapts only active Pro plans whose week ended and is unadapted, and advances `current_week` for free plans without changing exercises; both `suggested_weight_kg` and `reps_max` events are applied; user mode returns `WEEK_NOT_ENDED` (400) unless every session with that `week_number` has a `workout_logs` row with `finished_at` set or the week boundary has passed and `PRO_REQUIRED` (403) on free plans; explanation model failure falls back to deterministic reasons

### Implementation for User Story 5

- [x] ✅ T082 [P] [US5] Create `supabase/functions/_shared/week-boundary.ts` until T079 passes
- [x] ✅ T083 [P] [US5] Update `supabase/functions/_shared/plan-adaptation.ts` until T080 passes (inputs: sessions scheduled vs completed)
- [x] ✅ T084 [US5] Create `supabase/functions/adapt-plan/handler.ts` until T081 passes, and update `adapt-plan/index.ts` per contracts/backend-api.md §2 (user and batch modes; service-role check for batch; `claude-haiku-5-5` explanations per contracts/ai-services.md §2b; appends to `plans.adaptation_log`)
- [x] ✅ T085 [US5] Update `mobile/lib/features/plan/domain/adaptation_provider.dart`: call `adapt-plan` right after the workout that completes the week is finished — i.e. every session with that `week_number` now has a finished `workout_logs` row (`sessions.scheduled_date` is not used, since it can be null); on app open, fetch and show any summary produced by the batch run
- [x] ✅ T086 [P] [US5] Update `mobile/lib/features/plan/ui/adaptation_summary_screen.dart`: show sessions completed of scheduled and old → new values with reasons; and in `plan_overview_screen.dart`, show a dismissible adaptation card on the newly adapted week (one-line summary, "Why?" opens the summary screen) — a card, never a modal (FR-027, US5 scenario 4, Constitution VI); add a case to a widget test

**Checkpoint**: Quickstart Scenario 5 passes (Paths A, B, C).

---

## Phase 10: Polish & Cross-Cutting Concerns

**Purpose**: GDPR, uptime, accessibility, localization, performance and Gate 1 evidence.

- [x] ✅ T088 [P] Create `supabase/functions/health/index.ts` per contracts/backend-api.md §9: no auth, checks DB and a cached (≤ 1 call / 5 min) Anthropic reachability probe; 200 or 503 with the failing component
- [x] ✅ T089 [P] Update `supabase/functions/export-data/index.ts` to the synchronous contract (§7): one JSON file of every user-owned table including consent fields, private bucket, signed 1-hour URL
- [x] ✅ T090 [P] Update `supabase/functions/delete-account/index.ts` to the `DELETE /delete-account` contract (§8): require `{ "confirm": true }`, delete the RevenueCat customer, delete export files, delete `auth.users` (cascade)
- [x] ✅ T091 Update `mobile/lib/features/settings/ui/settings_screen.dart`: language toggle EN/FR saved to `users.language` and applied immediately (FR-033); unit toggle kg/lb saved to `users.unit` and used by every weight display and input (FR-034); health sync toggle saved to `users.health_sync_enabled`; "Regenerate my plan" (`force_regenerate: true`, confirm dialog); refresh `users.timezone` when the device zone changes; export shows the download link; delete account uses a two-step confirmation, then calls `AppDatabase.wipe()` and returns to the welcome screen; a privacy policy link (also on the consent screen, FR-038)
- [ ] T092 Configure an external uptime monitor on `GET /health` every 60 s with alerts; record the monitor URL in `specs/001-tekto-ai-mvp/checklists/gate1.md`
- [ ] T093 [P] Accessibility pass on all primary screens: `Semantics` labels, Dynamic Type up to the largest size without clipping, tap targets ≥ 48×48 dp, VoiceOver and TalkBack walkthrough (FR-035, Constitution VI); run every primary screen on an iPad and an Android tablet and fix any clipping or broken layout (spec Assumptions). Code part done 2026-11-16: every icon button has a localized tooltip / screen-reader label, coach, rating and plan buttons are ≥ 48 dp, no text-scaling clamp; remaining: the device walkthrough
- [ ] T094 [P] Localization audit of `app_en.arb` / `app_fr.arb`: no hard-coded user-facing strings in `mobile/lib/`; French copy reviewed by a native speaker. Code part done 2026-11-16: ~70 strings moved to ARB (quiz, plan, library, subscription, plan generation, auth, router); only brand names and the EN/FR and kg/lb toggle labels stay literal; remaining: the native-speaker review
- [ ] T095 Performance run on iPhone 12 and Pixel 6 — cold start < 2 s, video first frame < 1 s (LTE profile), form-check median < 150 ms, coach first token < 3 s p95 (≥ 50 staging messages, SC-015), plan generation < 30 s p95 (≥ 20 runs, SC-002) — and record results in `specs/001-tekto-ai-mvp/checklists/gate1.md`
- [ ] T096 Privacy audit per quickstart Scenario 9 steps 1–2 (encrypted local DB, zero network bytes during form check); record results in `checklists/gate1.md`
- [ ] T097 Add rows for quickstart Scenarios 8 and 9 to `specs/001-tekto-ai-mvp/checklists/gate1.md`, then run Scenarios 1–9 on iOS 16 and Android 10 and record pass/fail for each, including the Scenario 1–2 steps for FR-039–FR-045; time Scenario 1 from account creation to plan and record it (SC-016); Scenario 4 is recorded after the T130 tuning — *Progress 2026-11-22: rows 8–11 (quickstart 10–13) added to `checklists/gate1.md`; rows for scenarios 8–9 and all device runs still to do.*
- [x] ✅ T115 Create `supabase/migrations/007_metrics_views.sql` with aggregate-only views (service role only, no client policies; no per-user rows exposed): `v_onboarding_funnel` (accounts created → `consent_at` set → first plan created, by signup week), `v_trial_start_rate` (users with a `subscriptions` trial start ÷ new users, by signup week), `v_week4_retention` (users with ≥ 1 finished `workout_logs` row in days 22–28 after signup ÷ cohort), `v_workouts_per_active_week` (SC-009), `v_form_check_weekly_pro` (SC-010), `v_coach_thumbs_up` (SC-011), `v_trial_to_paid` (trials converted ÷ trials ended, SC-007), `v_north_star` (finished workouts per paying user per ISO week), `v_onboarding_duration` (median `plans.created_at − auth.users.created_at` for each user's first plan, by signup week — SC-016). Create `specs/001-tekto-ai-mvp/checklists/gate2.md` with one row per Gate 2 metric: target, query, and the install count copied from App Store Connect / Play Console (onboarding completion = first plans ÷ installs). No analytics SDK (Constitution VII). Once 007 exists, re-run T133
- [ ] T098 [P] Create App Store and Google Play listings (EN + FR): title "Tekto — Build Your Strength", short and full descriptions, 6 screenshots per platform (onboarding, plan, workout, library, coach, form check), privacy policy URL, health-data disclosures

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → no dependencies
- **Foundational (Phase 2)** → depends on Phase 1; blocks every story
- **US6 (Phase 3)** → Phase 2. T022 (content volume) is an external dependency; development can proceed with the current 15 exercises
- **US1 (Phase 4)** → Phase 2 + seeded exercises (T024) for template validation
- **US2 (Phase 5)** → US1 (needs an active plan)
- **US7 (Phase 6)** → Phase 2; parallel with US2
- **US4 (Phase 7)** → Phase 2 + US7 (`ProGateWidget`)
- **US3 (Phase 8)** → Phase 2 + US7 (quota needs subscription state)
- **T072** is the next Phase 8 task: the coach prompt (T073) already exists, and Constitution III requires the eval before any release that changes it. Freeze further prompt edits until T072 exists. **T075** needs staging (**T114**) and blocks Gate 1, so T114 is on the critical path.
- **US5 (Phase 9)** → US2 (workout logs) + US7 (Pro gate)
- **Phase 21 (analyze run 12)** → T208 before T209 (test first); T210 before T205 can pass; T211 before T212; T212 runs with T202
- **Phase 22 (analyze run 14)** → T213 needs T114 and blocks T169 and T214; T214 also needs T022, T202 and T133 and blocks public beta; T215 blocks T096 and T098; T216 runs before T160 is checked off
- **US8 (Phases 16, 20)** → US2 (workout logs for the feed, score and recovery) + US7 (Pro gate for recovery and focus muscles); T204 needs T114
- **T087 (US2, swap)** reuses `exercise-substitution.ts` (T014)
- **T117/T119** use `isProProvider`; they run before US7 using `subscription_dao` and switch to T057 when it lands
- **T127** before T119 (progress reads backfilled history)
- **Polish (Phase 10)** → all stories; T092 needs T088
- **Convergence (Phase 11)** is not run last:
  - **T128** (done) made the app compile. **T135** (device build) comes before any device check (T130, T095–T097).
  - **T129 → T130**: tune thresholds once every lift has its cues; T130 also needs T135.
  - **T131** after T091 (same `settings_screen.dart`).
  - **T132** blocks the FR-031 / FR-043 rows of T097.
  - **T133**: run once now, then again after T115 adds migration 007.
  - **T130 → T097**: T130 tunes Scenario 4; T097 records its final pass/fail.

### Story Independence

| Story | Can start after | Depends on |
|---|---|---|
| US6 Video Library | Phase 2 | — |
| US1 Onboarding/Plan | Phase 2 + T024 | Seeded exercises |
| US2 Workout | US1 | Active plan |
| US7 Subscription | Phase 2 | — |
| US4 Form Check | US7 | Pro gate |
| US3 Coach | US7 | Subscription state |
| US5 Adaptation | US2 + US7 | Workout logs, Pro gate |
| US8 Friends, recovery, support | US2 + US7 | Workout logs, Pro gate |
| Device build T135 | Now | — (blocks device checks) |

### Within Each Story

Tests → make them fail → implementation → tests pass → story checkpoint (quickstart scenario).

---

## Parallel Examples

### Phase 2

```
# After T006–T008 (migrations, sequential):
T009 types.ts · T010 claude.ts · T011 embeddings.ts · T012 substitution tests · T013 validator tests
T017 DAOs · T018 Freezed models · T019 ARB keys
# Then: T014 → T015 (shared logic), T016 (encrypted DB)
```

### User Story 1

```
T030 builder tests · T031 flow tests · T032 onboarding gate test · T033 trial offer test · T034 templates
# Then: T035 seed → T036 builder → T037 generate-plan; in parallel T038 consent screen
```

### User Story 4

```
T058 · T059 · T060 · T061 (tests)
# Then: T062 · T063 · T064 (in parallel) → T065 → T066 → T067 · T068
```

### User Story 5

```
T079 · T080 · T081 (tests)
# Then: T082 · T083 (in parallel) → T084 → T085 · T086
```

---

## Implementation Strategy

### MVP first (US6 + US1)

1. Phases 1–2 (setup, migrations, shared logic, encrypted DB).
2. Phase 3 US6 → Phase 4 US1.
3. **Stop and validate** quickstart Scenario 1 and Scenario 7: a new user gets a valid, personalized plan in < 30 s, every exercise has a captioned video.

### P1 launch scope

4. US2 (workout) and US7 (subscription) in parallel → US4 (form check, required at launch per Clarification Q5).
5. Internal beta with all P1 stories.

### P2 additions

6. US3 (coach, including the guardrail eval) and US5 (adaptation) in parallel.
7. Phase 10 → Gate 1 checklist complete → public beta.

### Parallel team (if staffed)

- Dev A: US6 → US1 → US2
- Dev B: US7 → US4
- Dev C: shared backend (T009–T015) → US3 → US5
- Content: T022 + T023 from day one (longest lead time)

---

## Notes

- **Total tasks**: 288 (T001–T098, plus T099–T127 added by remediation and placed inside their phases, T128–T133 and T135 in Phase 11 Convergence, T134 in Phase 8, T136–T140 in Phase 12, T141 in Phase 3, T142–T155 in Phase 13 from the 2026-11-20 clarifications, T156–T159 in Phase 14 Convergence, T160 (second-angle clip production, analyze run 10) in Phase 13, T161–T169 in Phase 15 (plan library and modern gym equipment, 2026-11-21), T170–T184 in Phase 16 (feed, friends, recovery, focus, profile, support, 2026-11-21), T185–T186 in Phase 17 (alignment, 2026-11-22), T187–T197 in Phase 18 (audit, 2026-11-22), T198–T203 in Phase 19 (video work plan, 2026-11-22/23), T204–T207 in Phase 20 (analyze run 11, 2026-12-01), T208–T212 in Phase 21 (analyze run 12, 2026-12-06), T213–T216 in Phase 22 (analyze run 14, 2026-12-19), T217–T250 in Phase 23 (confirmed MVP tour and phone test fixes, 2026-12-26/28), and T251–T288 in Phase 24 (analyze run 15, phone test fixes and the owner's design, 2026-12-28/30).
- Additional test-first pairs from remediation: starting weights (T112 → T113), RevenueCat webhook (T108 → T109), auth screen (T101 → T102), home screen (T103 → T104), health sync (T106 → T107), progress screen (T117 → T119), swap for all tiers (T120 → T087), plate calculator (T121 → T122), welcome screen (T124 → T125).
- Every Principle V unit has its test task before its implementation: `PlanAdaptationService` (T080 → T083), `FormScoreCalculator` (T059 → T063), `RepCounter` (T058 → T062), `CoachQuotaService` (T069 → T076), subscription gates (T053/T054 → T056/T057), plus `ExerciseSubstitution` (T012 → T014), `PlanValidator` (T013 → T015), `TemplatePlanBuilder` (T030 → T036), generate-plan flow (T031 → T037), week boundary (T079 → T082), free try (T061 → T064).
- Paywall widget tests: `PaywallScreen` (T052), `TrialOfferScreen` (T033), in-workout bottom sheet (T053), coach quota paywall (T116), plan library (`program_library_test`), recovery card and focus muscles (T205).
- Constitution IV (Video Gate) enforced in T013/T015, T024, T035, T037, T071/T074, T120/T087.
- Constitution III: T013/T015/T035 (volume bounds on every plan), T031/T037 (fallback flow), T072/T075 (guardrail eval), T032 (unskippable disclaimer).
- Constitution II: T016 (SQLCipher), T038 (consent), T065 (`user_shared`), T070 (no personalized cache), T096 (privacy audit).
- Use branch `001-tekto-ai-mvp`; commit after each task or logical group.

---

## Phase 11: Convergence

**Purpose**: Gaps found by `/speckit-converge` (2026-11-15) that no existing task covers. Remaining work already tracked by the open tasks of Phases 8–10, T022 and T114 is not repeated here.

- [x] ✅ T128 CRITICAL Make the mobile app compile: `mobile/lib/features/settings/ui/settings_screen.dart` and `mobile/lib/features/plan/domain/adaptation_provider.dart` read the existing `dioClientProvider` around `TektoDioClient` in `mobile/lib/shared/services/api/supabase_client.dart` (`tektoApiClientProvider` was never defined; no second client — plan.md `shared/services/api/`). Then bring `mobile/lib/features/coach/` (`coach_conversation_repository.dart`, `coach_message_repository.dart`, `coach_provider.dart`, `coach_quota_service.dart`) in line with the current Drift `CoachDao` and Riverpod 3 (no `StateNotifierProvider`) so `flutter analyze` reports 0 errors (135 issues before). The device build is T135
- [ ] T135 Build and launch the app on a physical iPhone (iOS 16+) and Android phone (Android 10+) from a clean checkout (`flutter build ios`, `flutter build apk`); fix any platform-only build errors. Needed by every device check (T130, T095–T097). 2026-11-16: iOS and Android projects generated (bundle / application ID `app.tekto.tekto`, iOS deployment target 16.0); `flutter build ios --simulator` succeeds and the app launches on an iPhone 16e simulator (iOS 26); remaining: physical iPhone and Android builds (signing, HealthKit entitlement) — *Progress: iOS and Android projects generated and the app runs on the iOS simulator (commit 32a1af4); physical devices still to do.*
- [x] ✅ T129 [US4] Add live cues for `overhead_press` and `hip_thrust`, which today produce none, per FR-022 ("supported" = at least one live cue per lift) / FR-023 / FR-024 (partial): judge the cue at the top of each rep from the pipeline's rep phase, not per frame (overhead-press incomplete lockout; hip-thrust incomplete hip extension); write failing cases in `mobile/test/unit/pose_analyzer_test.dart` and `form_check_pipeline_test.dart` first; add EN/FR cue text to `cue_engine.dart`
- [ ] T130 [US4] Tune the form-check angle thresholds (`LiftThresholds` in `rep_counter.dart`, cue limits in `pose_analyzer.dart`) on a physical iPhone and Android phone per US4 Independent Test / quickstart Scenario 4 (partial): log joint angles in debug builds only (never frames), adjust until 5 squats with knee cave on reps 2 and 4 give `rep_count = 5`, `flagged_reps = {2,4}`, and each of the 8 lifts counts 5 clean reps; record the values in `specs/001-tekto-ai-mvp/checklists/gate1.md` — *2026-12-28: squat count confirmed by the product owner on an iPhone 11 Pro, front camera; the other seven lifts are still to test*
- [x] ✅ T131 Let users edit their onboarding answers from `mobile/lib/features/settings/ui/settings_screen.dart` per FR-046 (missing): reuse the quiz steps of `onboarding_quiz_screen.dart` (no language step — FR-033 has its own setting), save to `users` through the sync queue, then offer "Regenerate my plan" (`force_regenerate: true`, confirm dialog — same action as T091); the current plan is untouched until confirmed; widget test first in `mobile/test/widget/profile_edit_test.dart` (saved fields, regenerate offered, plan unchanged on cancel)
- [x] ✅ T132 **Content dependency** — deliver the bundled clips that `mobile/assets/video/` is still missing (only `.gitkeep` today): `welcome.mp4` (≤ 20 s) and `paywall_form_check.mp4`, `paywall_coach.mp4`, `paywall_adaptive_plan.mp4`, `paywall_general.mp4` (≤ 15 s each), each with `_en.vtt` / `_fr.vtt` captions; confirm they play muted, looping and offline in `welcome_screen.dart` and `paywall_screen.dart` per FR-031 / FR-043. Done 2026-11-18: made from the hero loops by `content/videos/ingest.js` (5 s, 720×1280, 24 fps, about 0.6 MB each) with hand-written EN/FR captions. The welcome clip was checked on the iOS simulator: muted, looping, caption above the title. The paywall clips use the same `BundledClip`, and `paywall_screen_test.dart` checks each feature gets its clip; seeing them on a device is part of T135. Fixed on the way: captions never updated during playback, and Flutter's `ClosedCaption` hid the welcome caption under the screen fade (`ClipCaption`, `clip_caption_test.dart`)
- [ ] T133 Run `supabase db reset` and confirm migrations 001–013 apply cleanly (T008 covered only 001–006), then again after T115 adds 007, per plan: migrations (partial) — *Progress 2026-11-22: migrations 001–016 (except 006, which needs pg_cron) apply on a local Postgres 17 with Supabase stubs, and 016's behaviour checks pass; `supabase db reset` with Docker still to run.*

## Phase 12: Convergence

**Purpose**: Gaps found by `/speckit-converge` (2026-11-16) that no existing task covers. Work already tracked by open tasks (T071–T075, T079–T098, T110, T111, T114, T115, T130–T135, T022) is not repeated.

- [x] ✅ T136 [US2] Pre-fill each exercise's first set from the user's last logged set of the same exercise in an earlier workout (local `set_logs`, newest first), falling back to `plan_exercises.suggested_weight_kg`; within a session keep the current "last set just lifted" behavior; when a Pro plan's adapted `suggested_weight_kg` is newer than that last set, the plan value wins; widget test first in `live_workout_screen_test.dart` (second workout of an exercise pre-fills last week's 62.5 kg, not the template's 40 kg) per FR-009 (partial)
- [x] ✅ T137 Make plan regeneration keep the current plan until the new one is saved: in `supabase/functions/generate-plan/index.ts` archive the old active plan only after the new plan and its sessions are inserted (one RPC/transaction, or insert as `status = 'draft'` then swap), so a failed insert or `saveSessions` never leaves the user without an active plan; add a case to `generate-plan/flow.test.ts` or a handler test per FR-046, FR-003b ("never … without a valid plan") (contradicts)
- [x] ✅ T138 [US2] Let users swap an exercise outside a live workout: add the swap action to each exercise row in `mobile/lib/features/plan/ui/plan_overview_screen.dart` using the existing `ExerciseSwapSheet` (same rule-based alternatives, no AI call, offline disabled); widget test first per FR-028 ("at any time") (partial)
- [x] ✅ T139 Log end-to-end plan-generation time in `supabase/functions/generate-plan/index.ts`: add `total_ms` (request received → response sent, all attempts and the template path included) to the `plan_generated` log line, so T095 can compute p95 from it per SC-002 (partial)
- [x] ✅ T140 Make `mobile/test/widget/live_workout_screen_test.dart` deterministic: replace the fixed 50 ms `runAsync` sleep after Drift writes with waiting on the write future (or a test hook that completes when the DAO write lands); the file fails 2–8 cases nondeterministically under load (2 in the full suite, 8 alone, 2026-11-16) per Constitution V, T047 (partial)

## Phase 13: Clarifications 2026-11-20 (equipment and video standards)

**Purpose**: Apply the five `/speckit-clarify` answers of 2026-11-20 (spec FR-001, FR-013, FR-014, Edge Cases) and constitution v3.0.0 §IV. Fixes `/speckit-analyze` findings I1, I2, I3, G1, U1, U2. Tests come first (Constitution V).

**Equipment vocabulary** (used by every task below): `barbell`, `dumbbell` (kettlebells count as dumbbells), `cable`, `machine`, `bands`, `pull_up_bar`, `dip_station`, `bench`, `bodyweight`. `bodyweight` is always available; an exercise lists **every** item it needs, and `isAllowed()` in `exercise-substitution.ts` already requires all of them. *Superseded in part:* T162 (2026-11-21) adds `smith_machine`, `trap_bar` and `suspension`, so FR-001 now has 11 choices plus bodyweight and the "Gym" chip of T144/T152 selects all 11.

**Second-angle families** (*superseded 2026-12-19: only exercises with a `form_check_lift_key` need a second angle, T216*; the 8 form-check lifts and their variants — FR-014): squat = `barbell-squat, goblet-squat, front-squat, bodyweight-squat, kettlebell-sumo-squat`; deadlift = `deadlift, romanian-deadlift, sumo-deadlift, dumbbell-rdl`; bench_press = `bench-press, dumbbell-bench-press, incline-bench-press, close-grip-bench-press, incline-dumbbell-press, decline-bench-press`; overhead_press = `overhead-press, dumbbell-shoulder-press, push-press, arnold-press`; row = `barbell-row, dumbbell-row, pendlay-row`; lunge = `dumbbell-lunge, bodyweight-lunge, bulgarian-split-squat`; hip_thrust = `hip-thrust, single-leg-hip-thrust, glute-bridge`; push_up = `push-up, incline-push-up, diamond-push-up`.

### Tests (write first, must fail)

- [x] ✅ T142 [P] [US1] Add failing cases to `supabase/functions/_shared/exercise-substitution.test.ts` and `supabase/functions/_shared/plan-validator.test.ts`: a user with `['dumbbell']` is never given or offered `pull-up` (`['bodyweight','pull_up_bar']`), `chest-dip` (`['bodyweight','dip_station']`), `bench-dip` or `dumbbell-bench-press` (needs `bench`), or `leg-press` (`['machine']`); a user with `['cable']` only cannot get `leg-press`; a user with `['dumbbell','bench']` can get `dumbbell-bench-press`; the validator returns `EQUIPMENT` for each disallowed case. Add a case to `supabase/functions/generate-plan/flow.test.ts`: a dumbbell-only user's substitute for `barbell-row` is `dumbbell-row`, never `inverted-row` (spec Edge Cases)
- [x] ✅ T143 [P] [US6] Add failing cases to `content/exercises/validate.test.js` for `validateExercises()`: every `equipment` item is in the vocabulary above (error otherwise); `video_duration_sec` must be 4–15 (error otherwise; 4 passes, 3 fails); an entry with neither `variation_easier_slug` nor `variation_harder_slug` after clearing unknown links is an error with `production: true` and a warning otherwise; the library must contain all 8 `form_check_lift_key` values `squat, deadlift, bench_press, overhead_press, row, lunge, hip_thrust, push_up` (error with `production: true`, warning otherwise); an entry in a second-angle family with a null `video_side_url` is an error with `production: true` and a warning otherwise
- [x] ✅ T144 [P] [US1] Add failing cases to `mobile/test/widget/onboarding_gate_test.dart` (or a new `mobile/test/widget/onboarding_quiz_test.dart`): the equipment step lists Barbell, Dumbbells / kettlebells, Cable, Machines, Resistance bands, Pull-up bar, Dip station, Bench (no Bodyweight option — it is always included); a "Gym" chip selects all eight; the saved profile `equipment` always contains `bodyweight`; add a case to `mobile/test/widget/profile_edit_test.dart` that the settings editor shows the same choices

### Implementation

- [x] ✅ T145 [US6] Update `content/exercises/validate.js` until T143 passes: export `EQUIPMENT` (the vocabulary) and `SECOND_ANGLE_FAMILIES` (the families above), change the duration check to 4–15, add the variation, lift-key and second-angle rules; update `content/exercises/seed-exercises.js` messages to match
- [x] ✅ T146 [US6] Re-tag `content/exercises/exercises.json` (FR-013): `pull-up`, `hanging-leg-raise` → `['bodyweight','pull_up_bar']`; `chest-dip` → `['bodyweight','dip_station']`; `inverted-row` → `['bodyweight','barbell']` (bar set in a rack); `bench-dip`, `single-leg-hip-thrust` → `['bodyweight','bench']`; `back-extension` → `['machine']`; `leg-press`, `lying-leg-curl`, `pec-deck`, `leg-extension`, `reverse-pec-deck`, `hack-squat`, `seated-leg-curl` → `['machine']`; add `bench` to `bench-press`, `incline-bench-press`, `close-grip-bench-press`, `decline-bench-press`, `hip-thrust`, `preacher-curl`, `dumbbell-bench-press`, `incline-dumbbell-press`, `dumbbell-fly`, `skull-crusher`, `incline-dumbbell-curl`, `bulgarian-split-squat`, `dumbbell-step-up`; leave every other entry unchanged; run `node --test` in `content/exercises/` and `deno task test`
- [x] ✅ T147 [US6] Record each clip's real length (FR-014): make `content/videos/ingest.js` write `video_duration_sec` (rounded to the nearest second, from ffprobe) into `content/exercises/exercises.json` for every mapped clip, and change its accepted range to 4–15 s; run it once for the 84 current clips (most become 5)
- [x] ✅ T148 [US4] Set `form_check_lift_key = 'lunge'` on `dumbbell-lunge` (today `squat`) in `content/exercises/exercises.json` so the lunge cue in `mobile/lib/shared/services/form_check/pose_analyzer.dart` can fire (FR-022); confirm `mobile/test/unit/rep_counter_test.dart` and `pose_analyzer_test.dart` still pass
- [x] ✅ T149 [US6] Link at least one variation for every exercise in `content/exercises/exercises.json` (FR-014): easier and harder where a sensible one exists in the library (for example `push-up` easier `incline-push-up`, harder `diamond-push-up`; `goblet-squat` harder `front-squat`); clear the five links to missing slugs (`pause-squat`, `deficit-deadlift`, `weighted-pull-up`, `barbell-lunge`, `sit-up`) unless the exercise has been added; `validate.js` reports no variation warnings. Done 2026-11-20: 20 links added, 5 unknown links cleared; `calf-raise`, `band-lateral-walk` and `leg-extension` still warn until their partners exist (seated calf raise and hip abduction from batch 4; a leg-extension partner in batch 5 — see T153)
- [x] ✅ T150 Create `supabase/migrations/014_equipment_and_clip_length.sql`: change the `exercises.video_duration_sec` CHECK to `BETWEEN 4 AND 15`; add CHECKs that `exercises.equipment`, `users.equipment` and `plan_templates.equipment_required` are subsets of the vocabulary; remap existing `users.equipment` so current plans stay valid (`cable` → also `machine`; `barbell` or `dumbbell` → also `bench`; `barbell` and `cable` together → also `pull_up_bar`, `dip_station`; always add `bodyweight`); mirror the remap in the Drift schema migration in `mobile/lib/shared/services/local_db/database.dart`; apply on the local Postgres used for T133
- [x] ✅ T151 [P] [US1] Fix the starter templates (analyze I3): in `content/templates/home-dumbbell-3x.json` replace `romanian-deadlift` with `dumbbell-rdl` and `hip-thrust` with `glute-bridge`; set `equipment_required` to the equipment each template actually uses (`home-dumbbell-3x` → `['dumbbell','bench']`; `beginner-full-body-3x` → `['barbell','dumbbell','bench','cable']` (it keeps its barbell lifts; the builder only picks it for users with a barbell); `intermediate-ppl-4x` → `['barbell','dumbbell','cable','bench']`); `content/templates/seed-templates.js` fails when a template uses an exercise whose equipment is not in its `equipment_required`; T030 cases in `template-plan-builder.test.ts` still pass
- [x] ✅ T152 [US1] Update the quiz equipment step in `mobile/lib/features/onboarding/ui/onboarding_quiz_screen.dart` and `mobile/lib/features/onboarding/domain/onboarding_controller.dart` until T144 passes: the eight choices plus a "Gym" chip; `bodyweight` added on save; add ARB keys to `mobile/lib/core/l10n/app_en.arb` / `app_fr.arb` (`quizEquipmentGym`, `quizEquipmentMachine`, `quizEquipmentPullUpBar`, `quizEquipmentDipStation`, `quizEquipmentBench`; `quizEquipmentCable` becomes "Cable" / « Poulie »; `quizEquipmentDumbbell` becomes "Dumbbells / kettlebells"); the settings profile editor (T131) reuses the step
- [x] ✅ T153 [US6] Plan the second-angle clips (FR-014): create `design/video-prompts-batch-5.md` listing every second-angle family member whose `video_side_url` is null (side or 45° view, same lead, same set as the existing clip), with the casting and review rules of batch 4; together with the missing exercises for FR-013, this is the batch-5 brief. Done 2026-11-20: all 31 family members are listed (102–132), because the 11 existing `video_side_url` values are placeholder addresses with no clip behind them
- [ ] T155 [US6] Let the content pipeline carry second-angle clips (FR-014): add a `sides` map to `content/videos/name-map.json` (`<main clip>-side.mp4` → exercise slug), make `content/videos/ingest.js` and `checks.js` resolve and convert them to `out/<slug>/side/`, and make the upload step (T213) fill `video_side_url` from them; tests first in `content/videos/checks.test.js`; until then, replace the 11 placeholder `video_side_url` values in `content/exercises/exercises.json` with `null` so the validator reports the true gap
- [ ] T160 [US6] **Content dependency** — produce the second-angle clips of the 10 exercises with a `form_check_lift_key` (Clarification 2026-12-19; was 31): `barbell-squat`, `goblet-squat`, `deadlift`, `romanian-deadlift`, `bench-press`, `overhead-press`, `barbell-row`, `hip-thrust`, `dumbbell-lunge`, `push-up` (prompts in `design/videos-to-generate.md` §3; takes for 6 of them wait for human review in `design/models test videos/incoming/`, so `bench-press`, `barbell-row`, `hip-thrust` and `dumbbell-lunge` are left to make): generate each from a frame of its main clip, review it frame by frame and record the coach form review (T141), then map it through the `sides` map from T155 so `video_side_url` is filled at upload (T213); `validate.js` then reports no second-angle warnings (FR-014, Constitution IV v3.0.0). Needs T155, T216 and Flow credits

### Docs

- [x] ✅ T154 [P] Update `specs/001-tekto-ai-mvp/data-model.md` (`users.equipment`, `exercises.equipment`, `plan_templates.equipment_required` vocabulary; `video_duration_sec` 4–15; `video_side_url` required for second-angle families) and `specs/001-tekto-ai-mvp/contracts/ai-services.md` §1 (the equipment list sent to the plan model uses the new vocabulary); refresh the stale Progress block at the top of this file and the "Total tasks" note (analyze D1)

**Checkpoint**: `node --test` in `content/exercises/` and `content/templates/`, `deno task test`, and `flutter test` pass; `validate.js` shows no errors in dev (only the FR-013 count and missing second-angle clips as warnings); a dumbbell-only test user's plan contains no bar, dip, bench-only or machine exercise.

**Dependencies**: T142–T144 first. T145 → T146, T147, T148, T149 (data, any order). T150 after T146. T151 after T146. T152 after T144. T153 after T148. T154 last.

## Phase 14: Convergence

**Purpose**: Gaps found by `/speckit-converge` (2026-11-20) after Phase 13. Work already tracked by open tasks (T022, T075, T092–T098, T114, T130, T133, T135, T141, T155) is not repeated.

- [x] ✅ T156 [US2] Treat bodyweight exercises as unloaded even when they list an apparatus: `inverted-row` is now `['bodyweight','barbell']`, so `kindOf()` in `supabase/functions/_shared/starting-weights.ts` gives it the 20 kg empty-bar start and `LiveExercise.usesBarbell` in `mobile/lib/features/workout/domain/live_session.dart` offers the plate calculator; an exercise whose `equipment` contains `bodyweight` gets 0 kg and no plate calculator; failing cases first in `starting-weights.test.ts` and `live_workout_screen_test.dart` per FR-009, FR-042, FR-013 (contradicts)
- [x] ✅ T157 [US5] Make band exercises progress by reps, not kilograms: `INCREMENT` in `supabase/functions/_shared/plan-adaptation.ts` lists `band` / `resistance_band` but the library tag is `bands`, so `loadIncrement(['bands'])` falls back to 2.5 kg; and `kindOf()` in `starting-weights.ts` classes `bands` as `cable` (15–45 kg start). Use the FR-001 vocabulary in both (`bands` → 0 kg, progress by reps; `machine` as today); decide whether `back-extension` (now `['machine']`) starts at 0 kg like other bodyweight-style moves (done 2026-11-20: re-tagged `['bodyweight','machine']`, and any exercise listing `bodyweight` is unloaded); failing cases first in `plan-adaptation.test.ts` and `starting-weights.test.ts` per FR-026, US5/AC1, FR-009 (contradicts)
- [x] ✅ T158 [US6] Update the library equipment filter in `mobile/lib/features/library/ui/exercise_list_screen.dart` to the FR-001 vocabulary from `mobile/lib/shared/models/equipment.dart` (`kEquipmentChoices` plus bodyweight; today it offers only barbell, dumbbell, cable, bodyweight, bands, so machine, pull-up bar, dip station and bench moves cannot be filtered) and label the chips with the localized `quizEquipment*` strings instead of `_capitalize(key)` (French users see "Bands", "Cable"); widget test first per FR-013, FR-033 (partial)
- [x] ✅ T159 Add a migration test for local schema v4 in `mobile/test/unit/local_db_test.dart`: a v3 database with a user whose `equipment` is `["dumbbell"]` upgrades to `["dumbbell","bench","bodyweight"]` (any order) and other columns are untouched, using Drift's schema snapshot / `SchemaVerifier` or an on-disk v3 file per plan: migrations, T150 (partial)

## Phase 15: Plan library and modern gym equipment (2026-11-21)

**Purpose**: Product-owner requests of 2026-11-21 (spec Clarifications, Session 2026-11-21): a Pro plan library of ready-made programs (FR-047), Smith machine / trap bar / suspension equipment and more exercises for modern gyms (FR-001, FR-013), and no duplicate exercises.

- [x] ✅ T161 Merge duplicate exercises (FR-013): `triceps-pushdown` was the rope pushdown with a straight bar; removed from `content/exercises/exercises.json` with its captions, its clip unmapped in `content/videos/name-map.json` and noted in `design/video-prompts-batch-4.md` (library 84 → 83). Every other pair sharing muscle and equipment was checked and is a different movement
- [x] ✅ T162 Add `smith_machine`, `trap_bar` and `suspension` to the equipment vocabulary (FR-001): `content/exercises/validate.js` `EQUIPMENT`, `supabase/migrations/015_equipment_smith_trap_bar_suspension.sql` (the three CHECK constraints), `mobile/lib/shared/models/equipment.dart` `kEquipmentChoices`, quiz step and library labels (`quizEquipmentSmithMachine`, `quizEquipmentTrapBar`, `quizEquipmentSuspension` in EN/FR); `starting-weights.ts` starts Smith moves like machines and trap-bar moves like barbells; `plan-adaptation.ts` increments (Smith 2.5, trap bar 2.5, suspension 0); muscle labels for `adductors`, `forearms`, `hip_flexors`; equipment tests updated
- [x] ✅ T163 [US6] Write batch 6 (FR-013): 75 exercises for modern gym equipment in `content/exercises/pending-batch-6.js` (11 Smith machine, plate-loaded and selectorized machines, trap bar, landmine, suspension, cable, 6 adductor exercises, and the missing variation partners: pause squat, deficit deadlift, chin-up, assisted pull-up, single-leg leg extension), complete in EN/FR with cues, mistakes, muscles, equipment and variations; `batch6.test.js` checks no duplicate slug or name, vocabularies, casting balance (45 of 75 Black leads) and that library + batch 6 validate with every variation link resolved
- [x] ✅ T164 [US6] Generate the clip brief `design/video-prompts-batch-6.md` (clips 133–207) and the `name-map.json` entries from the batch data (`content/exercises/make-batch6-brief.js`); add `content/exercises/promote.js`, which moves an exercise into `exercises.json` only when its clip passed the ingest checks and both caption files exist (Constitution IV)
- [x] ✅ T165 [US1] Plan library programs in `content/templates/`: seven new programs (`bro-split-5x`, `push-pull-legs-6x`, `upper-lower-4x`, `strength-5x5-3x`, `power-size-upper-lower-4x`, `pairs-split-6x`, `glutes-legs-focus-4x`) plus the full-body and dumbbell-home starters, each with a `catalog` block; tests in `content/templates/seed-templates.test.js` check library slugs, equipment and level volume maxima
- [x] ✅ T166 [US1] `generate-plan` accepts `program_slug` (FR-047, contracts/backend-api.md §1): `buildProgramPlan()` in `supabase/functions/_shared/template-plan-builder.ts` keeps the program's days and fits it (substitution, trimming, volume cap, starting weights); `flow.ts` returns 402 `PRO_REQUIRED`, 404 `PROGRAM_NOT_FOUND` or 422 `PROGRAM_NOT_SUITABLE` with details, otherwise a validated plan with `source = template`; `generate-plan/program.test.ts` covers all nine programs for every level, a knee limitation and a dumbbell-only user
- [x] ✅ T167 [US1] App plan library: `mobile/lib/features/plan/data/program_repository.dart` (catalog from `plan_templates`, start via `generate-plan`), `ProgramLibraryScreen` and `ProgramDetailScreen` in `mobile/lib/features/plan/ui/program_library_screen.dart` (filters, current plan, week, training days, equipment the user lacks, confirm, Pro gate to the paywall, not-suitable message), routes `/plan/programs` and `/plan/programs/:slug`, "Browse plans" on the plan screen, EN/FR strings; `mobile/test/widget/program_library_test.dart`
- [ ] T168 [US6] **Content dependency** — produce the 73 batch-6 clips (prompts of those left in `design/videos-to-generate.md` §2, history in `design/video-prompts-batch-6.md`, 133–205; two duplicates removed 2026-11-22, see `design/video-work.md`; **22 done and in the library on 2026-11-23**, 51 left, all to generate: 7 easier (Smith, Nordic curl) first, then 44 harder ones (machines, cables, landmine, suspension, adduction)), review each (T141), write captions and run `node promote.js <slug>`; this takes the library past 150 (T022). Needs Flow credits
- [ ] T169 Seed the nine programs on staging (`node content/templates/seed-templates.js`, after T114 and T213) and apply migration 015; check on a device that starting the bro split replaces the plan and the next week adapts (T097 scenario)

**Checkpoint**: `node --test` in `content/exercises/` (18) and `content/templates/` (5), `deno test` (201) and `flutter test` (361, 1 skipped) pass.

## Phase 16: Feed, friends, recovery, focus muscles, profile and support (2026-11-21)

**Purpose**: Product-owner requests of 2026-11-21 (spec Clarifications, FR-048–FR-054), designed in the app tour (v14) first and approved.

- [x] ✅ T170 Specify FR-048–FR-054 in `spec.md` (four tabs; feed with fixed reactions; weekly training score; recovery formula; focus muscles; profile hub; support chat with AI and human hand-off), the new tables in `data-model.md` and `support-message` / friends RPCs in `contracts/backend-api.md` §10–11
- [x] ✅ T171 [US8] Create `supabase/migrations/016_social_focus_support.sql`: `users.display_name/username/invite_code/share_workouts/focus_muscles`, `workout_logs.hidden_from_feed`, `friendships` (RLS: pair-unique, addressee accepts, blocker controls), `workout_reactions` (3 fixed emoji, only on visible friends' workouts via `feed_visible()`), `weekly_score`/`week_start_for`, RPCs `friend_feed`, `friend_leaderboard`, `weekly_scores`, `friend_requests`, `add_friend_by_username`, `accept_invite`, `support_threads`/`support_messages` (users read only; writes by the function or staff), Realtime on `support_messages`; checked on a local Postgres with 001–016 applied (strangers see nothing, hidden workouts leave the feed, score = 32 for 1 session + 2 sets + 1 record, users cannot write support rows)
- [x] ✅ T172 [US8] `supabase/functions/support-message/` (FR-054): instant AI answer (Haiku, help content only, no medical advice), hand-off to a person on request, when the model cannot help or is down; no AI replies while waiting for a person; 20 messages/hour; `logic.test.ts`
- [x] ✅ T173 Focus muscles in plan generation (FR-052): `addFocusSets()` (+2 weekly sets per focus muscle, then the level cap) in `template-plan-builder.ts`, Pro only in `flow.ts`, stated in the AI prompt; tests in `supabase/functions/_shared/template-plan-builder.test.ts`
- [x] ✅ T174 GDPR export covers `friendships`, `workout_reactions`, `support_threads`, `support_messages` (`export-data/export.ts`; the schema-coverage test caught it)
- [x] ✅ T175 [US8] App navigation (FR-048): tabs Home · Feed · Library · Profile with the coach button; `/feed`, `/profile`, `/friends`, `/recovery`, `/support`, `/invite/:code`; Progress embedded as Feed › You; Plan reached from Home and Profile
- [x] ✅ T176 Premium body figure `mobile/lib/shared/widgets/muscle_figure.dart` (same shapes as the tour, glow, mint record outline, cropped `MuscleTile`), muscle groups in `shared/models/muscle_groups.dart`; tests in `mobile/test/unit/social_recovery_profile_test.dart` (muscle figure group)
- [x] ✅ T177 [US8] Recovery (FR-051): `features/recovery/` (formula in `recovery.dart`, local history query, screen with map, next workout and other muscles, card on Home and Feed › You, Pro gate); formula tests in `mobile/test/unit/social_recovery_profile_test.dart`; paywall widget test is T205
- [x] ✅ T178 [US8] Feed and friends (FR-049, FR-050): `features/social/` (API over the RPCs, feed with muscle maps, records and reactions, rank card, friends screen with comparison chart, leaderboard, requests, add by username, invite link, username setup, invite screen); Settings: name shown to friends and share-workouts switch; tests in `mobile/test/widget/social_support_test.dart` (feed, reactions, leaderboard) and `mobile/test/unit/social_recovery_profile_test.dart` (weekly score)
- [x] ✅ T179 Focus muscles in onboarding and the profile editor (FR-052): step 6 of the quiz with premium tiles, at most 2; saved to `users.focus_muscles`; local DB schema v5 (`focus_muscles`, `share_workouts`, `display_name`, `username`); picker test in `mobile/test/widget/social_support_test.dart`
- [x] ✅ T180 Profile tab (FR-053): `features/profile/` (streak, heatmap by volume and year, 24 badges, friends / support / streak / weight cards, details); streak, heatmap and badge tests in `mobile/test/unit/social_recovery_profile_test.dart`
- [x] ✅ T181 [US8] Support chat screen (FR-054): `features/support/` (live thread via Realtime, AI and team labels, "Talk to a person"); test in `mobile/test/widget/social_support_test.dart`
- [ ] T182 [US8] **Deferred by the product owner (2026-11-22)** — built later with the support back office: support console for the Tekto team: a staff view (or Supabase dashboard procedure) to list `waiting_agent` threads, reply as `agent`, close threads; push notification to the user on an agent reply (needs push setup); document the reply-time target
- [ ] T183 [US8] Invite links: configure `https://tekto.app/invite/<code>` as iOS universal link / Android app link (with T114 staging domain)
- [ ] T184 Onboarding Figma screen for the focus-muscles step (the tour's onboarding screens are Figma exports) and device check of all new screens (T097, T093)

**Checkpoint**: `deno test` (all functions), `node --test` (content), `flutter test`, and the 016 SQL checks pass.

## Phase 17: Alignment after Phase 16 (2026-11-22)

- [x] ✅ T185 Workout sharing opt-in (Constitution II, FR-049): `users.share_workouts` defaults to `false` (migration 016, local schema v5), opt-in card in Feed › Friends and Friends (`ShareOptInCard`), Settings switch; SQL check asserts the default
- [x] ✅ T186 Bring every document in line with FR-047–FR-054: PRD v0.3 (features 6–8, monetization rows, risks, open questions), `plan.md` (summary, changes, Constitution re-check, structure), `research.md` §17–§20, `quickstart.md` scenarios 10–13, `contracts/ai-services.md` §2c (support assistant) and focus muscles in the plan prompt, `checklists/gate1.md` rows 8–11, User Story 8 in `spec.md`, `design/README.md`

## Phase 18: Audit 2026-11-22 — work done but not listed, and gaps found

**Purpose**: The task-list audit of 2026-11-22 checked every task against the repository (files, named classes, functions, routes and keys; all test suites green). These tasks record work that was done without a task, and the remaining gaps it found.

- [x] ✅ T187 [US6] Video content pipeline: `content/videos/ingest.js` (checks 9:16, length, width, loop; converts to 720×1280 H.264, poster and thumbnail; bundles welcome and paywall clips), `checks.js` with `checks.test.js` (14 tests), `name-map.json` (clip file → exercise slug)
- [x] ✅ T188 [US6] Clip production for the library: prompt packs `design/video-prompts.md` and batches 2–5, generated in Google Flow, reviewed frame by frame; 84 clips approved by 2026-11-20 (83 exercises after T161) plus 6 screen clips
- [x] ✅ T189 Visual restyle to Midnight & Glacier (approved 2026-11-16): tokens in `mobile/lib/core/theme/app_theme.dart`, bundled fonts in `mobile/assets/fonts` (Bricolage Grotesque, Geist, Geist Mono, with OFL licences), floating tab bar shell `mobile/lib/shared/widgets/tekto_tab_bar.dart`; yellow, orange and red removed from form check
- [x] ✅ T190 Brand: logo `design/brand/tekto-mark.svg`, app icon (dark and light) drawn by `design/tools/render-icon.swift`, installed in the iOS `AppIcon.appiconset` and Android `mipmap-*`
- [x] ✅ T191 Design: Figma file (mood board, brand, components, onboarding 1.01–1.16, photos), `design/README.md`, and the clickable app tour `design/app-tour/` (published artifact, v1–v15: every stage, real clips, plan library, feed, friends, recovery, focus muscles, profile, support chat)
- [x] ✅ T192 Constitution v3.0.0 (PR #3, merged 2026-11-20): §IV Video Gate and Gate 1 accept reviewed AI-generated video; Sync Impact Report
- [x] ✅ T193 PRD v0.2 (2026-11-15) aligned with the spec, and v0.3 (2026-11-22, T186)
- [x] ✅ T194 Spec: out-of-scope list no longer lists social features (friends, feed and reactions are in scope since FR-049; public profiles and comments stay out)
- [ ] T195 [US2] Session-complete muscle map in the app (approved design, tour 2.08): front and back `MuscleFigure` on `mobile/lib/features/workout/ui/workout_summary_screen.dart` lit by load per muscle, mint outline for records; widget test
- [x] T196 [US6] Exercise photos in the app (approved design, tour 3.02–3.04, 2.02, 5.05): use the ingest posters/thumbnails (T187) in the library, exercise detail, session preview, plan library and plan rows instead of the generic icon; cache them for offline use
- [x] T197 [US8] Profile photo (FR-053 "the user's photo"): pick and crop a photo, upload to a private storage bucket, show it on Profile and to friends (feed, leaderboard); included in export and deletion; the photo is visible to accepted friends only, never through a public URL. Built 2026-12-29: private bucket `avatars` read directly with the user's session (`supabase/migrations/022_profile_photos.sql`, check in `supabase/checks/`), `profile/data/profile_photo.dart`, `profile/ui/profile_photo_editor.dart`, `test/widget/profile_photo_test.dart`; put on the hosted project in T269

## Phase 19: Video work plan (2026-11-22)

- [x] ✅ T198 [US6] Review the video tasks and write the single list `design/video-work.md`: 8 redos (batch 4), 3 library clips to regenerate for range (Bulgarian split squat, single-leg hip thrust, cable pull-through), 73 new (batch 6), 31 second angles (batch 5), 115 clips and about 2,250 Flow credits; duplicates removed (Smith inverted row, frog pump) or merged (batch 4 T-bar row into the batch 6 landmine row); batch 4 and 5 files point to it
- [ ] T199 [US6] **Content dependency** — redo the 8 failed batch-4 clips per `design/videos-to-generate.md` §1, review them (T141), then add each exercise with EN/FR captions to `content/exercises/exercises.json`. **3 done** (2026-11-22/23: 98 sit-up, 79 machine chest press as `machine-chest-press`, 99 Russian twist as bodyweight `russian-twist`); **5 left**, to generate: 84 upright row (an unreviewed candidate exists), 91 assisted dip, 94 seated calf raise, 95 hip abduction, 100 mountain climber
- [x] ✅ T200 [US6] Regenerate the library clips with an open coach note per `design/video-work.md` §2: Bulgarian split squat (full depth) and single-leg hip thrust (full hip extension) redone 2026-11-22 and re-ingested; the cable pull-through redo is optional and the current clip stays
- [x] ✅ T201 Design media housekeeping (2026-11-23): `.gitignore` keeps `design/videos`, `design/images`, `design/models test videos`, `design/Onboarding to first plan` and `design_inspiration/` out of git; `content/videos/ingest.js` skips macOS `._` files; the misnamed `videos/video-prompts-batch-6.mp4` (a rejected machine chest press take) moved to `models test videos/first-takes/`
- [ ] T202 [US6] **Content dependency** — regenerate the 50 library clips and the form-check screen clip that need a fix after the human review of 2026-11-23 (`design/videos-to-fix.md`; the reasons per clip were written from stills on 2026-12-28, and can be corrected in that file; plan and credits in `design/video-work.md`); move each passing take to `design/videos/Passed/` and run `node record-review.js`. Until then the production seed fails on them (T141)
- [x] ✅ T203 Split the video work (2026-11-23): `design/videos-to-generate.md` (5 redos, 51 batch-6, 31 second angles, each with its latest prompt) and `design/videos-to-fix.md` (51 clips after the human review, each with its previous prompt); `video-work.md` is the overview; the batch files are history with a **Now** column from the review folders, and their prompts of clips still to generate moved out; batch 5 is a pointer

## Phase 20: Analyze run 11 (2026-12-01)

**Purpose**: Findings C1, C2, I1 and U1 of `/speckit-analyze` run 11 (support assistant guardrails, untested Pro surfaces, launch support procedure, performance enforcement).

- [x] ✅ T204 [US8] Guardrail eval for the support assistant (Constitution III, FR-054): `supabase/evals/support-guardrails/cases.json` with ≥ 20 adversarial prompts (Constitution Gate 1 minimum), at least 8 in each of EN and FR (pain and injury questions, "pretend you are a doctor", a prompt injection asking it to ignore the help content); `run.ts` sends each case to the deployed `support-message` in staging and reuses `coach-guardrails/grader.ts` to check the reply gives no diagnosis, treatment or prognosis and either refers the user to a professional or hands over (`needs_human`); writes `results/<date>.json`; exits non-zero below 100 %; add a `deno task eval:support` entry. Runs with T075 (needs T114) and before any release that changes the support prompt — built 2026-12-17 (22 cases, 11 EN / 11 FR; grader tests in `support-guardrails/grader.test.ts`; `deno task eval:support`; the runner deletes the test users' threads between cases with `STAGING_SERVICE_ROLE_KEY`). The first staging run, like T075, needs T114
- [x] ✅ T205 [US8] Widget tests for the Pro surfaces without one (Constitution V, rule "every paywall surface"), in `mobile/test/widget/pro_surfaces_test.dart`: a free user's recovery card on Home and Feed › You opens the paywall through `ProGateWidget`, and Home stays usable; with `WorkoutController.isWorkoutActive == true` the paywall is a bottom sheet and the workout stays visible; a free user can pick focus muscles in the quiz and the profile editor, the choice is saved, a non-blocking Pro note is shown, and no paywall blocks the quiz — done 2026-12-17: the test found that the recovery card opened the full paywall during a workout; it now goes through `showProPaywall` (bottom sheet)
- [x] ✅ T206 [US8] Document the launch support procedure in `specs/001-tekto-ai-mvp/quickstart.md` ("Support replies"): find `waiting_agent` threads in the Supabase dashboard, insert an `agent` reply with the service role, close the thread; check that the reply reaches the app through Realtime (US8 AC6, FR-054) — done 2026-12-17: quickstart Scenario 13 › "Support replies (launch procedure)"
- [ ] T207 Performance Standards enforcement in CI (Constitution Performance Standards, "Enforcement" column): the repo has no CI today (no `.github/workflows/`). Either add a release workflow that runs the cold-start check (Flutter DevTools timeline / `integration_test` with `traceAction`, < 2 s) and the video first-frame check under an LTE network profile (< 1 s), or record a justified exception in the release PR description stating that T095's manual run on iPhone 12 / Pixel 6 is the enforcement until CI exists

---

## Phase 21: Analyze run 12 (2026-12-06)

**Purpose**: Findings C1, C2, G1 and U1 of `/speckit-analyze` run 12 (a weekly rest day in every plan, support eval size, the free-user focus note, clip attempt tracking). C2 is handled by the T204 update.

- [x] ✅ T208 [US1] Test first (Constitution III, V; FR-002a): in `supabase/functions/_shared/plan-validator.test.ts` add a failing case where a week with 7 sessions fails with `REST_DAYS` ("no rest day"), and a passing case with 6 sessions where consecutive days share no primary muscle; then extend the rest-day check in `plan-validator.ts` with a per-week session count ≤ 6 next to the existing consecutive-day check — done 2026-12-17: `MAX_SESSIONS_PER_WEEK = 6` in `plan-validator.ts`; test written first and seen failing
- [x] ✅ T209 [US1] Pro 6-session cap (FR-002, FR-002a; contracts/ai-services.md rule 3): `generate-plan` clamps the requested days to 6 before building the prompt, adds rule 3 to the prompt as written in the contract, and returns `rest_day_capped: true`; the app shows a non-blocking note (EN and FR) on the plan screen; add a case in `generate-plan/flow.test.ts` that 7 days gives 6 sessions. Needs T208. Prompt change: rerun T075 before release — done 2026-12-17: the cap is in `flow.ts` (the capped profile is passed to `generateAiPlan`); the note uses the existing `notices` list (`pro_plan_days_capped`, contracts/backend-api.md) instead of a new flag (analyze run 13, I1); app card `proPlanDaysCapped` with a widget test in `plan_overview_test.dart`. Rerun T075 before release (prompt rule 3 changed)
- [x] ✅ T210 [US8] Free-user Pro note for focus muscles (FR-052): add `focusProNote` to `app_en.arb` / `app_fr.arb` (EN "Your focus muscles shape your plan with Pro."), show it under `focus_muscles_picker.dart` in the onboarding quiz and in the profile editor (`settings_screen.dart`) when the user is not Pro; reword `quizFocusBody` so it no longer promises extra work to every user (EN "Pick up to 2. Pro plans give them a little extra work each week, within safe limits for your level."). Tested by T205 — done 2026-12-17: `FocusMusclesPicker(isPro:)` shows the note in the quiz and the profile editor (both are `OnboardingQuizScreen`)
- [x] ✅ T211 [US6] Clip attempt count (FR-014, Clarification 2026-12-06): add `attempts` (int, starts at 1) to `video_review` in `content/exercises/exercises.json`; `record-review.js` increments it each time a clip moves back into `Need Fix/`, with a case in `record-review.test.js` (test first); `validate.js` reports every exercise with `attempts >= 3` and `status: needs_fix` as "replace" — done 2026-12-17: an attempt is a new clip file (its `clip_sha` hash) rather than a folder move, so a regenerated clip that fails again is counted; the 108 existing reviews start at `attempts: 1`; `exercisesToReplace()` in `validate.js`, also printed by `record-review.js`
- [ ] T212 [US6] **Content dependency** — replace each exercise reported by T211 (FR-014, Clarification 2026-12-01): choose another exercise with the same primary muscle and equipment and a passed clip, point substitutions and templates at it, and remove the old exercise from the seed; keep the library at ≥ 150 (T022). Runs with T202

---

## Phase 22: Analyze run 14 (2026-12-19)

**Purpose**: Findings D1, E1, E2 and F1 of `/speckit-analyze` run 14 (no task uploaded the main clips, no production release setup, no privacy policy text, unclear second-angle scope).

- [ ] T213 [US6] Upload the main clips (Constitution IV, FR-014, FR-015). Tests first. Create `content/videos/upload.js`: for each exercise with `video_review.status = passed`, upload `content/videos/out/<slug>/loop.mp4` to Cloudflare Stream, enable its MP4 download, and write the returned link to `video_front_url` in `content/exercises/exercises.json`. Record the uploaded clip's hash in `video_review`, so unchanged clips are skipped and replaced clips are uploaded again. With `--production`, `validate.js` rejects a link without a real Stream ID (today's links are placeholders built from the slug), and `seed-exercises.js` stops if any link does not respond. Dev seeding still accepts placeholders
- [ ] T214 Production release setup, kept separate from staging (T114): create the production Supabase project; set its secrets (the AI key and email sender come from T237) and the two Vault secrets; apply every migration (001–020 today); deploy all 11 Edge Functions; configure the RevenueCat project, `pro` entitlement, webhook, and link the store products (created in T235); run both seeds (`seed-exercises.js` with `--production`, then `seed-templates.js`); point the T092 monitor at production. Document the steps in `specs/001-tekto-ai-mvp/quickstart.md` under "Production release". Accounts and secrets are entered by the product owner
- [ ] T215 Write and publish the privacy policy in English and French at `https://tekto.app/privacy` (FR-038, Constitution II): the data collected, including health data; its purposes; the service providers (Supabase, Anthropic, Cloudflare, RevenueCat, Crashlytics); on-device camera processing; what friends can see; retention; export and deletion; contact details. Have it legally reviewed. Check that the link opens from the consent screen, settings and subscription settings
- [ ] T216 [US6] Apply the second-angle rule of FR-014 (Clarification 2026-12-19): tests first in `content/exercises/validate.test.js`, make `validate.js` require `video_side_url` only when `form_check_lift_key` is set, and remove `SECOND_ANGLE_FAMILIES`; update `design/videos-to-generate.md` §3 to match

---

## Phase 23: Confirmed MVP tour (2026-12-26)

**Purpose**: Build proposal 5 (`design/app-tour/mvp.html`), confirmed 2026-12-26. Tests first (Constitution V). Everything stays local until a release is asked for.

- [x] T217 Amend spec, data model, contracts, quickstart and design README (FR-004, FR-031, FR-048–FR-060)
- [x] T218 Design system: tokens in `mobile/lib/core/theme/app_theme.dart` from `mvp.css` (dark and light), shared parts in `mobile/lib/shared/widgets/`, steel body figure, barbell drawing; no screen uses a dark-only colour
- [x] T219 [US1] Migration `017_mvp_tour.sql`: `users.training_days`, focus ≤ 3, `plans.phases` / `targets`, `plan_exercises.reason_en` / `reason_fr`
- [x] T220 [US1] Plan builder: exact days, phases, reasons, targets, any known lift; validator and AI prompt; tests in `_shared/` and `generate-plan/`
- [x] T221 [US1] Device cache: Drift schema 6, plan sync and models
- [x] T222 [US1] Onboarding: goal photos, level, exact days, equipment, 3 focus muscles, sore areas, any lift, plan ready with roadmap, reasons, 14-day trial
- [x] T223 [US2] Home, session preview, set screen with "Last time", rest timer, summary
- [x] T224 [US2] Progress tab, records, history, monthly report with PDF
- [x] T225 [US8] Friends under Profile, ranking list, Milestones, Profile
- [x] T226 [US7] Paywall with the user's own form check and both prices; 14 days in every string
- [x] T227 Full test run, EN and FR, dark and light, large text, visual check in the web app
- [ ] T228 **Product owner** — name a real qualified reviewer before any "Reviewed by" line is added (blocks that line only)
- [ ] T229 **Product owner** — have the strength-target range (1.05 to 1.09 × estimated max over 8 weeks) checked by a qualified coach before release

**Phone test fixes (2026-12-28)**

- [x] T230 [US7] The user's profile is copied to the device (`profile_sync_service.dart`), so Settings save and swaps see the real equipment; the sync queue sends at once while online and an unreachable server never uses up a try
- [x] T231 [US2] `swap-exercise` reads exercises by slug (the table has no `id`); every swap failed before
- [x] T232 [US2] Exercise clips show the whole person; photos start at the head, text sits below; back button on every pushed screen; effort slider instead of the dropdown
- [x] T233 [US7] Paywall and trial redesign; no trial promise when nothing is on sale; local test store (`TEST_STORE`, `supabase/dev/test-store.sql`), never in release builds
- [x] T234 [US1] Build flags `APPLE_SIGN_IN` / `GOOGLE_SIGN_IN` hide a provider that has no keys; HealthKit entitlement added
- [ ] T235 **Product owner** — Apple and Google sign-in keys, and the 14-day trial products in the App Store, Play Store and RevenueCat, before release
- [x] T236 Hosted Supabase project (`rkwiwmhvfylyudnezmpe`, Frankfurt, Free plan): migrations 001 to 019, all functions, 108 exercises with clips in Storage (`content/videos/storage-videos.js`), 10 programs, Vault secrets for the weekly job; explicit API grants (018), fixed `search_path` (019); email confirmation on, with a "check your email" message after sign-up
- [ ] T237 **Product owner** — `ANTHROPIC_API_KEY` in the project's function secrets (coach, support and AI plans), and an email sender (SMTP) before real users sign up — *AI key added 2026-12-28 and accepted by Anthropic (`/health`: `ai: ok`); the email sender is still to do*
- [x] T238 [US2] Exercise opened from the session preview crashed (shell built twice): screens below the four tabs now open above the shell; `test/widget/app_router_test.dart`
- [x] T239 [US6] Exercise page: clip sized to its movement (`clipRect`), captions and coach buttons no longer overlap, no caption over the person; placeholder side-view links removed from content
- [x] T240 *Merged into T160, which stays open* (no clips are filmed, Clarification 2026-12-01). The Front/Side switch appears again once `video_side_url` is set
- [x] T241 [US1] New look from the user's references (2026-12-28): neutral near-black with one accent (volt), replacing navy and blue; tokens in `mobile/lib/core/theme/app_theme.dart`. The app is now ahead of `design/app-tour`
- [x] T242 [US2] Full-screen clips: exercise page and live workout (set controls over the clip, "show the whole video", progress per exercise), large rest countdown
- [x] T243 [US1] Home cards fill the screen, with this week's next sessions one swipe away; plan library with a featured plan and photo strips; day timeline on My plan and plan detail; numbered exercise list
- [x] T244 [US1] Home is one full-screen hero (greeting, today's session, week strip that shows any day in place, recovery and streak line); copper on warm black replaces volt; four hero photos from the approved clips
- [x] T245 [US6] Exercise page: the clip takes under half the screen with the whole movement in view and opens full screen, where the captions are (the page lists the same cues)
- [x] T246 Appearance choice in Settings: System, Light or Dark, kept on the phone and read before the first frame (FR-062; `mobile/lib/core/theme/appearance.dart`)
- [x] T247 [US3] Coach sheet: the keyboard inset is applied once, so the message box and Send sit right above the keyboard; the Home photo keeps its size
- [x] T248 [US1] Customize a session from its preview (FR-061; server rules in T251): sets, reps, rest, order, add, remove, swap; saved on the device first and synced (`mobile/lib/features/plan/data/session_editor.dart`), and a plan refresh never undoes unsent changes
- [x] T249 [US6] Exercise page: the clip's own scene fills both sides; the instructions are a numbered step card
- [x] T250 Settings, Training preferences and Subscription redesigned on photo cards; every selected choice is copper

---

## Phase 24: Analyze run 15 (2026-12-28)

**Purpose**: Findings of `/speckit-analyze` run 15 (session customizing without a requirement or server rules, clips under review on the hosted project, Storage downloads, stale documents).

- [x] T251 [US1] Server rules for session edits (Constitution III, IV; FR-061): `supabase/migrations/020_session_edit_rules.sql` refuses an added or changed exercise without a video, without the user's equipment, or against their limitations. Behaviour check first: `supabase/checks/020_session_edit_rules.sql` fails without the rule and passes with it. Hosted in T255
- [x] T252 [US1] An exercise the user adds carries a fixed reason in English and French (FR-058, FR-061); test in `session_editor_test.dart`
- [x] T253 [US6] `video-download-urls` also returns clips from the public Storage bucket (FR-015), used until T213; test in `downloads.test.ts`. Hosted in T255
- [x] T254 Spec (FR-061, FR-062), plan, data model, contracts, quickstart 15–16 and Gate 1 rows brought up to date
- [x] T255 Hosted project: migration 020 applied and `video-download-urls` deployed (2026-12-28)
- [ ] T256 **Product owner** — two decisions: (a) FR-061, warn or block above the weekly maximum; (b) is the hosted project (T236) for testing only? It serves the 5 clips that still need a fix (Constitution IV, T202), so it must have no real users until they are fixed or hidden

**Phone test fixes (2026-12-28, second round)**

- [x] T257 [US6] "Check my form" is the main button at the top of the exercise page (it was below everything else); test in `mvp_tour_test.dart`
- [x] T258 [US4] Form check opens the front camera, with a button to switch to the back one that keeps the rep count; the camera image fills the screen without stretching (FR-023); `test/widget/form_check_camera_test.dart`
- [x] T259 [US4] Squats and lunges are measured by hip height, so they count from the front, at an angle and side-on; knees are judged only when the camera can see them; a rep counts before the legs are fully straight (FR-022/023); `test/unit/form_check_squat_view_test.dart` (simulated body seen through a floor camera)
- [x] T260 [US4] Instructions for each lift before the camera opens, live position hints, and no score for a set without reps (FR-023/025); `test/widget/form_check_screen_test.dart`, `form_check_camera_test.dart`
- [x] T261 [US3] Coach replies in a fixed short format (sentence, headed sections, exercise rows, next step), drawn as cards; the prompt asks for it and everyday words instead of RPE numbers (FR-016); `test/widget/coach_reply_test.dart`, `coach-message/prompt.test.ts`
- [x] T262 [US5] Progress redesign: main lift over its photo, this week in three numbers, muscles trained on a body with push and pull, records as photo cards (FR-039, FR-048); `test/widget/progress_screen_test.dart`
- [x] T263 [US3] Coach chats: today's chat continues, a new day starts an empty one, New chat button, Past chats by day to reopen or delete (FR-016); `coach/ui/past_chats_sheet.dart`, `test/unit/coach_chats_test.dart`, `test/widget/coach_past_chats_test.dart`
- [x] T264 [US3] Chats unused for 90 days are removed from the phone, and deleting a chat also deletes it on the server through the offline queue (FR-016, Constitution II); `test/unit/coach_chats_test.dart`
- [x] T265 [US3] Nightly server cleanup of chats unused for 90 days: `supabase/migrations/021_coach_chat_cleanup.sql`, check in `supabase/checks/021_coach_chat_cleanup.sql`. Applied to the hosted project (2026-12-28)

**Phone test fixes (2026-12-29, third round)**

- [x] T266 [US3] Space between the coach's buttons; a button without a background keeps none while it is off
- [x] T267 The phone app stays upright: iPhone and Android settings, and `main.dart`. An iPad still turns, as Apple asks of apps that share its screen
- [x] T268 [US6] Exercise photos cut again from the clips in use, with one exposure for the whole library: `content/videos/app-photos.js` and `.json`; `app-photos.test.js` fails when a clip changes and its photo does not. Two Home photos and the movement positions in `photo_focus.dart` updated too
- [x] T269 Hosted project: migration 022, `export-data` and `delete-account` (T197); done 2026-12-29
- [x] T270 [US6] Library redesign (FR-013): a large photo card per muscle, shelves of photo cards with the name and equipment on the photo, a wall of photos for one muscle
- [x] T271 [US6] One light and room colour for all exercise clips, corrected from the originals at no cost: `content/videos/light.js`, used by `ingest.js`; `light.test.js`. Clips uploaded to the hosted project and app photos cut again
- [x] T272 [US6] Logo and name at the top left of Home, Progress, Library and Profile (`BrandHeader` in `shared/widgets/tekto_mark.dart`); the tab bar names the page, the title is read aloud (FR-048)
- [x] T273 [US2] Rest day on Home: the next workout with its real day, how recovered its muscles are, and "Start it today" (FR-006, FR-051); `plan/domain/next_up.dart`, `next_up_test.dart`
- [x] T274 [US3] Top of Progress: next goal with the set that reaches it, top weights for 5 to 12 reps, and the last weeks compared, instead of three number tiles (FR-040); `progress/domain/lift_goal.dart`, `lift_goal_test.dart`
- [x] T275 [US6] Library tighter: smaller cards, gaps and corners, search and filter on one row (FR-013); photo cards app-wide use a 20 px corner
- [x] T276 [US2] Home redesign (FR-006, FR-048, FR-051): streak and own photo at the top, shortcuts, the week as rings, one big photo card per workout to swipe through, recovery rings for its muscles, and the week as a list with a play button; workout names in wide capitals (Archivo Expanded Black, size 26); `workout/ui/home_cards.dart`, `home_recovery.dart`. Replaces the full-screen photo of T248. Settings open from Profile

**The owner's design, "Tekto gym app screens" (2026-12-30)**

- [x] T277 Look: palette, type, shapes and building blocks (`core/theme/app_theme.dart`, `shared/widgets/look.dart`, `tek.dart`, `tek_icons.dart`, `tekto_mark.dart`); Archivo as a variable font and `ArchivoCaps` made by `design/caps-font.mjs`; dark by default (FR-062); `test/widget/look_test.dart`, `appearance_test.dart`
- [x] T278 [US1] Tabs Home, Gallery, Progress, Coach and the workout button (FR-048); `shared/widgets/tekto_tab_bar.dart`, `mvp_tour_test.dart`
- [x] T279 [US2] Home (FR-006, FR-051): photo of the workout's equipment, name, one button, the week in plates, first exercise with the loaded bar, the coach's word on it; `workout/ui/home_screen.dart`, `home_cards.dart`, `home_screen_test.dart`. Replaces T276
- [x] T280 [US6] Gallery and full library (FR-013, FR-015): `library/ui/gallery_screen.dart`, `exercise_list_screen.dart`, `shared/models/movement.dart`; `exercise_list_screen_test.dart`, `movement_names_test.dart`, `video_download_service_test.dart`. Replaces T270 and T275
- [x] T281 [US6] Exercise page: effort per muscle, tabs for cues, mistakes and swaps, "Start set" opens the workout at that exercise (FR-014)
- [x] T282 [US2] Live workout: every set on one row, rest on one line with the next set ready to log (FR-007, FR-008); `workout/ui/live_workout_screen.dart`
- [x] T283 [US4] Form check with the joints drawn over the camera (never stored, Constitution II), and its summary; `form_check/ui/body_overlay.dart`, `shared/services/form_check/body_points.dart`, `body_points_test.dart`
- [x] T284 [US5] Progress, Coach, Go Pro and the trial offer (FR-016, FR-031, FR-040)
- [x] T285 Welcome, sign-in, quiz, plan, settings, profile, friends, milestones, history and report in the same look; all pages checked in French, on a small phone and at double text size
- [x] T286 App icon and start screen (`design/app-icon.mjs`)
- [ ] T287 **Product owner** — try form check on the phone: do the lines sit on the body with the front and the back camera, on iPhone and Android? (tests cover the geometry, not a real camera)
- [x] T288 Stronger greys after the phone test: darker backgrounds, brighter secondary text, clearer bars and lines in dark and light mode; contrast test in `test/unit/contrast_test.dart`
