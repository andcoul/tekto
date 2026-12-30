# Videos to fix (updated 2026-12-28)

Clips in the app that did not pass the human review of 2026-11-23 (`design/videos/Need Fix/`). **6 clips:** 5 exercises and the form-check screen clip. Until a clip passes, the production seed refuses it (T141, `validate.js --production`).

**The sorting in `videos/Need Fix/` is final: every clip here gets fixed.** All need a new take: the two clips planned as free re-cuts were checked frame by frame on 2026-12-28 and have a real fault. The "What to fix" lines were written by Claude on 2026-12-28 from still pictures; the reviewer can correct them. The previous prompt is below each one; change it to fix the problem. New clips are in [`videos-to-generate.md`](videos-to-generate.md).

## How to fix a clip

1. Generate the new take with the **same file name** (settings, base style, negative prompt and methods: see [`videos-to-generate.md`](videos-to-generate.md#before-you-start)). Put it in `design/models test videos/incoming/`.
2. After the review, move the old file from `videos/Need Fix/` to `models test videos/replaced-<date>/` and put the new one in `videos/Passed/`.
3. Run `cd content/videos && node ingest.js`, then `cd content/exercises && node record-review.js`. The exercise entry, cues and captions stay; re-time the captions only if the length changed.
4. Delete its section from this file.

**Bench clips with a barbell (owner, 2026-12-28):** always show a rack with hooks to park the bar, and one big plate on each side. The passed bench press is the model. **Standing barbell clips with a rack (owner, 2026-12-29):** the athlete stands close to it, one small step from the hooks, so the bar can be parked.

## Summary

| Clip | File | Batch | What to fix |
|---|---|---|---|
| Suspension Biceps Curl | `arms-suspension-curl.mp4` | 6 #194 | **Redo.** No clear fault in stills. Show a longer lean back at the start and the body rising with the curl. |
| Pull-Up | `back-pull-up.mp4` | 1 #6 | **Redo.** Never reaches a full hang. Picture A: arms straight; picture B: chin over the bar. |
| Smith Machine Romanian Deadlift | `legs-smith-rdl.mp4` | 6 #144 | **Redo.** The bar tilts off the rails. Bar level on both rails all the way. |
| Dumbbell Walking Lunge | `legs-walking-lunge.mp4` | 1 #9 | **Redo.** Form-check lift. Never steps: it is a split squat. One clear step forward, back knee near the floor. |
| Band Face Pull | `shoulders-band-face-pull.mp4` | 6 #185 | **Redo.** Small range, and a loose band loop hung below the hands before. One flat band, hands beside the ears. |
| Form-check screen clip | `hero-formcheck.mp4` | 1 #23 | **Redo.** Screen clip. He never stands up fully. Full squat, then fully upright. |

---

## Chest (0)

## Back (1)

### Pull-Up — `back-pull-up.mp4`

**What to fix:** **Redo.** Never reaches a full hang. Picture A: arms straight; picture B: chin over the bar.

**Source:** [batch 1](video-prompts.md) #6

**Previous prompt:**

> A muscular Latino man in his 30s hangs from a black pull-up bar with an overhand grip. Front three-quarter view from below. He pulls his chin above the bar, then lowers himself slowly to a full hang. Two reps, no swinging.

## Shoulders (1)

### Band Face Pull — `shoulders-band-face-pull.mp4`

**What to fix:** **Redo.** Small range, and a loose band loop hung below the hands before. One flat band, hands beside the ears.

**Source:** [batch 6](video-prompts-batch-6.md) #185 · **History:** Delivered 2026-11-22 (Veo, one take; check: loose band loop hangs below the hands; coach review T141 pending)

**Previous prompt:**

> A white woman performs a band face pull using a dark resistance band. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Band anchored at face height, hands overhand. Pull toward your forehead, elbows high, hands apart. Return slowly. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows dropping; leaning back.

## Arms (1)

### Suspension Biceps Curl — `arms-suspension-curl.mp4`

**What to fix:** **Redo.** No clear fault in stills. Show a longer lean back at the start and the body rising with the curl.

**Source:** [batch 6](video-prompts-batch-6.md) #194 · **History:** Delivered 2026-11-22 (manual, two-picture method; coach review T141 pending)

**Two-picture prompts used:**

**Picture A:**
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A Black woman in her 30s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, facing a single anchor point high in front of her, leaning back at about 45 degrees with straight arms reaching forward and up, palms facing up, each hand gripping one handle of black suspension trainer straps, body in one straight line, heels on the floor. Strict side view, whole body, both straps and the anchor in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, straps, anchor, camera, framing and lighting exactly, and her heels in the same place. Change only her arms and lean: her elbows stay high at shoulder height and bend fully so her hands are beside her temples, which pulls her body more upright, still one straight line.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth suspension biceps curl: keeping her elbows high, she bends her arms and pulls her hands to her temples, her body rising as one straight plank. Heels stay in place, straps stay on the same anchor. Steady, even speed. Silent video. Avoid: rowing the hands to the chest, hips bending.
```

**Previous prompt:**

> A Black woman performs a suspension biceps curl using black suspension trainer straps anchored overhead. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Hold the handles palms up, lean back with arms straight. Curl the hands toward your forehead; elbows stay high and still. Lower back to straight arms with the body in a line. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips sagging; elbows dropping.

## Legs (2)

### Smith Machine Romanian Deadlift — `legs-smith-rdl.mp4`

**What to fix:** **Redo.** The bar tilts off the rails. Bar level on both rails all the way.

**Source:** [batch 6](video-prompts-batch-6.md) #144 · **History:** Delivered 2026-11-22 (two-picture method; coach review T141 pending)

**Previous prompt:**

> A Black woman performs a Smith machine romanian deadlift using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Stand tall holding the bar, feet hip-width under it. Push the hips back and slide the bar down the thighs, knees soft. Stop below the knees when you feel the stretch, then stand up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back to go lower; bending the knees into a squat.

### Dumbbell Walking Lunge — `legs-walking-lunge.mp4`

**2026-12-28:** Three Omni takes failed: the back foot slides every time. Waiting for the owner: one try in Veo, or replace the exercise (T212).

**What to fix:** **Redo.** Form-check lift. Never steps: it is a split squat. One clear step forward, back knee near the floor.

**Source:** [batch 1](video-prompts.md) #9

**Previous prompt:**

> A fit South Asian woman in her 30s holds a dumbbell in each hand and performs lunges in place. Side view. She steps forward and lowers until both knees reach about 90 degrees, back knee just above the floor, then pushes back to standing. One rep on each leg, ending where she started.

## Glutes (0)

## Core (0)

## Screen clip (1)

### Form-check screen clip — `hero-formcheck.mp4`

**What to fix:** **Redo.** Screen clip. He never stands up fully. Full squat, then fully upright.

**Source:** [batch 1](video-prompts.md) #23

**Previous prompt:**

> An East Asian man in his 30s performs one bodyweight squat facing a phone propped on the floor in front of him, its camera pointing at him. Front three-quarter view, full body. The phone has no visible brand.

---
