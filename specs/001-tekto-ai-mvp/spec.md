# Feature Specification: Tekto — AI-First Strength Training App MVP

**Feature Branch**: `001-tekto-ai-mvp`

**Created**: 2026-11-09

**Status**: In implementation (progress in tasks.md)

**Input**: Tekto PRD v0.1 — full MVP scope

---

## Overview

Tekto is a premium, AI-first strength training app for iOS and Android. It builds a personalized training program, demonstrates every exercise through a reviewed demonstration video, provides real-time form feedback via the device camera, and answers training questions through an AI coach. The MVP ships four AI pillars: plan generation, video library, AI chat coach, and camera form check, together with full workout tracking.

---

## Clarifications

### Session 2026-11-10

- Q: When a free user is offline in the gym, can they watch the videos for today's workout? → A: No. Offline video stays Pro-only; free users keep offline logging and rest timer. Done: constitution v2.0.0 (Principle I).
- Q: How personalized should a free user's first plan be? → A: Rule-based template, no AI: selected by equipment first, then level, then goal; days per week and session length adapted by rules; must pass the plan validator.
- Q: What should the free plan do when a user picks 5–7 training days per week? → A: Cap at 4 sessions and show a non-blocking card that Pro builds 5+ day programs.
- Q: When should the weekly plan update run, especially in a week where the user skipped sessions? → A: At the end of the user's training week (Sunday 23:59 local) or as soon as the last scheduled session is logged, whichever comes first; skipped sessions are inputs.
- Q: If the AI's plan keeps failing the safety check, what should the user see? → A: Video-less exercises are auto-swapped for a validated alternative; other failures get up to 2 retries; if all fail, the user receives the rule-based template plan with a note that they can regenerate later.
- Q: Is camera form check required for the launch, or can it ship in the first update? → A: Required at launch (P1) with the 8 lifts in FR-022; part of Gate 1; more lifts and polish in v1.1.

### Session 2026-11-15 (`/speckit-analyze` against the PRD)

- Q: Must template plans pass the volume-per-muscle check? → A: Yes. The volume maximum applies to every plan; the minimum applies to AI plans only (FR-002a).
- Q: How do story priorities relate to the PRD's P0/P1? → A: P1/P2 is build order. Each story carries a separate **Launch scope** line; every story is required at launch.
- Q: Is progress tracking (history, records, e1RM, volume) in the MVP? → A: Yes (FR-039–FR-041). Body weight logging is in; progress photos are post-MVP.
- Q: What plan does a user get after starting the trial during onboarding? → A: An AI plan generated immediately, replacing the template plan (FR-004).
- Q: Does a "too hard" rating change the next session or next week? → A: Next week, at the weekly review (FR-026).
- Q: Is exercise swap Pro-only? → A: No. Swap is available to all users and makes no AI call (FR-028).
- Q: Which PRD items left out of the spec are in the MVP? → A: Plate calculator (FR-042), welcome video (FR-043), plan rationale at onboarding (FR-044), feature value video on the paywall (FR-031), Beta label on form check (FR-022). Voice questions use the phone's keyboard dictation, with no in-app speech pipeline (FR-016). Pull-up form check, progress photos, footage sharing and full program editing are post-MVP.
- Q: What does a free user who picks 1 training day get? → A: One session per week (FR-002).
- Q: Is effort logged as RPE or RIR? → A: RPE. Targets can be RPE or RIR; when a target is RIR the screen also shows its RPE equivalent (RPE = 10 − RIR) (FR-007).
- Q: Do tablets need support? → A: The phone layout must run on tablets without clipping or broken layouts; no tablet-specific layouts in the MVP.
- Q: Does "support" in FR-022 include live cues for every lift? → A: Yes — rep counting, no-rep detection and at least one lift-specific live cue per launch lift.
- Q: Can users change their onboarding answers later? → A: Yes, from settings, followed by an offer to regenerate the plan (FR-046).

### Session 2026-11-20

- Q: Can AI-generated exercise clips be the launch video library, or must every exercise have real filmed footage? → A: Generated or filmed clips both count, as long as each passes a human form review; real filming only where generation fails (FR-014). Done: constitution v3.0.0 (§IV, Gate 1; 2026-11-20). Superseded by Clarification 2026-12-01: no clips are filmed for the MVP.
- Q: How does the app know whether a user has a pull-up bar, dip station, bench or machines? → A: They are separate equipment choices in the quiz and separate equipment tags in the library (pull-up bar, dip station, bench, machines — machines separate from cable); "Gym" selects all of them (FR-001, FR-013).
- Q: Does every exercise need a side-angle video as well as the front one? → A: No. One main video per exercise from the angle that shows the form best; a second angle only for the 8 form-check lifts and their variants (FR-014). Superseded in part by Clarification 2026-12-19: variants no longer need one.
- Q: What minimum length should an exercise clip have? → A: 4–15 s, showing at least one complete rep (or one full hold for static moves); the library records the real length (FR-014).
- Q: Must every exercise link to both an easier and a harder variation? → A: At least one variation per exercise (easier or harder), both where a sensible one exists; links always point to exercises in the library (FR-014).

### Session 2026-11-21 (product owner requests)

- Q: Should Pro users be able to choose a standard program (bro split, push/pull/legs, upper/lower…) instead of the AI plan? → A: Yes. A Pro plan library offers ready-made programs; the chosen one is fitted to the user like a template plan and replaces the active plan (FR-047).
- Q: Which modern gym equipment must the library cover? → A: Add the Smith machine, trap bar and suspension straps as their own equipment choices; plate-loaded and selectorized machines stay "machines", landmine moves need only a barbell, kettlebells stay "dumbbells". The library adds exercises for each, including an adductor group (FR-001, FR-013).
- Q: Are near-identical exercises kept as separate entries? → A: No. Two entries that are the same movement with only a different handle or attachment are one exercise (the straight-bar triceps pushdown was merged into the rope pushdown) (FR-013).
- Q: How is the app organized? → A: Four tabs — Home · Feed · Library · Profile; the AI coach is a floating button on every tab; Progress moves inside Feed as its "You" view; the plan is reached from Home (FR-048).
- Q: What do friends see and do in the Feed? → A: Once the user turns sharing on (off by default, Constitution II — decided 2026-11-22), each finished workout is posted to friends automatically (the user can turn sharing off or hide a single workout) with muscle map, time, volume, sets and records; friends react with a fixed set of emoji; no comments at launch (FR-049).
- Q: What ranks friends on the leaderboard? → A: A weekly training score (sessions, completed sets and records, reset every Monday, with the change from last week) (FR-050).
- Q: Muscle recovery? → A: Recovery per muscle from logged sets, effort and time since, shown as a body map, the next workout's muscles and every other muscle with % and time to ready; Pro (FR-051).
- Q: Focus muscles? → A: Up to 2 focus muscles, chosen in onboarding (after equipment) and in training preferences, with premium muscle tiles; plans give them a little extra weekly volume within the level maximum; Pro for the effect on plans (FR-052).
- Q: Profile? → A: A Profile tab with friends, help & support, streak, measurements, a workout heatmap by volume, 24 badges and the user's details (FR-053).
- Q: Help & support? → A: An in-app chat with the Tekto support team, who reply as soon as possible; an AI assistant answers instantly and hands over to a person whenever the user asks or it cannot help (FR-054).
- Q: Free or Pro? → A: friends, leaderboard, profile, milestones and support are free; muscle recovery and focus muscles are Pro.
- Q: Does the profile have a sex field? → A: Not in the MVP; the app does not collect sex. If one is added later, it offers Female or Male only (no "Prefer not to say"), and it needs a data-model column, coverage in the GDPR export, and a new FR.

### Session 2026-12-01 (`/speckit-analyze` run 11)

- Q: Are any clips filmed for launch? → A: No (product owner, 2026-11-23): every clip is AI-generated. An exercise whose clip still fails the human form review after 3 generations is left out and replaced by another exercise for the same primary muscle and equipment, so the library still reaches 150 (FR-013, FR-014).
- Q: How do support staff reply at launch? → A: Through a documented Supabase dashboard procedure; replies reach the chat in real time. A staff console and push notifications for replies are post-MVP (T182) (FR-054).

### Session 2026-12-06 (`/speckit-analyze` run 12)

- Q: What does "rest days present" (Constitution III) mean for the plan validator? → A: Two rules: every week has at least one rest day (at most 6 sessions), and no primary muscle is trained on two consecutive days. A Pro user who chooses 7 days receives 6 sessions and a non-blocking note; free plans stay capped at 4 (FR-002, FR-002a).
- Q: What is the fallback when generation cannot show a movement correctly? → A: The exercise is replaced (Clarification 2026-12-01). Done: constitution v3.0.1 (§IV wording; 2026-12-06).
- Q: How are the 3 generation attempts counted? → A: The content pipeline records an attempt count in each exercise's video review; an exercise at 3 failed attempts is reported for replacement (FR-014, T211–T212).

### Session 2026-12-19 (`/speckit-analyze` run 14)

- Q: Which exercises need a second-angle video? → A: Only the exercises that offer the camera form check (those with a `form_check_lift_key`, 10 today). It is optional for every other exercise, including variants of the 8 lifts. Replaces the "and their variants" part of the 2026-11-20 answer (FR-014).

### Session 2026-12-26 (MVP tour, proposal 5, confirmed by the product owner)

- Q: Which design is built? → A: `design/app-tour/mvp.html` (63 screens): navy and steel surfaces, blue only for the main action, selection and progress, bronze only for achievements and weak spots, no emoji avatars and no podium.
- Q: Can users choose exact training days? → A: Yes. The quiz asks for the weekdays (1 to 6) and plans use them; when a plan cannot be built safely on those days the app uses the closest safe days and says so (FR-055).
- Q: How many focus muscles? → A: Up to 3. Replaces "up to 2" (FR-052).
- Q: Which lifts can set starting weights? → A: Any library exercise with a weight, not only squat, bench press and deadlift (FR-056).
- Q: What does the plan show about its future? → A: Its phases week by week, and an estimated one-rep-max range for the last week per known lift, labelled as an estimate (FR-057). Every exercise carries a short reason (FR-058).
- Q: Where is progress? → A: In its own tab, which replaces Feed. Friends open from Profile. Replaces the 2026-11-21 answer (FR-048).
- Q: Is there a report? → A: A monthly report for Pro users: sessions, strength, muscle balance, what changes next, saved as a PDF (FR-059).
- Q: How long is the trial? → A: 14 days. Replaces 7 days (FR-004). The store products need the same length before release (T214).
- Q: What does the paywall show first? → A: The user's own latest free form check when there is one, then both prices (FR-031).
- Q: May the app name a qualified reviewer? → A: Only once a real, qualified person has reviewed the exercises. Until then nothing is shown.
- Q: What are badges called? → A: Milestones. Session names are written in full ("Lower body strength", not "Lower A").

### Session 2026-12-28

- Q: Which colours does the app use? → A: copper on warm black (`#F2A274`; `#94461C` in light mode), approved by the owner. It replaces the navy, steel and blue of the 2026-12-26 answer; the full palette is in `design/README.md`.
- Q: Is the 63-screen tour still the design to build? → A: Only for content and flows. For look and layout the app itself and `design/README.md` are the reference (one-screen Home, photo cards, full-screen clips).
- Q: Can users change a session themselves? → A: Yes: sets, reps, rest, order, and adding or removing exercises (FR-061). Replaces "full program editing is post-MVP" of 2026-11-15 for single sessions only; building a program from scratch stays post-MVP.
- Q: Can users choose light or dark? → A: Yes, in Settings (FR-062).

### Session 2026-12-30

- Q: Which look does the app have? → A: The owner's own design, "Tekto gym app screens" (steel greys with one yellow, narrow slanted capitals, diagonal cuts), followed in every detail. It replaces copper. Palette, type and shapes are in `design/README.md`.
- Q: Which font? → A: Archivo, one variable family for everything.
- Q: Which pictures? → A: The app's own photos and clips of people in the design's cool grey on Gallery, Library and exercise pages; the design's equipment pictures on Welcome, Home, plans and Go Pro. The welcome video and the paywall value video are dropped (FR-043, FR-031).
- Q: How is the app organized? → A: Home, Gallery, Progress and Coach, with a button in the middle that starts the workout. Replaces the 2026-12-26 answer; Profile opens from Home (FR-048).
- Q: Light or dark first? → A: Dark, on every phone, until the user chooses otherwise (FR-062).
- Q: The design says a 7-day trial. → A: It stays 14 days (FR-004), with the prices of the store.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Onboarding to First Plan (Priority: P1)

**Launch scope**: Required at launch (PRD P0).

A new user opens the app, watches the welcome experience, completes a short onboarding quiz about their goal, training level, available days, session length, equipment and any limitations, and receives a personalized 4–12 week training program in under 3 minutes. The order is: welcome → account creation → health disclaimer → consent → quiz → plan → Pro trial offer.

**Why this priority**: Without a generated plan the app has no value proposition; this is the entry point for every other feature.

**Independent Test**: A new install can complete onboarding, receive a valid plan, and see the first scheduled workout — with no other feature built.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** the user completes the onboarding quiz with goal = Muscle, level = Beginner, 3 days/week, 45 min, gym equipment, no limitations, **Then** the app displays a 4–12 week periodized plan with named exercises, sets, reps, rest periods and RPE targets, and every exercise has an associated video.
2. **Given** a user who selects Home gym + dumbbells only, **When** the plan is generated, **Then** all exercises in the plan are achievable with dumbbells or bodyweight, with no barbell movements.
3. **Given** a user who skips the strength-check step, **When** the plan is generated, **Then** conservative starter weights are pre-filled and no error occurs.
4. **Given** a user who dismisses the Pro trial offer, **When** dismissed, **Then** the user proceeds to their plan on the free tier with no paywall blocking.
5. **Given** a user who starts the trial from the onboarding offer, **When** the purchase succeeds, **Then** an AI plan is generated and replaces the template plan (`source = ai`), or the template plan is kept with the fallback note (`source = template_fallback`).

---

### User Story 2 — Daily Workout Execution (Priority: P1)

**Launch scope**: Required at launch (PRD P0).

An existing user opens the app on a training day, sees today's planned session on the home screen, starts the workout, watches the exercise video for each movement, logs sets with weight and reps, uses the auto-starting rest timer, and finishes with a session summary.

**Why this priority**: Core engagement loop — this drives the north-star metric (weekly completed workouts per paying user).

**Independent Test**: A user with a plan can run a full workout from start to finish, logging all sets, without needing the coach or form check.

**Acceptance Scenarios**:

1. **Given** a logged-in user with an active plan, **When** they open the app on a scheduled training day, **Then** the home screen displays today's session with estimated duration and target muscle groups.
2. **Given** a user who taps Start Workout, **When** each exercise is opened, **Then** the exercise video plays automatically in a loop and the first 3 key technique cues are shown.
3. **Given** a user who logs a set, **When** the set is saved, **Then** the rest timer starts automatically with the target rest duration.
4. **Given** a user who completes all sets for all exercises, **When** the workout is finished, **Then** a summary shows total volume, any personal records hit, and prompts for an effort rating (RPE).
5. **Given** a user who loses internet mid-workout, **When** they continue logging, **Then** all sets are saved locally and synced when connectivity returns.

---

### User Story 3 — AI Chat Coach (Priority: P2)

**Launch scope**: Required at launch (PRD P0); built after the P1 stories; part of Gate 1.

A Pro user opens the AI coach from any screen, asks a training or technique question, and receives a contextual answer grounded in their profile, current plan and history. They can request plan adjustments through conversation; changes are shown for confirmation before being applied.

**Why this priority**: Core Pro differentiator; drives trial-to-paid conversion and satisfaction metric.

**Independent Test**: A Pro user can open the coach, ask a free-form question, receive an answer, and request a plan modification — testable independently of form check.

**Acceptance Scenarios**:

1. **Given** a Pro user viewing an exercise, **When** they open the coach and ask "why is this exercise in my program?", **Then** the coach responds with a personalized explanation referencing their goal and plan.
2. **Given** a Pro user who asks "swap squats, my knee hurts", **When** the AI suggests an alternative, **Then** the user sees a confirmation card before the swap is applied to the plan.
3. **Given** a user who asks about a pain or injury ("my lower back hurts"), **When** the coach detects injury/medical language, **Then** the response advises the user to consult a professional and does not make a medical diagnosis.
4. **Given** a free user who taps the coach icon, **When** they have used their 3 free questions this week, **Then** a paywall is shown explaining the Pro benefit without blocking a workout in progress.

---

### User Story 4 — Camera Form Check (Priority: P1)

**Launch scope**: Required at launch (raised from PRD P1 by Clarification Q5); more lifts and polish in v1.1.

A Pro user starts a supported lift, taps the camera icon, follows the guided phone placement, performs the set, and receives rep counts, real-time form cues, and a post-set form score with one actionable tip.

**Why this priority**: Key Pro feature for form-check usage metric (≥50% of Pro users per week). Required at launch for the 8 lifts in FR-022 and part of the Gate 1 beta checklist; additional lifts and refinements are deferred to v1.1.

**Independent Test**: A Pro user can run a form check on a squat set end-to-end, with rep count and at least one form cue, without the coach or plan features.

**Acceptance Scenarios**:

1. **Given** a Pro user on a squat exercise, **When** they tap the camera icon, **Then** a guided phone placement screen appears with a framing outline.
2. **Given** correct phone placement, **When** the user performs reps, **Then** the app counts reps and displays up to 3 live cues (e.g., "knees caving").
3. **Given** a completed set, **When** the form check ends, **Then** a summary shows rep count, a form score and one prioritized tip.
4. **Given** low-confidence pose estimation (poor lighting, obstructed view), **When** confidence falls below threshold, **Then** no cues are shown and the user is told to adjust lighting or angle.
5. **Given** any form check session, **When** the session ends, **Then** no camera footage is uploaded to any server (sharing footage is post-MVP).
6. **Given** form check at launch, **When** the camera screen or the summary is shown, **Then** a "Beta" label is visible.

---

### User Story 5 — Adaptive Weekly Plan Updates (Priority: P2)

**Launch scope**: Required at launch (PRD P0); built after the P1 stories.

After completing workouts in a week, a Pro user's plan automatically adjusts for the following week: progressions are applied when targets are hit, volume or intensity is reduced when sessions were missed or rated too hard.

**Why this priority**: Core Pro adaptive plan feature; drives week-4 retention metric.

**Independent Test**: A Pro user who completes three workouts can verify that next week's suggested weights reflect their logged performance.

**Acceptance Scenarios**:

1. **Given** a Pro user who hits all reps at target RPE across a week, **When** the week ends, **Then** next week's plan shows a progressive overload (increased load or reps).
2. **Given** a Pro user who misses two sessions in a week, **When** the week ends (Sunday 23:59 local time), **Then** next week's plan maintains or slightly reduces volume rather than progressing.
3. **Given** a Pro user who rates a workout as "too hard" (high RPE), **When** the plan updates, **Then** at the next weekly review (FR-026), that session's exercises are adjusted to be less demanding (one load increment lower, or reps held).
4. **Given** any plan adaptation, **When** the user views next week's plan, **Then** a short explanation card is shown for why the plan changed.

---

### User Story 6 — Exercise Video Library (Priority: P1)

**Launch scope**: Required at launch (PRD P0).

Any user (free or Pro) can browse and view the full exercise video library. Each exercise shows a video demonstration from the angle that shows its form best (a second angle for the form-check lifts), target muscles, step-by-step cues, common mistakes, and easier or harder variations. Pro users can download exercise videos for offline use.

**Why this priority**: Free-tier value anchor; also prerequisite for all other features.

**Independent Test**: A free user can browse to any exercise in the library, watch the video, and read technique cues — with no plan or coach required.

**Acceptance Scenarios**:

1. **Given** any user, **When** they open an exercise in the library, **Then** a looped 4–15 second demonstration video showing at least one complete rep plays automatically and technique cues are displayed.
2. **Given** a Pro user with a downloaded plan, **When** they go offline, **Then** all videos in their current plan play without an internet connection.
3. **Given** a free user offline, **When** they attempt to view a non-downloaded exercise video, **Then** a friendly message explains that offline video requires Pro.

---

### User Story 7 — Subscription and Paywall (Priority: P1)

**Launch scope**: Required at launch (PRD P0).

A free user encounters a Pro feature, sees a contextual paywall that communicates value without blocking a workout in progress, and can start a 14-day free trial via App Store or Google Play billing.

**Why this priority**: Monetization gate; directly impacts trial start rate and trial-to-paid conversion.

**Independent Test**: A free user can hit a paywall, start a trial, and unlock Pro features — testable without coach or form check in full detail.

**Acceptance Scenarios**:

1. **Given** a free user who taps the camera form check icon, **When** they have used their free try, **Then** a paywall is shown with a short value video and trial offer; the workout they are on is not interrupted.
2. **Given** a user on the paywall, **When** they tap "Start 14-day free trial", **Then** the native App Store / Google Play subscription sheet is presented.
3. **Given** a user who has previously purchased, **When** they tap "Restore purchases", **Then** their subscription status is restored.
4. **Given** any paywall, **When** displayed, **Then** cancel-anytime instructions and a restore purchases link are always visible.
5. **Given** a Pro user in the plan library, **When** they open "Bro split" and confirm "Start this plan", **Then** their active plan is replaced by a five-day bro split fitted to their equipment and limitations, and the plan screen shows it; a free user who taps the same button sees the paywall (FR-047).

---

### User Story 8 — Train with Friends and Know What Is Ready (Priority: P2)

**Launch scope**: Required at launch (product owner, 2026-11-21).

A user adds friends, chooses to share their workouts, sees friends' sessions with reactions and a weekly leaderboard, checks which muscles have recovered before training, and gets help in the support chat.

**Why this priority**: Social accountability and visible progress drive retention and word of mouth; recovery and support build trust.

**Independent Test**: Two test accounts can befriend each other, opt in, log a workout and see it ranked — without the coach or form check.

**Acceptance Scenarios**:

1. **Given** two users who are not friends, **When** one finishes a workout, **Then** the other sees nothing of it (FR-049).
2. **Given** accepted friends who have not turned sharing on, **When** one finishes a workout, **Then** it is not posted; **When** they tap "Share with friends", **Then** later workouts appear in the friend's friends feed with session, time, volume, sets, records and a muscle map (FR-049).
3. **Given** a friend's post, **When** the user taps 🔥, **Then** the count rises by one and the friend's weekly score is unaffected; tapping again removes it (FR-049).
4. **Given** friends who trained this week, **When** the user opens Friends, **Then** the leaderboard ranks them by weekly training score with the change from last week (FR-050).
5. **Given** a Pro user who trained shoulders hard 44 hours ago, **When** they open Recovery, **Then** shoulders show under 100 % with the time they are ready, and the next workout's muscles are listed first (FR-051).
6. **Given** any user in the support chat, **When** they tap "Talk to a person", **Then** the assistant confirms a person will reply, stops answering, and a team reply appears in the same chat (FR-054).

---

### Edge Cases

- What happens when the AI plan generator produces an exercise that has no video in the library? → The exercise is automatically replaced with a validated alternative that has a video (same primary muscle, available equipment); the plan is never shown with a video-less exercise (FR-003b).
- What happens when an AI-generated plan fails validation for any other reason (volume, rest days, duration)? → The generator retries up to 2 times; if the plan still fails, the user receives the rule-based template plan (FR-002) with a note that they can regenerate their plan later from settings (FR-003b).
- How does the system handle a user with conflicting limitations (e.g., knee injury + lower-body goal)? → The plan avoids contraindicated exercises and the coach explains the substitutions when the user asks about an affected exercise.
- What happens when the LLM service is unavailable during a coach session? → The last generated plan continues to function; the coach shows a "temporarily unavailable" message.
- How does form check behave when the device has an older/slower CPU? → Confidence threshold is enforced; if below threshold, cues are suppressed rather than shown incorrectly.
- What happens when a home user owns dumbbells but no pull-up bar, dip station or bench? → Pull-ups, dips, inverted rows, hanging leg raises and bench-supported moves are never planned or offered as swaps; floor or standing alternatives are used (FR-001, FR-013).
- What happens if a user changes their equipment mid-program? → They can trigger a plan re-generation from settings (FR-046), or use the coach to request substitutions exercise-by-exercise.
- What happens when a free user starts or continues a workout offline? → Logging, rest timer and text cues work normally; video areas show "Offline video requires Tekto Pro" without blocking the workout (FR-011, FR-030).
- How does the app handle a user in a storefront where no Pro product is available? → Purchase buttons are hidden and a localized "Tekto Pro is not yet available in your region" message is shown; "Restore purchases" stays visible and the free tier is unaffected (FR-031, FR-032). Prices are never hard-coded or converted by the app.

---

## Requirements *(mandatory)*

### Functional Requirements

**Onboarding & Plan Generation**

- **FR-001**: The system MUST present an onboarding quiz collecting: goal (muscle, strength, fat loss, general fitness), training level, days per week, session length, available equipment, and physical limitations or injuries. Equipment choices are: barbell, dumbbells (kettlebells count as dumbbells), cable, machines (selectorized and plate-loaded), resistance bands, pull-up bar, dip station, bench, Smith machine, trap bar and suspension straps; bodyweight is always available. Choosing "Gym" selects all of them; home users tick what they own. The quiz asks for exact training days instead of a number (FR-055).
- **FR-002**: The system MUST generate a 4–12 week periodized training plan with named exercises, sets, reps, rest periods and RPE/RIR targets within 30 seconds (p95) of onboarding completion; if no plan arrives within the 35-second client timeout, the app offers a retry (network failures only; FR-003b covers AI failures). Pro users receive an AI-generated plan. Free users receive a rule-based plan built from one of the starter templates (FR-029), selected by equipment first, then level, then goal; the system adapts it to the user's chosen days per week (1 day → 1 session; otherwise adding or merging sessions, up to a maximum of 4 sessions per week; a user who chooses 5–7 days receives 4 sessions and a non-blocking card explaining that Pro builds programs for 5 or more days) and session length (trimming exercises from the end of each session, keeping at least 3, then reducing sets and rest if needed). No AI call is made for free plans. Pro plans have at most 6 sessions per week; a Pro user who chooses 7 days receives 6 sessions and a non-blocking note that one rest day per week is required (FR-002a).
- **FR-002a**: Every plan, AI-generated or template-based, MUST pass the same plan validator (every exercise has a video (FR-003), uses only the user's available equipment, rest days present (at least one rest day per week, so at most 6 sessions, and no primary muscle trained on two consecutive days), estimated session duration at most 10 minutes over the chosen session length (template plans are trimmed to fit within it), weekly sets per muscle group within the level's bounds, and for AI plans weekly push sets ÷ pull sets between 0.5 and 2.0, summed per primary muscle — push = chest, shoulders, front delts, triceps; pull = lats, rhomboids, rear delts, biceps, traps) before it is shown to the user. The volume bounds are beginner 10–14, intermediate 14–18, advanced 16–22 sets per muscle per week. The maximum applies to every plan. The minimum applies to AI plans only, for major muscles when the user trains 3 or more days per week, because template plans trimmed to short sessions cannot always reach it.
- **FR-003**: Every exercise in a generated plan MUST have a corresponding video in the exercise library; no plan may reference a movement without a video.
- **FR-003b**: When an AI-generated plan fails validation: (1) any exercise without a video MUST be replaced automatically with a validated alternative (same primary muscle, available equipment) without a new AI call; (2) any other validation failure MUST trigger up to 2 retries (3 attempts in total); (3) if every attempt fails, the user MUST receive the rule-based template plan (FR-002) with a visible note that they can regenerate later. Onboarding MUST never end without a valid plan.
- **FR-004**: The system MUST offer a 14-day Pro free trial after onboarding, skippable by the user, without blocking access to the generated plan. If the user starts the trial from this offer, the system MUST immediately generate an AI plan (`force_regenerate`) that replaces the template plan; if AI generation falls back (FR-003b), the template plan is kept and the fallback note is shown. The trial offer appears once, during onboarding; afterwards a paywall appears only when a free user taps a Pro feature.
- **FR-043**: Onboarding MUST open with a short welcome screen (a full-screen picture bundled with the app, the value promise, and the actions "Build my plan" and "I already have an account"). It is the only onboarding screen shown before sign-in.
- **FR-044**: After plan generation, the system MUST show a 1–2 sentence explanation of why the plan fits the user, in their language: written by the model for AI plans, and the template's fixed rationale for template and fallback plans.
- **FR-045**: Before the quiz, the system MUST collect explicit, versioned consent to process health data (after the health disclaimer, FR-036); no plan is generated without it, and the user is asked again when the consent version changes.
- **FR-005**: The system MUST support account creation via Apple Sign-In, Google Sign-In, or email/password.

**Workout Tracking**

- **FR-006**: The system MUST present a home screen showing today's planned workout with estimated duration and target muscle groups, one button that starts it, the week's workouts, and the first exercise with today's weight. On a rest day it shows the next workout with its day, and lets the user start it today.
- **FR-007**: The system MUST provide a live workout screen allowing the user to log sets with weight, reps and an optional RPE rating per set. Effort is always logged as RPE; when the target is RIR, the screen shows both the RIR target and its RPE equivalent (RPE = 10 − RIR).
- **FR-008**: The system MUST start a configurable rest timer automatically after each logged set. The next set can be logged at any moment, so a rest never has to be skipped by hand.
- **FR-009**: The system MUST display suggested weights based on the user's history and the plan's progression targets. The set screen also shows the last logged result for the exercise and, when the weight changed, why (FR-060).
- **FR-010**: The system MUST detect and display personal records (PR) in real time during a workout.
- **FR-042**: For barbell exercises, the live workout screen MUST offer a plate calculator that shows the plates per side for the entered weight, in the user's unit (bar 20 kg / 45 lb; kg plates 25, 20, 15, 10, 5, 2.5, 1.25; lb plates 45, 35, 25, 10, 5, 2.5), works offline, and says when the weight cannot be loaded exactly (showing the nearest loadable weight).
- **FR-011**: The system MUST work fully offline for the current day's workout for all users (set logging, rest timer, navigation between exercises, technique cues); data syncs when connectivity is restored. Offline exercise video is Pro-only (see FR-015); a free user offline sees the exercise's text cues and a message that offline video requires Pro, and the workout continues uninterrupted.
- **FR-012**: The system MUST sync workout data with Apple Health (iOS) and Google Health Connect (Android).
- **FR-028**: All users, free and Pro, MUST be able to swap any exercise for an equivalent alternative (same muscle group, available equipment) at any time. The swap uses rule-based substitution and makes no AI call.

**Progress & Analytics**

- **FR-039**: The system MUST show a workout history (date, session, total volume) and a personal-records list per exercise (best weight × reps and best e1RM).
- **FR-040**: The system MUST show an e1RM trend per exercise and weekly sets per muscle group. Free users see the last 4 weeks; Pro users see the full history plus muscle balance (PRD analytics tiers).
- **FR-041**: Users MUST be able to log body weight (in their unit) and see its trend. Progress photos are out of scope for the MVP.

**Exercise Video Library**

- **FR-013**: The library MUST contain at least 150 exercises at launch, covering gym barbell, dumbbell, cable, machine (including plate-loaded machines such as the pendulum and belt squat), Smith machine, trap bar, landmine, suspension, bodyweight and resistance-band movements, with a dedicated group for every major muscle including the adductors. No two exercises may be the same movement differing only by handle or attachment. Every exercise lists all the equipment it needs from the FR-001 choices (for example, pull-up = pull-up bar; bench dip = bench; leg press = machines), so a plan or swap never offers a move that needs equipment the user did not select. Users browse it as a photo gallery, filtered by movement (legs, push, pull, full body, core), and as a full list with a search (name, muscle, movement, equipment) and one row of equipment filters. Each exercise shows how hard it is to learn (easy, intermediate, advanced).
- **FR-014**: Each exercise MUST include: a demonstration video (one main angle chosen to show the form best, looped, 4–15 s, showing at least one complete rep — or one full hold for static moves such as the plank — with the library recording the clip's real length; filmed or AI-generated, and approved in a human form review before it enters the library — no clips are filmed for the MVP; an exercise whose clip fails review after 3 generations is replaced (Clarification 2026-12-01); the content pipeline records the attempt count per exercise), target muscles, step-by-step technique cues, common mistakes, and at least one variation — an easier or a harder exercise, both where a sensible one exists; every variation links to an exercise in the library. Exercises that offer the camera form check (those with a `form_check_lift_key`, FR-022) MUST also include a second-angle video. A second angle is optional for every other exercise.
- **FR-015**: Pro users MUST be able to download the videos for all exercises in their active plan for offline use, wherever the clips are hosted, and to save or remove the video of a single exercise from the library.

**AI Chat Coach (Pro)**

- **FR-016**: The AI coach MUST be accessible from any screen and receive contextual information about the screen the user is currently on. Questions are typed; voice input uses the phone's keyboard dictation (no in-app speech recognition in the MVP). Opening the coach continues the chat last used that day; a new day starts an empty chat, and the user can start another at any time. Past chats are listed by day on the phone where they took place and can be reopened or deleted (from the phone and the server). Chats unused for 90 days are deleted automatically on both.
- **FR-017**: The coach MUST ground all answers in the user's profile, current plan and training history.
- **FR-018**: The coach MUST support plan modifications on request (exercise swap, session shortening, deload) and require user confirmation before applying any change.
- **FR-019**: The coach MUST detect injury and pain language and respond with advice to consult a professional; it MUST NOT provide medical diagnoses.
- **FR-020**: Free users receive a maximum of 3 coach questions per ISO week (Monday 00:00 to Sunday 23:59 in the user's time zone, `users.timezone`); Pro users have unlimited access. The server's count is authoritative; the app shows the `quota_remaining` the server last returned.

**Camera Form Check (Pro)**

- **FR-021**: The form check MUST run entirely on-device using pose estimation; no camera frames may be transmitted to any server without explicit user action. Sharing footage is post-MVP, so `user_shared` stays `false` in the MVP.
- **FR-022**: At launch, the form check MUST support at least 8 key lifts: squat, deadlift, bench press, overhead press, row, lunge, hip thrust, push-up. "Supported" means, for each lift: reps are counted, a partial rep is not counted, and at least one live form cue specific to the lift can fire (FR-023). Pull-up and further lifts follow in v1.1. Form check carries a "Beta" label at launch.
- **FR-023**: The system MUST provide real-time rep counting and live form cues during the set, with no more than 3 cues on screen at any moment, ordered by severity. It opens the front camera, so users see themselves and the screen; they can switch to the back camera and back at any time, and the reps counted so far are kept. Before the camera opens, the user sees instructions for that lift: where to put the phone, how far to stand, facing the camera (squat, lunge) or side-on (all others), light and clothes, and how to move. During the set, hints say when the body is not seen well or is turned the wrong way. Squats and lunges start counting once the user has stood still in view; a set without a counted rep shows the instructions again instead of a score.
- **FR-024**: After each set, the system MUST display a form score, the reps flagged, and one prioritized tip.
- **FR-025**: Form cues MUST only be displayed when pose estimation confidence exceeds the defined threshold; below threshold, cues are suppressed and the user is prompted to adjust setup.

**Adaptive Planning (Pro)**

- **FR-026**: The system MUST review logged performance weekly and adjust the following week's plan: progress load/reps when targets are met, maintain or reduce volume when sessions are missed or rated too hard. The review runs once per training week, at whichever comes first: the end of the user's training week (Sunday 23:59 in the user's local time zone) or the moment every session of that training week has been logged. It runs regardless of how many sessions were completed; skipped sessions are treated as missed and are an input to the adjustment, never a reason to skip the review.
- **FR-027**: Every plan adaptation MUST display a brief explanation card to the user explaining what changed and why.

**Monetization**

- **FR-029**: The system MUST enforce free-tier limits (3 starter plan templates, 3 coach questions/week, 1 form-check try per lift, progress history limited to the last 4 weeks without muscle balance — FR-040) and present a contextual paywall when limits are reached.
- **FR-030**: The paywall MUST NEVER interrupt a workout that is currently in progress.
- **FR-031**: The paywall MUST always display cancel-anytime instructions and a restore-purchases option, and MUST say what the feature that opened it gives (form check, coach, adaptive plan, or everything), above a table of what free and Pro include. Offline, the purchase and restore buttons are disabled with a "Connect to the internet to start your trial" message; nothing blocks the workout. When the paywall opens from the form check and the user has a scored free check on this device, it shows that result (score, lift, reps and first cue) first. Both prices are always visible, from the store.
- **FR-032**: The system MUST use App Store and Google Play regional pricing to offer locally appropriate prices.

**Localization & Accessibility**

- **FR-033**: The full UI, coach responses and all copy MUST be available in English and French; the user's language preference is set during onboarding and can be changed in settings.
- **FR-034**: The app MUST support kg and lb unit selection, persisted per user.
- **FR-047**: Pro users MUST be able to browse a plan library of ready-made programs (at launch: bro split, push/pull/legs, upper/lower, full body, strength 5 × 5, power & size upper/lower, chest-back · shoulders-arms · legs, glutes & legs focus, dumbbell home) showing each program's days per week, level, weekly schedule and the equipment it uses, and start one. Starting a program replaces the active plan (logged sessions and records are kept); the program keeps its own training days and is fitted like a template plan — exercises needing equipment the user lacks or contraindicated by their limitations are substituted, sessions trimmed to the session length, weekly sets capped at the user's level maximum, starting weights computed — and MUST pass the plan validator (FR-002a). If it cannot be fitted, the current plan stays active and the user is told why. Weekly adaptation (FR-026) applies as for any plan. Free users see the library and a paywall when they try to start a program.
- **FR-048**: The app MUST have four tabs — Home, Gallery, Progress, Coach — around a button that starts the workout of the day (the next one on a rest day; the plan when nothing is waiting). Gallery is the exercise library (FR-013). During a workout and on an exercise the coach opens as a sheet. The profile opens from the top of Home. Progress holds the user's own progress (FR-039–FR-041) and the monthly report (FR-059). Friends (workouts and ranking, FR-049, FR-050) open from Profile. The plan is reached from Home and Profile.
- **FR-049**: Users MUST be able to add friends by username or by a personal invite link; a friendship needs both sides to accept and either side can remove it or block the other. Workout sharing MUST be off until the user turns it on with an explicit action (the opt-in card in Friends, or Settings); once on, each finished workout MUST be posted to the user's friends unless the user hid that workout or turns sharing off again; a post shows the session name, time, duration, volume, set count, new records and a front/back muscle map. Friends MUST be able to react with one of a fixed set of emoji (💪 🔥 👏), one reaction per friend per post (tapping the same emoji again removes it; choosing another replaces it), and see counts. No user-written text appears in the friends feed at launch. Friends see the user's display name and profile photo (FR-053) on posts and the leaderboard, and never see body weight, measurements, limitations or notes.
- **FR-050**: The Friends screen MUST show a weekly leaderboard of the user and their friends ranked by weekly training score — 20 points per finished session (at most 7 a week), 1 point per completed working set, 10 points per new personal record (one per exercise per workout) — computed for the current week (Monday–Sunday in each user's time zone) with the change from the previous week, plus a chart comparing the weekly scores of the user and up to 3 friends over the last 8 weeks. The ranking is a plain numbered list without a podium.
- **FR-051**: Pro users MUST see muscle recovery: for each muscle trained in the last 7 days, recovery % = min(100, hours since the session ÷ hours needed × 100), where hours needed = base (72 h for chest, back, quads, hamstrings, glutes; 48 h for others) × load factor (sets in that session for the muscle ÷ 10, between 0.5 and 1.5) × effort factor (session RPE ≥ 9 → 1.2; ≤ 6 → 0.8; else 1.0); a muscle trained in several sessions takes the lowest value. The screen shows a front/back map shaded by recovery, the next workout's muscles first, then every other muscle with % and the time it is ready. It is a guide; it never blocks a workout. Free users see the card with a paywall.
- **FR-052**: Users MUST be able to choose up to 3 focus muscles (chest, shoulders, triceps, back, biceps, traps, forearms, quads, hamstrings, glutes, abductors, adductors, calves, abs, lower back) in onboarding after the equipment step and in training preferences. For Pro users, plan generation adds weekly sets for the focus muscles (AI: stated in the prompt; template and library plans: +2 sets a week per focus muscle on a matching exercise) without exceeding the level's weekly maximum (FR-002a). Free users can choose focus muscles too; their plans do not change, and the step and training preferences show a non-blocking note that focus muscles shape Pro plans.
- **FR-053**: The Profile page MUST show the user's photo, name and workout count; cards for friends, help & support, current streak (consecutive weeks meeting the planned sessions) and latest body weight; a calendar heatmap of workouts for the selected year shaded by volume; 24 milestones (streaks, workout counts, first record on each main lift, friends); then body and training details, each editable.
- **FR-054**: Users MUST be able to chat with Tekto support from the Profile tab. An AI assistant answers each message instantly in the user's language, using only help content (never medical advice — FR-019); the user can ask for a person at any time, and the assistant hands over when it cannot help. Support staff see the thread and reply; replies appear in the chat in real time. No reply time is promised to users in the MVP (the assistant says a person will reply in this chat); a staff reply-time target is set with T182. At launch, staff reply through a documented Supabase dashboard procedure; a staff console and push notifications for replies are post-MVP (T182). Messages are kept with the account and deleted with it (FR-037).
- **FR-055**: Users MUST be able to choose their exact training days (1 to 6 weekdays; at least one day stays free) in onboarding and training preferences. Plans MUST place their sessions on those days. When the plan rules (FR-002a) cannot be met on the chosen days, the system uses the closest safe days and returns the non-blocking notice `training_days_adjusted`. Free plans use at most 4 of the chosen days, spread over the week.
- **FR-056**: In the optional strength step users MUST be able to add any library exercise that is loaded with a weight, with weight and reps. A known lift sets the starting weight of that exercise directly, and of the exercises that scale from it.
- **FR-057**: Every plan MUST carry its phases (find your weights, build, push, lighter week) with their weeks, shown after onboarding and in My plan. The plan's sets and effort follow the phases. For lifts the user entered and the plan contains, the app shows an estimated one-rep-max range for the last week, always labelled "An estimate, not a promise."; with no known lift it says targets come after week one.
- **FR-058**: Every plan exercise MUST carry a short reason in English and French: written by the model for AI plans, rule-based for template plans and substitutes. Reasons never contain medical advice (FR-019). They are stored on the device and readable offline.
- **FR-059**: Pro users MUST have a report for each past calendar month with a finished workout: planned and finished sessions, estimated one-rep max per lift at the start and end of the month, average weekly sets per muscle against the level's target, and up to 3 changes for the next month. It is computed on the device from logged workouts, saved as a PDF only when the user asks, and states that it is not a medical report. Free users who open it see the paywall.
- **FR-060**: During a workout, the current exercise MUST show the last logged weight and reps, and a one-line reason when today's weight is higher, equal or lower. It works offline and shows nothing when there is no history.
- **FR-061**: All users MUST be able to change a session of their active plan: sets (1–10), reps (1–50), rest (0–300 s), order, and adding or removing exercises. At least one exercise stays, and an exercise with logged sets cannot be removed. An added exercise MUST have a video (FR-003), use only the user's equipment and not conflict with their limitations; the app offers only those, and the server refuses any other. It carries a fixed reason in English and French (FR-058). Changes work offline, sync later, and are never undone by a plan refresh. *Open (product owner)*: whether the app warns or blocks when a change takes a muscle above the weekly maximum of FR-002a. Until then it does neither.
- **FR-062**: Users MUST be able to choose System, Light or Dark (default) in Settings. The choice is kept on the device and applied before the first screen shows.
- **FR-046**: Users MUST be able to edit their onboarding answers (goal, level, days per week, session length, equipment, limitations and note, strength check) from settings. Saving updates the profile and offers "Regenerate my plan" (FR-002, `force_regenerate`); the current plan stays active until the user confirms. Editing limitations does not require new consent; only a new consent version does (FR-045).
- **FR-035**: The app MUST meet WCAG 2.1 AA targets including dynamic type, screen-reader labels (VoiceOver / TalkBack), and captions on all exercise videos.

**Safety & Privacy**

- **FR-036**: A health disclaimer MUST be shown at onboarding before the first plan is generated.
- **FR-037**: All health and body data MUST be encrypted at rest and in transit; users MUST be able to export their data and delete their account from within the app.
- **FR-038**: The app MUST be GDPR-compliant: consent before processing (FR-045), in-app export and deletion (FR-037), data used only for the purposes stated in the privacy policy, a privacy policy linked from onboarding and settings, and compliance verified before each major release (Constitution II).

---

### Key Entities

- **User**: Profile including goal, training level, equipment, limitations, focus muscles, language, unit preference, subscription status, health sync settings, and the social fields: display name, username, invite code and the workout-sharing choice (off by default).
- **Plan**: A structured 4–12 week training program belonging to a user; contains weeks, sessions and exercises; has a generation history and adaptation log.
- **Session**: A single training day within a plan; scheduled date, target muscles, ordered list of exercises with sets/reps/rest/RPE targets.
- **Exercise**: An entry in the master library; has video assets, muscle targets, technique cues, variations, and equipment tags.
- **WorkoutLog**: A user's recorded execution of a session; contains SetLog entries (actual weight, reps, RPE); drives adaptations and PR calculations.
- **SetLog**: One logged set; weight, reps performed, RPE given, timestamp.
- **BodyWeightEntry**: One body-weight measurement; weight (stored in kg), date; belongs to a user.
- **PersonalRecord**: A user's best estimated one-rep max for one exercise, with the date and the set it came from (FR-010, FR-039).
- **CoachConversation**: A thread of coach messages for one user; holds the context of the conversation (FR-016–FR-019).
- **CoachMessage**: A single turn in a coach conversation; references context (screen, session, plan) at the time of the question.
- **FormCheckSession**: One camera form check; linked to a SetLog; contains rep count, cues shown, form score, and a flag indicating any user-initiated share.
- **Subscription**: User's current plan tier (Free / Pro), store, billing period, trial status, expiry.
- **PlanTemplate**: A starter template (FR-002) or a plan-library program (FR-047): level, days per week, equipment required, sessions and, for library programs, a catalog description; seeded from the content pipeline.
- **Friendship**: A link between two users, pending until the other side accepts; either side can remove it or block the other (FR-049).
- **WorkoutReaction**: One emoji (💪 🔥 👏) from a friend on a shared workout; at most one per friend per workout (FR-049).
- **SupportThread / SupportMessage**: A user's support conversation and its messages from the user, the AI assistant or a team member; kept with the account and deleted with it (FR-054).

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: At least 70% of installs complete onboarding and receive a generated plan.
- **SC-002**: Plan generation (FR-002) completes in under 30 seconds at p95, measured from the `generate-plan` timing log.
- **SC-003**: Cold start time is under 2 seconds on a mid-range device.
- **SC-004**: Exercise videos begin playing in under 1 second on a 4G connection.
- **SC-005**: Form-check feedback is delivered in under 150 ms per frame on a supported device.
- **SC-006**: At least 30% of new users start the Pro free trial.
- **SC-007**: At least 35% of trials convert to a paid Pro subscription.
- **SC-008**: At least 40% of users are still logging workouts 4 weeks after sign-up.
- **SC-009**: Users log an average of 3 or more workouts per active week.
- **SC-010**: At least 50% of active Pro users run at least one camera form check per week.
- **SC-011**: AI coach answers receive a thumbs-up rating from at least 85% of rated responses.
- **SC-012**: The app achieves an average App Store and Google Play rating of 4.6 or above.
- **SC-013**: The backend and AI services maintain 99.5% uptime; when AI is unavailable, the last generated plan continues to function without error.
- **SC-014**: The privacy audit before Gate 1 confirms FR-021, FR-037 and FR-038: an encrypted local database, zero camera bytes sent during form check, and working export and deletion.
- **SC-015**: The AI coach's first streamed token arrives in under 3 seconds at p95 (Constitution Performance Standards).
- **SC-016**: Median time from account creation to a displayed plan is under 3 minutes in the beta.

---

## Assumptions

- The app targets iOS 16+ and Android 10+ from a single cross-platform codebase, phones first. On tablets the phone layout must run without clipping or broken layouts; tablet-specific layouts and a web app are out of scope for the MVP.
- At least 150 reviewed exercise videos will be available before launch, all AI-generated for the MVP (Clarification 2026-12-01); video production is a separate content workstream with a coach for the form review.
- Vendor choices (LLM, pose estimation, video delivery, billing) are recorded in research.md; the requirements in this spec stay vendor-agnostic.
- Subscription billing is handled entirely through App Store and Google Play in-app purchase APIs; no direct payment processing is in scope for the MVP.
- Local payment methods (Wave, Orange Money, etc.) are post-MVP.
- English and French are the only supported languages at launch; the architecture supports adding more languages in future releases.
- The trademark clearance for "Tekto" in Classes 9 and 41 is assumed to be completed before launch (open question from PRD).
- Team size, budget, and target launch date are open questions to be resolved outside this spec.
- Nutritional tracking, public social features (public profiles, followers, comments — friends, feed and reactions are in scope since 2026-11-21, FR-049), wearable integrations beyond Apple Health / Google Health Connect, progress photos, form-check footage sharing, pull-up form check, full program editing (building a program from scratch or changing its weeks and days; swap, regeneration and changes to a single session are in scope, FR-028, FR-061), in-app speech recognition, a support staff console and push notifications for support replies, and a web app are explicitly out of scope for the MVP.
- A human-reviewed content safety pass on the AI coach's guardrails will be conducted before launch to satisfy app store compliance.
