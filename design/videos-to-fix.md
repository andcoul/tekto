# Videos to fix (updated 2026-11-23)

Clips in the app that did not pass the human review of 2026-11-23 (`design/videos/Need Fix/`). **51 clips:** 50 exercises and the form-check screen clip. Until a clip passes, the production seed refuses it (T141, `validate.js --production`).

**Write what is wrong with each clip in its "What to fix" line before generating.** The previous prompt is below each one; change it to fix the problem. New clips are in [`videos-to-generate.md`](videos-to-generate.md).

## How to fix a clip

1. Generate the new take with the **same file name** (settings, base style, negative prompt and methods: see [`videos-to-generate.md`](videos-to-generate.md#before-you-start)). Put it in `design/models test videos/incoming/`.
2. After the review, replace the old file: delete it from `videos/Need Fix/` and put the new one in `videos/Passed/`.
3. Run `cd content/videos && node ingest.js`, then `cd content/exercises && node record-review.js`. The exercise entry, cues and captions stay; re-time the captions only if the length changed.
4. Delete its section from this file.

## Summary

| Clip | File | Batch | What to fix |
|---|---|---|---|
| Bench Dip | `arms-bench-dip.mp4` | 4 #90 | |
| Cable Curl | `arms-cable-curl.mp4` | 3 #67 | |
| Concentration Curl | `arms-concentration-curl.mp4` | 4 #87 | |
| Dumbbell Skull Crusher | `arms-db-skull-crusher.mp4` | 3 #62 | |
| EZ-Bar Skull Crusher | `arms-ez-bar-skull-crusher.mp4` | 6 #191 | |
| Rope Pushdown | `arms-rope-pushdown.mp4` | 1 #14 | |
| Spider Curl | `arms-spider-curl.mp4` | 6 #187 | |
| Suspension Biceps Curl | `arms-suspension-curl.mp4` | 6 #194 | |
| Band Pull-Apart | `back-band-pull-apart.mp4` | 3 #47 | |
| Barbell Bent-Over Row | `back-barbell-row.mp4` | 1 #4 | |
| Pull-Up | `back-pull-up.mp4` | 1 #6 | |
| Seated Cable Row | `back-seated-cable-row.mp4` | 2 #36 | |
| Straight-Arm Pulldown | `back-straight-arm-pulldown.mp4` | 3 #66 | |
| Barbell Bench Press | `chest-bench-press.mp4` | 2 #1 | |
| Cable Fly | `chest-cable-fly.mp4` | 2 #32 | |
| Close-Grip Bench Press | `chest-close-grip-bench-press.mp4` | 3 #57 | |
| Dumbbell Fly | `chest-db-fly.mp4` | 3 #63 | |
| Dumbbell Pullover | `chest-db-pullover.mp4` | 6 #137 | |
| Chest Dip | `chest-dip.mp4` | 2 #33 | |
| Incline Bench Press | `chest-incline-bench-press.mp4` | 3 #55 | |
| Incline Push-Up | `chest-incline-push-up.mp4` | 2 #34 | |
| Machine Chest Press | `chest-machine-chest-press.mp4` | 4 #79 | |
| Pec Deck | `chest-pec-deck.mp4` | 3 #70 | |
| Smith Machine Bench Press | `chest-smith-bench-press.mp4` | 6 #133 | |
| Ab Wheel Rollout | `core-ab-wheel-rollout.mp4` | 3 #77 | |
| Cable Crunch | `core-cable-crunch.mp4` | 3 #68 | |
| Reverse Crunch | `core-reverse-crunch.mp4` | 3 #46 | |
| Russian Twist | `core-russian-twist.mp4` | 4 #99 | |
| Sit-Up | `core-sit-up.mp4` | 4 #98 | |
| Cable Pull-Through | `glutes-cable-pull-through.mp4` | 4 #96 | |
| Dumbbell Curtsy Lunge | `glutes-curtsy-lunge.mp4` | 6 #198 | |
| Barbell Hip Thrust | `glutes-hip-thrust.mp4` | 1 #17 | |
| Kettlebell Swing | `glutes-kettlebell-swing.mp4` | 2 #45 | |
| Bodyweight Reverse Lunge | `legs-bodyweight-lunge.mp4` | 3 #72 | |
| Bodyweight Squat | `legs-bodyweight-squat.mp4` | 2 #30 | |
| Standing Calf Raise | `legs-calf-raise.mp4` | 2 #28 | |
| Deficit Deadlift | `legs-deficit-deadlift.mp4` | 6 #167 | |
| Dumbbell Step-Up | `legs-dumbbell-step-up.mp4` | 3 #60 | |
| Barbell Front Squat | `legs-front-squat.mp4` | 2 #24 | |
| Hack Squat | `legs-hack-squat.mp4` | 4 #93 | |
| Leg Extension | `legs-leg-extension.mp4` | 3 #65 | |
| Lying Leg Curl | `legs-lying-leg-curl.mp4` | 2 #29 | |
| Single-Leg Romanian Deadlift | `legs-single-leg-rdl.mp4` | 6 #171 | |
| Smith Machine Romanian Deadlift | `legs-smith-rdl.mp4` | 6 #144 | |
| Sumo Deadlift | `legs-sumo-deadlift.mp4` | 3 #54 | |
| Dumbbell Walking Lunge | `legs-walking-lunge.mp4` | 1 #9 | |
| Arnold Press | `shoulders-arnold-press.mp4` | 4 #83 | |
| Band Face Pull | `shoulders-band-face-pull.mp4` | 6 #185 | |
| Cable Lateral Raise | `shoulders-cable-lateral-raise.mp4` | 3 #71 | |
| Push Press | `shoulders-push-press.mp4` | 3 #58 | |
| Form-check screen clip | `hero-formcheck.mp4` | 1 #23 | |

---

## Chest (11)

### Barbell Bench Press — `chest-bench-press.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #1 · **History:** Delivered

**Previous prompt:**

The first clip lowered the bar to the neck and locked out over the face. The plates also changed size. Use this stricter prompt and add "bar over the face, bar to the neck, plates changing size" to the negative prompt.
> A muscular Black man in his 30s lies on a flat bench with his eyes directly under the racked bar, feet flat on the floor, performing a barbell bench press. Strict side view from the athlete's left at bench height, so the bar path is clearly visible. At lockout the bar is directly above his shoulders. He lowers it in a slight diagonal to touch his lower chest at nipple level, forearms vertical, elbows about 45 degrees from the torso, then presses it back up to above his shoulders. Both plates stay the same size and the bar stays straight. Two smooth reps, starting and ending at lockout.

### Cable Fly — `chest-cable-fly.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #32 · **History:** Delivered

**Previous prompt:**

> A Latino man in his 30s stands between two cable towers, holding a handle in each hand at shoulder height, one foot slightly forward. Front three-quarter view. With a soft bend in his elbows, he brings his hands together in front of his chest in a wide hugging arc, then opens back out under control. Two reps.

### Close-Grip Bench Press — `chest-close-grip-bench-press.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #57 · **History:** Delivered

**Previous prompt:**

> A white woman in her 30s lies on a flat bench pressing a loaded barbell, her hands shoulder-width apart, closer than a normal bench press. Strict side view at bench height. Elbows tucked close to her body, she lowers the bar to her lower chest, then presses it back up over her shoulders. Two reps, starting and ending at lockout.

### Dumbbell Fly — `chest-db-fly.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #63 · **History:** Delivered

**Previous prompt:**

> A Latina woman in her 30s lies on a flat bench holding two dumbbells above her chest, palms facing each other, a soft bend in her elbows. Front view from the foot of the bench, so both arms are visible. Keeping the same elbow bend, she opens her arms wide out to the sides until her hands are level with the bench, then brings them back together above her chest. Two reps.

### Dumbbell Pullover — `chest-db-pullover.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #137 · **History:** Delivered 2026-11-22 (Veo, one take; coach review T141 pending)

**Previous prompt:**

> An East Asian man performs a dumbbell pullover using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Upper back across the bench, one dumbbell held over the chest with both hands. Lower it back behind your head with soft elbows until you feel the stretch. Pull it back over the chest along the same arc. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bending the elbows to turn it into a triceps move; arching the lower back to go deeper.

### Chest Dip — `chest-dip.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #33 · **History:** Review 3 (2026-11-19, user remarks): redone from a bottom start frame; upper arms reach parallel

**Previous prompt:**

> A lean, muscular Black man in his 20s supports himself on parallel dip bars with straight arms. Side view. Leaning slightly forward, he lowers himself until his upper arms are about parallel to the floor, then pushes back up to straight arms. Two reps, no swinging.

### Incline Bench Press — `chest-incline-bench-press.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #55 · **History:** Delivered

**Previous prompt:**

> A Latino man in his 30s lies on a bench set to about 30 degrees, pressing a loaded barbell. Strict side view at bench height. From lockout over his shoulders he lowers the bar to his upper chest, just below the collarbones, elbows about 45 degrees from his body, then presses it back up over his shoulders. Two reps, starting and ending at lockout.

### Incline Push-Up — `chest-incline-push-up.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #34 · **History:** Delivered

**Previous prompt:**

> A Black woman in her 20s performs push-ups with her hands on a flat bench. Side view. Her body stays in one straight line from head to heels; she lowers her chest to the edge of the bench, then pushes back to straight arms. Two reps.

### Machine Chest Press — `chest-machine-chest-press.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #79 · **History:** **Delivered (2026-11-23)**: side view of a plate-loaded machine, first push forward + reversed, 5.75 s; in the library as `machine-chest-press`. Earlier: Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: turned into a fly, not a press

**Previous prompt:**

> A white woman in her 30s sits upright on a matte black seated chest press machine, back against the pad, holding the two handles beside her chest. Side three-quarter view. She presses the handles forward until her arms are straight, then lets them come back slowly beside her chest. Two reps. Her back stays against the pad.

### Pec Deck — `chest-pec-deck.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #70 · **History:** Review 3 (2026-11-19, user remarks): redone as a true chest fly from an arms-wide start frame; the old clip became shoulders-reverse-pec-deck.mp4 (batch 4 #82). Review 4 (2026-11-19): redone with Veo 3.1 Fast; hands meet in front of the chest; sped to 6.8 s. Review 5 (2026-11-19): redone with Veo 3.1 Fast from an arms-stretched-wide start frame; full stretch out and hands meet; sped to 6.8 s. Review 6 (2026-11-19): three-quarter high view; arms stay nearly straight and meet at arm's length in front

**Previous prompt:**

> A Black man in his 40s sits upright on a matte black pec deck machine, his forearms and hands on the two padded arms out to his sides at shoulder height. Front view, so both arms are visible. He brings the padded arms together in front of his chest, squeezes, then lets them open slowly back out to his sides. Two reps. His back stays against the pad.

### Smith Machine Bench Press — `chest-smith-bench-press.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #133 · **History:** Delivered 2026-11-22 (two-picture method; coach review T141 pending)

**Previous prompt:**

> A Black man performs a Smith machine bench press using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bench under the bar so it lands on your lower chest. Unhook, lower the bar to the chest with elbows at about 45 degrees. Press straight up and re-hook at the top. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bench too far forward, bar lands on the neck; bouncing the bar off the chest.

## Back (5)

### Band Pull-Apart — `back-band-pull-apart.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #47 · **History:** Delivered on redo 2 (takes 1–2: one arm moved or arms barely moved; fixed by a T-pose start frame)

**Previous prompt:**

> An athletic Black man in his 20s stands tall holding a matte black resistance band in front of his chest with both hands, arms straight, hands shoulder-width apart. Front view. Keeping his arms straight, he pulls the band apart by moving his hands out to the sides until the band touches his chest and his arms form a T, then slowly lets his hands come back together in front. Two reps. His shoulders stay down.

### Barbell Bent-Over Row — `back-barbell-row.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #4

**Previous prompt:**

> A Black woman in her 30s with short natural hair performs a bent-over barbell row. Side view. Hips hinged back, flat back at about 45 degrees, knees soft. She pulls the bar to her lower ribs, squeezing her shoulder blades, then lowers it to straight arms. Two reps, flat back throughout.

### Pull-Up — `back-pull-up.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #6

**Previous prompt:**

> A muscular Latino man in his 30s hangs from a black pull-up bar with an overhand grip. Front three-quarter view from below. He pulls his chin above the bar, then lowers himself slowly to a full hang. Two reps, no swinging.

### Seated Cable Row — `back-seated-cable-row.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #36 · **History:** Delivered

**Previous prompt:**

> An East Asian woman in her 30s sits at a seated cable row with a V-handle, knees slightly bent, torso upright. Side view. She pulls the handle to her lower ribs, squeezing her shoulder blades together, then lets her arms straighten forward without rounding her back. Two reps.

### Straight-Arm Pulldown — `back-straight-arm-pulldown.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #66 · **History:** Delivered

**Previous prompt:**

> A Black man in his 30s stands facing a cable tower, hinged slightly forward, holding a straight bar attached to the high pulley with straight arms at eye level. Strict side view. Keeping his arms straight, he sweeps the bar down in an arc to his thighs, then lets it rise slowly back to eye level. Two reps. His elbows never bend.

## Shoulders (4)

### Arnold Press — `shoulders-arnold-press.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #83 · **History:** Delivered (2026-11-19) on redo: take 1 had no wrist rotation (plain shoulder press); redo from a palms-facing-in start frame (Nano Banana 2.1) rotates correctly; sped to 6.8 s

**Previous prompt:**

> A South Asian man in his 30s sits on an upright bench holding two dumbbells in front of his shoulders, palms facing him, elbows in front of his body. Front view. As he presses the dumbbells overhead, he turns his wrists so his palms face forward at the top with arms straight. He lowers them back down, turning his palms back toward him, to the start in front of his shoulders. Two reps. Only his wrists and arms turn; his torso stays still and faces the camera.

### Band Face Pull — `shoulders-band-face-pull.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #185 · **History:** Delivered 2026-11-22 (Veo, one take; check: loose band loop hangs below the hands; coach review T141 pending)

**Previous prompt:**

> A white woman performs a band face pull using a dark resistance band. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Band anchored at face height, hands overhand. Pull toward your forehead, elbows high, hands apart. Return slowly. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows dropping; leaning back.

### Cable Lateral Raise — `shoulders-cable-lateral-raise.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #71 · **History:** Delivered

**Previous prompt:**

> A white woman in her 20s stands side-on to a cable tower, holding a handle attached to the low pulley in her far hand, the cable crossing in front of her body, arm straight at her side. Front view, so the raising arm is clearly visible. With a slight bend in the elbow, she raises her arm out to the side up to shoulder height, then lowers it slowly. Two reps with the same arm.

### Push Press — `shoulders-push-press.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #58 · **History:** Review 3 (2026-11-19, user remarks): redone from a locked-out start frame (side view); dip, drive and full lockout

**Previous prompt:**

> An athletic Black man in his 20s stands with a loaded barbell resting on his front shoulders, hands just outside them. Side view, full body. He dips a few centimetres by bending his knees with his torso upright, then drives up through his legs and presses the bar straight overhead to locked arms, then lowers it back to his shoulders. Two reps. His heels stay down at the dip.

## Arms (8)

### Bench Dip — `arms-bench-dip.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #90 · **History:** Delivered (2026-11-19) with Veo 3.1 Fast from a start frame at the hardest point; sped to 6.8 s

**Previous prompt:**

> A white man in his 20s sits on the edge of a flat bench with his hands on the edge beside his hips, fingers forward, then moves his hips off the bench with his legs straight out in front and heels on the floor. Strict side view. Keeping his back close to the bench, he bends his elbows to lower his hips until his upper arms are level with the floor, then pushes back up to straight arms. Two reps.

### Cable Curl — `arms-cable-curl.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #67 · **History:** Delivered

**Previous prompt:**

> A South Asian man in his 20s stands facing a cable tower, holding a straight bar attached to the low pulley with an underhand grip, arms straight. Side view. Elbows pinned to his sides, he curls the bar up to his shoulders, then lowers it slowly to straight arms. Two reps. His body does not rock.

### Concentration Curl — `arms-concentration-curl.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #87 · **History:** Delivered (2026-11-19): start frame made by EDITING an existing batch-3 photo of a woman (new women-led prompts were refused that day); Veo 3.1 Fast; sped to 6.8 s

**Previous prompt:**

> A Black woman in her 30s sits on the end of a flat bench, legs apart, leaning slightly forward, her right elbow braced against the inside of her right thigh, a dumbbell hanging at arm's length. Front three-quarter view. Keeping her elbow on her thigh, she curls the dumbbell up toward her shoulder, then lowers it slowly to a straight arm. Two reps with the right arm only. Her upper arm does not move.

### Dumbbell Skull Crusher — `arms-db-skull-crusher.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #62 · **History:** Delivered on redo 3 (takes 1–3: elbows barely bent or it turned into a press; fixed by a new start frame with the dumbbells beside his head)

**Previous prompt:**

> A Black man in his 40s lies on a flat bench holding a dumbbell in each hand above his chest, arms straight, palms facing each other. Strict side view at bench height. Keeping his upper arms still and pointing at the ceiling, he bends only his elbows to lower the dumbbells beside his head, then straightens his arms back up. Two reps.

### EZ-Bar Skull Crusher — `arms-ez-bar-skull-crusher.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #191 · **History:** Delivered 2026-11-22 (Veo, one take; check: upper arms drift a little; coach review T141 pending)

**Previous prompt:**

> A South Asian woman performs an ez-bar skull crusher using a matte black barbell with black plates, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Lie on the bench, EZ bar over the shoulders, narrow grip. Bend the elbows to lower the bar just behind the forehead. Straighten back up; elbows stay pointed up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows flaring; turning it into a press.

### Rope Pushdown — `arms-rope-pushdown.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #14

**Previous prompt:**

> A toned Black woman in her 20s faces a cable machine holding a rope attachment at chest height for a triceps pushdown. Side three-quarter view. Elbows at her sides, she pushes the rope down and spreads it apart at the bottom, then lets it rise to the start. Two reps.

### Spider Curl — `arms-spider-curl.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #187 · **History:** Delivered 2026-11-22 (Veo, one take; coach review T141 pending)

**Previous prompt:**

> An East Asian man performs a spider curl using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Chest on an incline bench, arms hanging straight down. Curl the dumbbells up without moving the upper arms. Lower all the way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: swinging the arms back; half reps.

### Suspension Biceps Curl — `arms-suspension-curl.mp4`

**What to fix:** _to write_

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

## Legs (13)

### Bodyweight Reverse Lunge — `legs-bodyweight-lunge.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #72 · **History:** Delivered on redo 1 (take 1: feet cropped, too bright)

**Previous prompt:**

> An athletic Black man in his 20s stands tall, hands on his hips. Side view, full body. He steps his right foot back into a reverse lunge, lowering until both knees reach about 90 degrees with his back knee just above the floor and his torso upright, then pushes through his front foot to return to standing. Two reps with the right leg stepping back each time.

### Bodyweight Squat — `legs-bodyweight-squat.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #30 · **History:** Delivered

**Previous prompt:**

> An East Asian man in his 20s performs a bodyweight squat in a dark home-gym corner, arms reaching forward for balance. Front three-quarter view. Feet shoulder-width, he sits down and back until his thighs reach parallel with his chest up, then stands. Two reps.

### Standing Calf Raise — `legs-calf-raise.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #28 · **History:** Delivered

**Previous prompt:**

> A South Asian man in his 30s stands with the balls of his feet on the edge of a low black step, holding a dumbbell in one hand and a rack upright with the other. Side view, framed from the knees down to the hips so the calves are clear. He lowers his heels below the step, then rises onto his toes and pauses at the top. Two slow reps.

### Deficit Deadlift — `legs-deficit-deadlift.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #167 · **History:** Delivered 2026-11-22 (Veo, one take; coach review T141 pending)

**Previous prompt:**

> An East Asian man performs a deficit deadlift using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Stand on a low plate or platform, bar over mid-foot. Hips lower than usual, back flat, push the floor away. Lower the bar to the floor the same way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back to reach the bar; platform too high.

### Dumbbell Step-Up — `legs-dumbbell-step-up.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #60 · **History:** Review 3 (2026-11-19, user remarks): redone on a lower box; box leg straightens and the trailing foot returns flat to the floor each rep. Review 4 (2026-11-19): alternating legs requested but failed 3 times (Omni side view, Veo side view, Veo front view): kept the single-leg clip; cues say do all reps on one leg, then switch. Needs real footage for an alternating version. Review 5 (2026-11-19): now ALTERNATES legs: one front-view right-leg rep from Veo, then the same rep mirrored (left leg), joined with 0.4 s crossfades and sped to 6.7 s. Review 6 (2026-11-19): knee-height box, brisk natural single rep, mirrored to alternate legs, 6.9 s. Review 7 (2026-11-19): mirror seams changed from crossfades (ghosting) to hard cuts while she stands still; 7.0 s

**Previous prompt:**

> A Black woman in her 30s stands facing a sturdy knee-height plyo box, a dumbbell in each hand at her sides, her right foot flat on the box. Side view, full body. She pushes through her right foot to stand up tall on the box, bringing her left foot up beside it, then steps the left foot back down to the floor under control, her right foot staying on the box. Two reps on the same leg.

### Barbell Front Squat — `legs-front-squat.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #24 · **History:** Delivered

**Previous prompt:**

> A strong Black woman in her 30s with her hair in a high bun performs a barbell front squat in a squat rack. The bar rests on the front of her shoulders, elbows high and pointing forward, fingertips under the bar. Side three-quarter view. She squats straight down with an upright torso until her thighs pass parallel, then drives up to standing. Two reps, starting and ending standing tall.

### Hack Squat — `legs-hack-squat.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #93 · **History:** Delivered on redo (2026-11-20): new near-top start frame; the sled carriage now slides down and up the rails with him; Veo 3.1 Fast; sped to 6.8 s

**Previous prompt:**

> A strong Black man in his 30s stands in a matte black hack squat machine, his back flat against the angled back pad and his shoulders under the shoulder pads, feet shoulder-width on the foot plate. Strict side view. He squats down along the machine's angle until his thighs are level with the foot plate, then pushes back up without locking his knees. Two reps. His back stays on the pad.

### Leg Extension — `legs-leg-extension.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #65 · **History:** Delivered on redo 3 (start frame with legs straight) — coach check: lowers only to about 45°, not to vertical shins. Review 4 (2026-11-19): redone with Veo 3.1 Fast; knees bend to about 90° at the bottom and legs lock straight; sped to 6.8 s

**Previous prompt:**

> A white man in his 20s sits on a matte black leg extension machine, back against the pad, the roller pad on the front of his ankles, knees bent at 90 degrees. Strict side view. He straightens both legs until they are level with the floor, squeezes, then lowers slowly back to 90 degrees. Two reps. His hips stay on the seat.

### Lying Leg Curl — `legs-lying-leg-curl.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #29 · **History:** Delivered

**Previous prompt:**

> An athletic Black woman in her 20s lies face down on a matte black leg curl machine, the pad just above her heels. Side view. She curls her heels toward her glutes, hips staying on the pad, then lowers slowly to straight legs. Two reps.

### Single-Leg Romanian Deadlift — `legs-single-leg-rdl.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #171 · **History:** Delivered 2026-11-22 (Veo, one take; coach review T141 pending)

**Previous prompt:**

> A South Asian woman performs a single-leg romanian deadlift using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. One dumbbell in the opposite hand, stand on one leg. Hinge forward as the free leg reaches back, hips square. Stand back up by squeezing the glute. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips opening to the side; rounding the back.

### Smith Machine Romanian Deadlift — `legs-smith-rdl.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #144 · **History:** Delivered 2026-11-22 (two-picture method; coach review T141 pending)

**Previous prompt:**

> A Black woman performs a Smith machine romanian deadlift using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Stand tall holding the bar, feet hip-width under it. Push the hips back and slide the bar down the thighs, knees soft. Stop below the knees when you feel the stretch, then stand up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back to go lower; bending the knees into a squat.

### Sumo Deadlift — `legs-sumo-deadlift.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #54 · **History:** Review 3 (2026-11-19, user remarks): redone from a lockout start frame; full lockout, hips through, bar to the floor

**Previous prompt:**

> A strong Black woman in her 20s stands with a very wide stance, toes turned out, gripping a loaded barbell on the floor with her hands inside her knees, arms straight. Front three-quarter view. With a flat back and chest up, she pushes her knees out and stands up tall with the bar, then lowers it back to the floor the same way. Two reps. Both plates stay the same size and the bar stays straight.

### Dumbbell Walking Lunge — `legs-walking-lunge.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #9

**Previous prompt:**

> A fit South Asian woman in her 30s holds a dumbbell in each hand and performs lunges in place. Side view. She steps forward and lowers until both knees reach about 90 degrees, back knee just above the floor, then pushes back to standing. One rep on each leg, ending where she started.

## Glutes (4)

### Cable Pull-Through — `glutes-cable-pull-through.mp4`

**What to fix:** _to write_ · Coach note 2026-11-19: hinge depth is moderate (go to a torso about 45°, hands between the legs).

**Source:** [batch 4](video-prompts-batch-4.md) #96 · **History:** Delivered (2026-11-19): start frame made by EDITING an existing batch-3 photo of a woman (new women-led prompts were refused that day); Veo 3.1 Fast; sped to 6.8 s — coach check: hinge depth is moderate

**Previous prompt:**

> A white woman in her 30s stands facing away from a cable tower, feet wider than her hips, holding a rope attached to the low pulley between her legs with both hands. Strict side view. With a flat back and soft knees, she hinges at the hips so the rope travels back between her legs, then drives her hips forward to stand tall, squeezing her glutes, the rope ending in front of her hips. Two reps. Her arms stay straight; the hips do the work.

### Dumbbell Curtsy Lunge — `glutes-curtsy-lunge.mp4`

**What to fix:** _to write_

**Source:** [batch 6](video-prompts-batch-6.md) #198 · **History:** Delivered 2026-11-22 (Veo, one take; check: moderate depth; coach review T141 pending)

**Previous prompt:**

> A Black woman performs a dumbbell curtsy lunge using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: front view, full body in frame. Dumbbells at your sides, feet hip-width. Step one leg back and across behind the other, then lower. Push through the front foot to return; switch sides. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: front knee caving in; twisting the shoulders.

### Barbell Hip Thrust — `glutes-hip-thrust.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #17

**Previous prompt:**

> A strong Black woman in her 30s sits with her upper back against a flat bench, a padded barbell across her hips, for a barbell hip thrust. Side view. Feet flat, she drives her hips up until her torso and thighs form a straight line, pauses briefly at the top, then lowers. Two reps.

---

### Kettlebell Swing — `glutes-kettlebell-swing.mp4`

**What to fix:** _to write_

**Source:** [batch 2](video-prompts-batch-2.md) #45 · **History:** Delivered

**Previous prompt:**

> A Black man in his 30s performs a two-handed kettlebell swing with a black kettlebell. Strict side view. He hinges at the hips with a flat back, swinging the kettlebell between his legs, then snaps his hips forward so it floats to chest height with straight arms. Two reps, the hips driving the movement, not the arms.

## Core (5)

### Ab Wheel Rollout — `core-ab-wheel-rollout.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #77 · **History:** Delivered on redo 3 (start frame fully rolled out; lead recast from a white man to a Black man in the redo prompt)

**Previous prompt:**

> A Black man in his 30s with dark skin and a short beard is at the far end of an ab wheel rollout on a dark mat: knees on the mat, arms stretched straight forward past his head holding a matte black ab wheel on the floor far in front of him, body long and low, back flat. Strict side view at floor level. Keeping his back flat and his knees on the mat, he pulls the wheel slowly back until it is under his shoulders, then rolls it far forward again until he is fully stretched out. Two reps. Ends fully stretched out, as it started. (Redo 3 prompt: starting at full extension is what made the wheel travel; earlier takes that started kneeling only rolled a few centimetres.)

---

### Cable Crunch — `core-cable-crunch.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #68 · **History:** Review 3 (2026-11-19, user remarks): redone kneeling an arm's length back; cable runs in front of her head; elbows reach the thighs. Review 4 (2026-11-19): redone with Veo 3.1 Fast from a deeper start frame; head curls down close to the mat; sped to 6.8 s

**Previous prompt:**

> A Black woman in her 20s kneels facing a cable tower, holding a rope attached to the high pulley beside her head with both hands. Strict side view. Keeping her hips still, she curls her torso down, bringing her elbows toward her knees, then rises slowly back to upright kneeling. Two reps. Her hips do not move back and forth.

### Reverse Crunch — `core-reverse-crunch.mp4`

**What to fix:** _to write_

**Source:** [batch 3](video-prompts-batch-3.md) #46 · **History:** Delivered

**Previous prompt:**

> A Black woman in her 30s lies on her back on a dark mat, arms flat at her sides, knees bent at 90 degrees above her hips with both legs together. Strict side view at floor level. Keeping her knees together and her arms still, she curls her hips up off the mat, bringing her knees toward her chest, then lowers her hips slowly back to the mat with her knees still above her hips. Two reps, starting and ending in the same position. Her head stays on the mat.

### Russian Twist — `core-russian-twist.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #99 · **History:** **Delivered (2026-11-23)**: switched to bodyweight, hands clasped (Veo splits any dumbbell), mirrored end frame, 5.25 s; in the library as `russian-twist`. Earlier: Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: no rotation (mirror plan: one twist to the right, then mirrored)

**Previous prompt:**

> A Black woman in her 30s sits on a dark mat, knees bent and heels on the floor, leaning back to about 45 degrees with a straight back, holding one dumbbell with both hands in front of her chest. Front view, so both sides of her body are visible. She turns her shoulders and chest to her right, bringing the dumbbell beside her right hip, then turns back through the centre to her left hip, and returns to the centre. Two slow turns each side. Her hips and knees stay still; only her shoulders and chest turn.

### Sit-Up — `core-sit-up.mp4`

**What to fix:** _to write_

**Source:** [batch 4](video-prompts-batch-4.md) #98 · **History:** **Delivered (2026-11-22)**: two-picture method, last clean rep looped; in the library as `sit-up`. Earlier: Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: small movement, never lies back

**Two-picture prompts used:**

**Picture A** (lying flat):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A South Asian woman in her 20s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, lying FLAT on her back on a dark mat: shoulder blades and the back of her head resting on the mat, knees bent, feet flat on the mat, arms crossed over her chest. Strict side view at floor level, camera close so she fills most of the frame, with empty space above her. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, mat, camera, framing and lighting exactly. Change only her pose: she is sitting FULLY UPRIGHT at the top of a sit-up, torso vertical, chest close to her bent knees, feet still flat on the mat in the same place, arms still crossed over her chest.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth sit-up: from lying flat, she curls her head, shoulders and back off the mat and sits all the way up until her torso is upright. Feet stay flat on the mat in the same place, arms stay crossed. Steady, even speed from the first frame to the last frame. Silent video. Avoid: feet lifting, using the hands, jerky motion.
```

**Previous prompt:**

> A South Asian woman in her 20s lies on her back on a dark mat, knees bent, feet flat and anchored, arms crossed over her chest. Strict side view at floor level. She curls all the way up until her chest is near her knees, then lowers her back slowly to the mat. Two reps. Her feet stay on the floor.

## Screen clip (1)

### Form-check screen clip — `hero-formcheck.mp4`

**What to fix:** _to write_

**Source:** [batch 1](video-prompts.md) #23

**Previous prompt:**

> An East Asian man in his 30s performs one bodyweight squat facing a phone propped on the floor in front of him, its camera pointing at him. Front three-quarter view, full body. The phone has no visible brand.

---
