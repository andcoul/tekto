# Videos to generate (updated 2026-11-23)

Every clip that does not exist yet, with its latest prompt. **All are generated with AI** (no filming in this version, decision 2026-11-23). Clips that exist but need a redo after the human review are in [`videos-to-fix.md`](videos-to-fix.md). The batch files keep the history of each take.

| Part | Clips | What |
|---|---|---|
| [1 · Redos](#1--redos-5) | 5 | Batch 4 clips that never passed |
| [2 · New exercises](#2--new-exercises-51) | 51 | Batch 6: 7 easier first, then 44 harder in Veo |
| [3 · Second angles](#3--second-angles-31) | 31 | Side or 45° view of the form-check lifts (needs T155 to show in the app) |
| **Total** | **87** | |

The library has 108 exercises; parts 1 and 2 add 56, which makes **164** (FR-013 asks for at least 150).

## Before you start

### Settings

- 9:16 vertical, 1080×1920 if possible (at least 720×1280).
- 5 seconds (4–6 is fine), 24 or 30 fps.
- Lowest motion setting, with the camera locked.
- MP4 (H.264), saved with the exact file name from the tracker.
- Check before saving:
  - same person throughout;
  - the first and last frames match;
  - the form looks right: the bar path is clear and the plates don't change size;
  - there's no text or logo.

### Base style (paste first, every time)

> Cinematic vertical 9:16 fitness footage, photoreal, shot on a 35mm lens at chest height, locked-off tripod camera with no camera movement. A dark, moody premium gym: near-black charcoal background (#0F1014) with soft haze. Lighting is a warm key light on the athlete's face and body, plus a cool pale-blue rim light (#9DB8FF) outlining the silhouette, keeping deep skin tones rich, detailed and well exposed against the dark background. Fitted gym clothing in black, charcoal or slate grey. Matte black equipment. Calm, controlled, slow tempo. Seamless loop: the final frame matches the first frame. Single athlete, no other people. No text, no logos, no brand marks, no watermarks.

### Negative prompt

> text, captions, logos, brand names, watermark, yellow, red, neon, extra limbs, extra fingers, distorted hands, warped barbell, bending bar, morphing weights, face changing, camera shake, zoom, cuts, crowd, mirror reflections, rounded lower back, knees caving inward, jerky motion, slow motion blur, overexposed skin, underexposed face

**Machine clips add:** "brand plate, logo on the machine, chrome, colourful upholstery, weight stack numbers".

---

### Methods that fixed hard clips

- **Two pictures (start and end):** picture A at one end of the move, made from text; picture B by **editing A**, so the person, clothes, equipment and light stay identical; then video with Start = A and End = B. Veo has to travel the full range because both ends are fixed. The clip is one half-rep; it becomes a loop by playing it forward, then reversed.
- **Side view of a real machine**, made from a reference photo of a commercial machine (machine chest press, 2026-11-23).
- **First rep forward plus reversed**, so the return is exact and the load moves with the rep.
- **Drop the prop Veo breaks** when the exercise allows it (Russian twist done as bodyweight: Veo splits any dumbbell).
- **Mirror** for alternating or one-sided moves: generate one side, then flip it.
- **Small moves:** a closer crop so the range is clearly visible.
- **Women-led prompts refused?** Make the start picture by editing an existing photo of a woman.

**Every clip with equipment** adds to the negative prompt: "weights not moving, weight stack frozen, load out of sync with the rep, invented or impossible equipment, parts detached from the machine". **Smith machine** adds: "bar tilting, bar leaving the rails, rails bending". **Suspension** adds: "straps tangling, extra straps".

**Rules (user review 2026-11-22):** real equipment only, every part attached to its frame; the load moves with every rep and stays in frame.

## When a take passes

1. Download it at 1080p, name it exactly as below, and put it in `design/models test videos/incoming/` for review.
2. After the review, move it to `design/videos/Passed/` and run `cd content/videos && node ingest.js`.
3. **Redo:** write the exercise entry and EN/FR captions in `content/exercises/exercises.json` and map it in `content/videos/name-map.json`.
   **Batch 6:** write `captions/<slug>_en.vtt` and `_fr.vtt` from the cues, then `cd content/exercises && node promote.js <slug>` (the exercise data is already in `pending-batch-6.js`).
   **Second angle:** wait for T155 (the `sides` map that fills `video_side_url`).
4. `cd content/exercises && node record-review.js`, then `node --test` in `content/exercises/` and `content/videos/`.
5. Delete its section from this file.

---

## 1 · Redos (5)

Batch 4 clips that failed every try. Machines and an alternating move: harder in Veo, so start with the method given.

### Upright Row — `shoulders-upright-row.mp4`

**Lead and first prompt:** batch 4, #84. **What failed:** Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: she squats and the bar tilts

**How to try next:** Review the candidate in `models test videos/shoulders-upright-row-candidate.mp4` first. Otherwise: side three-quarter view, legs straight and still, bar stays level, elbows lead up to shoulder height.

**Prompt:**

> A Black woman in her 20s stands tall holding a barbell in front of her thighs with an overhand grip, hands shoulder-width apart. Front three-quarter view. Leading with her elbows, she pulls the bar straight up along her body to just below chest height, elbows no higher than her shoulders, then lowers it slowly to her thighs. Two reps. The bar stays close to her body.

### Assisted Dip — `arms-assisted-dip.mp4`

**Lead and first prompt:** batch 4, #91. **What failed:** Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: almost no movement

**How to try next:** Two pictures: A at the bottom (upper arms parallel, knees on the pad), B at lockout. Side view of a real assisted dip/pull-up machine; the counterweight stack moves with every rep.

**Prompt:**

> A Black woman in her 40s kneels on the padded platform of a matte black assisted dip machine, gripping the two dip handles with straight arms, torso upright. Strict side view. She bends her elbows to lower her body until her upper arms are level with the floor, the platform moving down with her, then presses back up to straight arms. Two reps. Her elbows stay pointing back.

### Seated Calf Raise — `legs-seated-calf-raise.mp4`

**Lead and first prompt:** batch 4, #94. **What failed:** To do — edited start frame is weak (a bench, not a calf raise machine); not animated

**How to try next:** New picture A of a real seated calf-raise machine (knee pad over the thighs, balls of the feet on the block, heels low), B with heels high. Side view.

**Prompt:**

> An East Asian woman in her 30s sits on a matte black seated calf raise machine, the knee pad resting on her lower thighs, the balls of her feet on the foot bar with her heels hanging off. Strict side view, close enough to see her ankles clearly. She lowers her heels below the bar, then rises as high as she can onto the balls of her feet, and lowers again. Two reps. Her knees stay at 90 degrees.

### Hip Abduction Machine — `glutes-hip-abduction.mp4`

**Lead and first prompt:** batch 4, #95. **What failed:** Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: knees barely move

**How to try next:** Two pictures: A knees together, B knees pushed wide (about 45° each side) against the pads. Straight-on view of a real hip abduction machine.

**Prompt:**

> A Black woman in her 20s sits upright on a matte black hip abduction machine, back against the pad, the outside of her knees against the two leg pads, knees together. Front view, so both legs are visible. She pushes her knees out to the sides against the pads as wide as she can, holds, then lets them come back together slowly. Two reps. Her back stays against the pad.

### Mountain Climber — `core-mountain-climber.mp4`

**Lead and first prompt:** batch 4, #100. **What failed:** Redo — start frame made by editing a batch-3 woman photo (2026-11-19), but the Veo take failed: the leg kicks out sideways

**How to try next:** Generate one knee drive (right knee to chest, then back), then mirror it for the left side. Front three-quarter view, slow tempo.

**Prompt:**

> A Latina woman in her 20s holds a high plank on a dark mat, hands under her shoulders, body in one straight line. Strict side view at floor level. Slowly and with control, she brings her right knee forward under her chest, then returns it to the plank. Then she brings her left knee forward under her chest and returns it. One rep each side at a slow tempo. Her hips stay level with her shoulders.

*Fallback for 100:* if the alternating legs fail after two tries, generate `core-plank-knee-tuck.mp4` instead, numbered 101, and mark 100 *Dropped*. It is the same plank, with one knee tucked under the chest and returned, using the same leg twice. Add it to the tracker and the name map.

---

---

## 2 · New exercises (51)

Batch 6 (modern gym equipment). The cues, muscles, equipment and variations are in `content/exercises/pending-batch-6.js`.

### Easier, do first (7)

#### 140 · Smith Machine Incline Press — `chest-smith-incline-press.mp4`

Slug `smith-incline-press` · smith machine, bench · lead: Black man

> A Black man performs a Smith machine incline press using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Incline bench under the bar so it lands on your upper chest. Unhook and lower the bar to the upper chest, elbows at about 45 degrees. Press straight up and re-hook at the top. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bench set so the bar lands on the neck; lifting the hips off the bench.

#### 141 · Smith Machine Close-Grip Bench Press — `arms-smith-close-grip-bench.mp4`

Slug `smith-close-grip-bench-press` · smith machine, bench · lead: South Asian woman · **Earlier tries:** Skipped: image edit would not make the lockout picture

> A South Asian woman performs a Smith machine close-grip bench press using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Hands shoulder-width on the bar, bench set for the lower chest. Lower the bar with the elbows tucked close to the body. Press up until the arms are straight. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hands too close together; elbows flaring out.

#### 143 · Smith Machine Bent-Over Row — `back-smith-row.mp4`

Slug `smith-bent-over-row` · smith machine · lead: Black man · **Earlier tries:** Failed 2026-11-22: stands up and shrugs instead of rowing

> A Black man performs a Smith machine bent-over row using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bar at knee height, hinge forward with a flat back, overhand grip. Row the bar to the lower ribs. Lower until the arms are straight; the torso stays still. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: standing up as you pull; rounding the back.

#### 145 · Smith Machine Split Squat — `legs-smith-split-squat.mp4`

Slug `smith-split-squat` · smith machine · lead: white woman · **Earlier tries:** Failed 2026-11-22: bar tilts steeply

> A white woman performs a Smith machine split squat using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bar across the upper back, long split stance under the bar. Lower straight down until the back knee nearly touches the floor. Push through the front foot to rise. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: front heel lifting; front knee caving in.

#### 146 · Smith Machine Hip Thrust — `glutes-smith-hip-thrust.mp4`

Slug `smith-hip-thrust` · smith machine, bench · lead: Black man · **Earlier tries:** Failed 2026-11-22: bar floats away from the hips

> A Black man performs a Smith machine hip thrust using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Upper back on the bench, bar padded across the hips, feet flat. Drive the hips up until the body is level from shoulders to knees. Lower slowly; chin stays tucked. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: arching the lower back at the top; pushing through the toes.

#### 148 · Smith Machine Calf Raise — `legs-smith-calf-raise.mp4`

Slug `smith-calf-raise` · smith machine · lead: Black woman

> A Black woman performs a Smith machine calf raise using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bar across the upper back, balls of the feet on a plate or step. Rise as high as you can onto the toes and hold for a second. Lower the heels below the step for a full stretch. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bouncing at the bottom; bending the knees.

#### 168 · Nordic Hamstring Curl — `legs-nordic-curl.mp4`

Slug `nordic-hamstring-curl` · bodyweight, machine · lead: Black woman

> A Black woman performs a nordic hamstring curl using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Kneel with the ankles locked under the pad. Lower the body forward as slowly as you can, hips straight. Catch yourself with the hands and pull back up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bending at the hips; dropping fast.

### Harder in Veo (44)

Machines, cables, landmine, suspension, adduction, stepping lunges, small or alternating moves. Several already failed; use the methods above and expect retakes.

#### 134 · Incline Machine Press — `chest-incline-machine-press.mp4`

Slug `incline-machine-press` · machine · lead: Black woman

> A Black woman performs an incline machine press using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: front three-quarter view, full body in frame. Seat set so the handles start level with your upper chest. Press up and forward until the arms are long, without locking. Lower slowly until you feel a stretch across the chest. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: shoulders rolling forward off the pad; cutting the range short at the bottom.

#### 135 · Low-to-High Cable Fly — `chest-low-to-high-cable-fly.mp4`

Slug `low-to-high-cable-fly` · cable · lead: white woman

> A white woman performs a low-to-high cable fly using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Handles on the low pulleys, one step forward, slight bend in the elbows. Sweep the hands up and together to chin height. Lower back along the same arc with control. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bending the elbows into a press; shrugging at the top.

#### 138 · Suspension Push-Up — `chest-suspension-push-up.mp4`

Slug `suspension-push-up` · suspension, bodyweight · lead: Black woman

**Two-picture prompts** (latest):

**Picture A** (arms straight):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A Black woman in her 30s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, at the TOP of a suspension push-up: facing away from the anchor, body leaning forward in one straight line at about 45 degrees, feet on the floor, arms straight in front of her chest, each hand gripping one handle of black suspension trainer straps that hang from one anchor point high above and behind her. Her hands never touch the floor. Strict side view, whole body, both straps and the anchor in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, straps, anchor, camera, framing and lighting exactly, and her feet in exactly the same place. Change only her arms and torso: she is at the BOTTOM of the push-up, elbows bent, hands still gripping the strap handles beside her chest, her chest lowered forward between the handles, body still one straight line. Her hands do not touch the floor.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth suspension push-up descent: she bends her elbows and lowers her chest forward between the strap handles, body staying one straight line. Both hands keep gripping the handles the whole time and never touch the floor. Feet stay in place, straps stay on the same anchor. Steady, even speed. Silent video. Avoid: letting go of a handle, hand on the floor, hips sagging.
```

**First prompt:**

> A Black woman performs a suspension push-up using black suspension trainer straps anchored overhead. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Hands in the handles, body leaning forward in a straight line. Lower the chest between the handles, elbows at 45 degrees. Press back up without letting the straps swing out. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips sagging; straps drifting wide at the bottom.

#### 139 · Single-Arm Cable Press — `chest-single-arm-cable-press.mp4`

Slug `single-arm-cable-press` · cable · lead: Latina woman

> A Latina woman performs a single-arm cable press using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front three-quarter view, full body in frame. Pulley at chest height, stand facing away in a split stance. Press the handle straight forward without twisting the hips. Return slowly until the hand is beside the chest. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rotating the torso to push; letting the elbow rise above the shoulder.

#### 147 · Smith Machine Reverse Lunge — `legs-smith-reverse-lunge.mp4`

Slug `smith-reverse-lunge` · smith machine · lead: East Asian man

> An East Asian man performs a Smith machine reverse lunge using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bar across the upper back, feet together under the bar. Step one foot back and lower until the back knee nearly touches the floor. Push through the front foot to bring the feet together again. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: stepping too short; leaning forward.

#### 149 · Smith Machine Shrug — `back-smith-shrug.mp4`

Slug `smith-shrug` · smith machine · lead: Latina woman

> A Latina woman performs a Smith machine shrug using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: front view, full body in frame. Stand tall holding the bar at arm's length, hands just outside the hips. Lift the shoulders straight up toward the ears. Hold one second, then lower all the way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rolling the shoulders; bending the elbows.

#### 151 · Assisted Pull-Up Machine — `back-assisted-pull-up.mp4`

Slug `assisted-pull-up` · machine · lead: South Asian woman

> A South Asian woman performs an assisted pull-up machine using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: front view, full body in frame. Knees on the pad, hands on the wide handles. Pull your chest up toward the handles, elbows driving down. Lower slowly until the arms are long. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: dropping fast at the bottom; shrugging the shoulders to the ears.

#### 152 · Chest-Supported Dumbbell Row — `back-chest-supported-db-row.mp4`

Slug `chest-supported-dumbbell-row` · dumbbell, bench · lead: Black woman · **Earlier tries:** Failed twice: becomes a front raise

**Two-picture prompts** (latest):

**Picture A** (arms hanging):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A Black woman in her 30s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, lying chest-down on a black bench set to a 30 degree incline, feet on the floor behind it, arms hanging STRAIGHT DOWN below the bench, each hand holding a matte black dumbbell near the floor. Strict side view, whole body, bench and dumbbells in frame. Low-key photo with a deep navy-blue ambient tone, but a strong warm key light on her arms, back and the dumbbells so they are clearly visible. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, bench, dumbbells, camera, framing and lighting exactly, chest still on the pad. Change only her arms: elbows pulled up high behind her back, the dumbbells held beside her lower ribs.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth chest-supported row: she pulls both dumbbells straight up from below the bench to her ribs, elbows driving back. The dumbbells move straight up, never along her body. Chest stays on the pad, legs still. Steady, even speed. Silent video. Avoid: chest lifting, dumbbells sliding along the body.
```

**First prompt:**

> A Black woman performs a chest-supported dumbbell row using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Chest on an incline bench, dumbbells hanging straight down. Row both elbows back until the dumbbells reach your ribs. Lower until the arms are straight; chest stays on the pad. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: lifting the chest off the bench; shrugging instead of rowing.

#### 153 · Chest-Supported Machine Row — `back-machine-row.mp4`

Slug `machine-row` · machine · lead: Black man

> A Black man performs a chest-supported machine row using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Chest against the pad, handles at arm's length. Pull the handles back until the elbows pass the body. Return slowly; chest stays on the pad. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning back to finish the rep; letting the weight stack slam.

#### 154 · T-Bar / Landmine Row — `back-landmine-row.mp4`

Slug `landmine-row` · barbell · lead: Black woman

> A Black woman performs a t-bar / landmine row using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. One end of the bar in a landmine or a corner; straddle the bar, hinge forward. Hold just under the plates with both hands, back flat. Row the plates to your chest, then lower until the arms are straight. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back; standing up taller each rep.

#### 155 · Single-Arm Cable Row — `back-single-arm-cable-row.mp4`

Slug `single-arm-cable-row` · cable · lead: white woman

> A white woman performs a single-arm cable row using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front three-quarter view, full body in frame. Pulley at waist height, split stance, one handle in one hand. Row the elbow back past the ribs without twisting. Let the arm reach forward fully before the next rep. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: turning the torso to pull; short reach at the front.

#### 156 · Suspension Row — `back-suspension-row.mp4`

Slug `suspension-row` · suspension, bodyweight · lead: Black man · **Earlier tries:** Failed twice (manual, 2026-11-22): arms stay almost straight

**Two-picture prompts** (latest):

**Picture A** (arms straight, leaning back):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A muscular Black man in his 30s in a fitted black t-shirt and black shorts at the BOTTOM of a suspension row: hanging back from the two handles of black suspension trainer straps that hang from one anchor point high above, arms completely straight, body leaning back at about 45 degrees in one straight line from heels to head, heels on the floor. Strict side view, whole body, both straps and the anchor in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same man, clothes, straps, anchor, camera, framing and lighting exactly, and his heels in exactly the same place on the floor. Change only his pose: he has pulled his chest up to the handles, elbows bent far behind his back, his body now more upright (about 70 degrees) but still one straight line from heels to head.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth suspension row: from hanging with straight arms, he pulls his chest up to the handles, elbows driving back, his whole body rising as one straight plank. Heels stay in the same place, the straps stay on the same anchor and stay taut. Steady, even speed. Silent video. Avoid: hips bending, feet moving, straps detaching.
```

**First prompt:**

> A Black man performs a suspension row using black suspension trainer straps anchored overhead. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Hold the handles, lean back with the body in a straight line. Pull the chest up to the handles, elbows close to the sides. Lower until the arms are straight; keep the hips up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips dropping; pulling with the neck forward.

#### 158 · Half-Kneeling Single-Arm Pulldown — `back-half-kneeling-pulldown.mp4`

Slug `half-kneeling-cable-pulldown` · cable · lead: Black woman

> A Black woman performs a half-kneeling single-arm pulldown using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Kneel on one knee beside a high pulley, handle in the far hand. Pull the elbow down to your side, ribs down. Let the arm rise fully overhead before the next rep. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning away from the cable; pulling with the biceps only.

#### 159 · Dumbbell Shrug — `back-db-shrug.mp4`

Slug `dumbbell-shrug` · dumbbell · lead: Latina woman · **Earlier tries:** Failed 2026-11-22: turned into lateral raises

> A Latina woman performs a dumbbell shrug using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: front view, full body in frame. Stand tall, dumbbells at your sides. Lift the shoulders straight up toward the ears. Hold one second, then lower all the way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rolling the shoulders in circles; bending the elbows.

#### 162 · Pendulum Squat — `legs-pendulum-squat.mp4`

Slug `pendulum-squat` · machine · lead: Black woman

> A Black woman performs a pendulum squat using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Back on the pad, shoulders under the pads, feet mid-platform. Sink down as the pad swings until the knees are deeply bent. Drive back up without locking the knees. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: heels lifting off the platform; bouncing out of the bottom.

#### 163 · Belt Squat — `legs-belt-squat.mp4`

Slug `belt-squat` · machine · lead: Black man

> A Black man performs a belt squat using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Belt around the hips, feet on the platform, hands on the rails. Squat straight down with the chest up. Stand back up through the whole foot. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: pulling yourself up with the arms; knees caving in.

#### 164 · Single-Leg Leg Extension — `legs-single-leg-extension.mp4`

Slug `single-leg-leg-extension` · machine · lead: Black woman

> A Black woman performs a single-leg leg extension using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Sit back, one ankle behind the roller. Straighten the leg fully and squeeze for a second. Lower slowly to a bent knee. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: swinging the weight up; hips lifting off the seat.

#### 165 · Barbell Reverse Lunge — `legs-barbell-reverse-lunge.mp4`

Slug `barbell-reverse-lunge` · barbell · lead: white woman · **Earlier tries:** Failed 2026-11-22: never steps, stays in split stance

> A white woman performs a barbell reverse lunge using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: front three-quarter view, full body in frame. Bar on the upper back, feet hip-width. Step back and lower until the back knee nearly touches the floor. Push through the front foot to step back up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: front knee caving in; leaning far forward.

#### 170 · Landmine Squat — `legs-landmine-squat.mp4`

Slug `landmine-squat` · barbell · lead: Black man

> A Black man performs a landmine squat using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: front three-quarter view, full body in frame. Hold the end of the bar at your chest, feet shoulder-width. Squat down between the knees, chest up. Stand up as the bar rises along its arc. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: letting the bar pull you forward; heels lifting.

#### 172 · Cossack Squat — `legs-cossack-squat.mp4`

Slug `cossack-squat` · bodyweight · lead: Black woman · **Earlier tries:** Failed (manual): kicks the leg up

**Two-picture prompts** (latest):

**Picture A** (standing wide):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A Black woman in her 30s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, standing tall in a very wide stance, feet about twice shoulder-width, toes slightly out, hands clasped in front of her chest. Straight-on front view, whole body with space at both sides. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, camera, framing and lighting exactly, and both feet in exactly the same place. Change only her pose: she sits deep into her bent RIGHT leg (the leg on the left of the picture), her LEFT leg straight out to the side with the heel on the floor and toes pointing up, chest up, hands still clasped in front of her chest.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth cossack squat to her right: she shifts her hips over the right foot and sits down deep into the right leg while the left leg straightens with toes pointing up. Feet never move. Steady, even speed. Silent video. Avoid: feet moving, the other side, heel lifting.
```

**First prompt:**

> A Black woman performs a cossack squat. Camera: front view, full body in frame. Very wide stance, toes slightly out. Shift to one side and sit into that hip; the other leg stays straight, toes up. Push back to the middle and repeat on the other side. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: heel of the bent leg lifting; rounding forward.

#### 173 · Hip Adduction Machine — `legs-hip-adduction.mp4`

Slug `hip-adduction-machine` · machine · lead: Black man

> A Black man performs a hip adduction machine using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: front view, full body in frame. Sit back, pads on the inside of the knees, legs open. Squeeze the knees together. Open slowly until you feel a stretch. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: letting the pads snap open; leaning forward.

#### 174 · Hip Adduction Machine, Leaning Forward — `legs-hip-adduction-lean.mp4`

Slug `hip-adduction-lean-forward` · machine · lead: Black woman

> A Black woman performs a hip adduction machine, leaning forward using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: front view, full body in frame. Sit on the edge of the seat and lean the chest forward, hands on the handles, back flat. Squeeze the knees together; the lean shifts the work to the upper inner thigh. Open slowly until you feel the stretch. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back; bouncing the pads together.

#### 175 · Standing Cable Hip Adduction — `legs-cable-hip-adduction.mp4`

Slug `cable-hip-adduction` · cable · lead: white woman

> A white woman performs a standing cable hip adduction using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Ankle strap on the near leg, low pulley at your side, hold the frame. Pull the leg in and across in front of the standing leg. Let it return slowly out to the side. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning the torso; swinging the leg.

#### 176 · Band Hip Adduction — `legs-band-hip-adduction.mp4`

Slug `band-hip-adduction` · bands · lead: Black man

> A Black man performs a band hip adduction using a dark resistance band. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Band anchored low at your side, looped around the near ankle. Pull the leg in past the standing leg. Return slowly against the band. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: twisting the hips; letting the band snap back.

#### 177 · Side-Lying Hip Adduction — `legs-side-lying-adduction.mp4`

Slug `side-lying-adduction` · bodyweight · lead: East Asian man

> An East Asian man performs a side-lying hip adduction. Camera: front view, full body in frame. Lie on your side, top foot planted in front of the bottom knee. Lift the straight bottom leg as high as you can. Lower slowly without resting it. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rolling the hips back; bending the working knee.

#### 178 · Copenhagen Plank — `legs-copenhagen-plank.mp4`

Slug `copenhagen-plank` · bodyweight, bench · lead: Black woman

> A Black woman performs a copenhagen plank using a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Side plank on the forearm, top leg resting on the bench, bottom leg free. Lift the hips and bring the bottom leg up to meet the bench. Hold, then lower with control. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips sagging; shoulder shrugging toward the ear.

#### 179 · Machine Shoulder Press — `shoulders-machine-press.mp4`

Slug `machine-shoulder-press` · machine · lead: Latina woman

> A Latina woman performs a machine shoulder press using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Seat set so the handles start at shoulder height. Press up until the arms are long, without locking. Lower back to shoulder height. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: arching off the backrest; half reps at the top.

#### 180 · Landmine Press — `shoulders-landmine-press.mp4`

Slug `landmine-press` · barbell · lead: Black man

> A Black man performs a landmine press using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: front three-quarter view, full body in frame. Hold the end of the bar at your shoulder in one hand, split stance. Press up and forward along the bar's arc until the arm is long. Lower back to the shoulder. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning back to press; twisting the hips.

#### 181 · Cable Y-Raise — `shoulders-cable-y-raise.mp4`

Slug `cable-y-raise` · cable · lead: South Asian woman

> A South Asian woman performs a cable y-raise using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Low pulleys crossed, one handle in each hand. Raise the arms up and out into a Y above the head. Lower slowly to the hips. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: shrugging up; swinging the torso.

#### 182 · Cable Rear Delt Fly — `shoulders-cable-rear-delt-fly.mp4`

Slug `cable-rear-delt-fly` · cable · lead: Black woman

> A Black woman performs a cable rear delt fly using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: straight behind, full body in frame. Pulleys at shoulder height, cables crossed, arms in front. Open the arms wide to a T, elbows soft. Return slowly until the hands cross. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: pulling with the elbows bent; leaning back.

#### 183 · Machine Lateral Raise — `shoulders-machine-lateral-raise.mp4`

Slug `machine-lateral-raise` · machine · lead: Black man

> A Black man performs a machine lateral raise using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: front view, full body in frame. Seat set so the shoulders line up with the pivots, arms against the pads. Raise the arms out to shoulder height. Lower slowly. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: shrugging; letting the weight drop.

#### 186 · Behind-the-Body Cable Curl — `arms-behind-body-cable-curl.mp4`

Slug `behind-body-cable-curl` · cable · lead: Black man

> A Black man performs a behind-the-body cable curl using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: side view, full body in frame. Low pulley behind you, step forward so the arm starts behind the body. Curl the handle up; the elbow stays back. Lower slowly until the arm is long. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbow swinging forward; short range.

#### 188 · Machine Preacher Curl — `arms-machine-preacher-curl.mp4`

Slug `machine-preacher-curl` · machine · lead: Black woman

> A Black woman performs a machine preacher curl using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Upper arms flat on the pad, handles at arm's length. Curl up until the forearms are vertical. Lower slowly, stopping just short of locking. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: lifting the elbows off the pad; dropping the weight.

#### 189 · Cable Overhead Triceps Extension — `arms-cable-overhead-extension.mp4`

Slug `cable-overhead-triceps-extension` · cable · lead: Latina woman

> A Latina woman performs a cable overhead triceps extension using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: side view, full body in frame. Facing away from a low pulley, rope behind your head, split stance. Straighten the arms forward and up; elbows stay pointed ahead. Bend back until you feel the stretch. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows flaring wide; arching the back.

#### 190 · Dumbbell Kickback — `arms-db-kickback.mp4`

Slug `dumbbell-kickback` · dumbbell, bench · lead: Black man · **Earlier tries:** Failed 3 times: the whole arm swings

**Two-picture prompts** (latest):

**Picture A** (forearm hanging):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A muscular Black man in his 30s in a fitted black t-shirt and black shorts KNEELING with his left knee and left hand on a flat black bench, torso flat and parallel to the floor, right foot on the floor; his right upper arm is pressed along his side parallel to the floor and his right forearm hangs straight DOWN holding a matte black dumbbell. Strict side view, whole body, bench and dumbbell in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same man, clothes, bench, dumbbell, camera, framing and lighting exactly. Change only his right forearm: the elbow is now fully straight, the forearm pointing straight back in line with the upper arm, the dumbbell behind his hip. His right upper arm stays exactly where it is, pressed along his side.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth triceps kickback: only the right forearm moves, swinging back until the arm is straight. The right upper arm, the torso, the left knee and left hand do not move. Steady, even speed. Silent video. Avoid: the whole arm moving, the body standing up.
```

**First prompt:**

> A Black man performs a dumbbell kickback using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. One hand and knee on the bench, upper arm along your side. Straighten the arm back until it is fully long. Bend back to 90 degrees; the upper arm stays still. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: upper arm dropping; swinging the dumbbell.

#### 193 · Rope Hammer Curl — `arms-cable-hammer-curl.mp4`

Slug `cable-hammer-curl` · cable · lead: Black man

> A Black man performs a rope hammer curl using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Rope on a low pulley, palms facing each other. Curl the rope up, elbows pinned to your sides. Lower until the arms are long. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows drifting forward; leaning back.

#### 195 · Machine Hip Thrust — `glutes-machine-hip-thrust.mp4`

Slug `machine-hip-thrust` · machine · lead: white woman

> A white woman performs a machine hip thrust using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Upper back on the pad, belt or pad across the hips, feet flat. Drive the hips up until the body is level from shoulders to knees. Lower slowly; chin stays tucked. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: arching the lower back at the top; feet too far forward.

#### 196 · Reverse Hyperextension — `glutes-reverse-hyper.mp4`

Slug `reverse-hyperextension` · machine · lead: Black man

> A Black man performs a reverse hyperextension using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Lie face down on the pad, hips at the edge, legs hanging. Lift both legs straight back until level with the body. Lower with control; don't swing. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: swinging the legs; arching high above level.

#### 199 · Standing Cable Hip Abduction — `glutes-cable-abduction.mp4`

Slug `cable-hip-abduction` · cable · lead: Latina woman

> A Latina woman performs a standing cable hip abduction using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. Ankle strap on the far leg, low pulley, hold the frame. Lift the leg out to the side, toes forward. Return slowly without touching the other foot. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning the torso away; turning the toes up.

#### 201 · Cable Woodchop — `core-cable-woodchop.mp4`

Slug `cable-woodchop` · cable · lead: South Asian woman

> A South Asian woman performs a cable woodchop using a matte black cable station. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The cable stays taut from the pulley to the handle, and the weight stack in the tower rises and lowers in sync with every rep. Camera: front view, full body in frame. High pulley to one side, both hands on the handle. Pull down and across to the opposite hip, turning through the torso. Return slowly along the same line. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: pulling with the arms only; feet twisting.

#### 202 · Landmine Rotation — `core-landmine-rotation.mp4`

Slug `landmine-rotation` · barbell · lead: Black woman

> A Black woman performs a landmine rotation using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: front view, full body in frame. Hold the end of the bar overhead with both hands, arms long. Swing it down in an arc to one hip, hips turning a little. Bring it back over the head and to the other side. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bending the arms; arching the lower back.

#### 203 · Hollow Body Hold — `core-hollow-hold.mp4`

Slug `hollow-body-hold` · bodyweight · lead: Black man

> A Black man performs a hollow body hold. Camera: side view, full body in frame. Lie on your back, press the lower back into the floor. Lift the shoulders and straight legs a few centimetres. Hold, breathing slowly; lower back stays down. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: lower back lifting; holding the breath.

#### 204 · Suspension Knee Tuck — `core-suspension-tuck.mp4`

Slug `suspension-knee-tuck` · suspension, bodyweight · lead: Black woman

> A Black woman performs a suspension knee tuck using black suspension trainer straps anchored overhead. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Feet in the straps, hands under the shoulders in a high plank. Pull the knees to the chest, hips rising a little. Push the legs back to a straight plank. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips sagging at the back; shoulders drifting behind the hands.

#### 205 · Machine Crunch — `core-machine-crunch.mp4`

Slug `machine-crunch` · machine · lead: white woman

> A white woman performs a machine crunch using a matte black plate-loaded or selectorized machine. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weight is real and visible: the pin-loaded weight stack (or the plates loaded on the machine) rises as the athlete lifts and lowers as they return, in sync with every rep. Camera: side view, full body in frame. Sit in the machine, hold the handles, feet under the pads. Curl the chest down toward the hips. Return slowly until upright. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: pulling with the arms; letting the stack slam.

---

## 3 · Second angles (31)

FR-014: the 8 form-check lifts and their variants need a second video from another angle. Make each from a frame of its **main clip** (same person, same set). The app can show them once T155 is built (a `sides` map in `name-map.json` that fills `video_side_url`).

**Second-angle clips keep the lead, set, clothes, equipment and tempo of the main clip.** Make each one from a frame of the main clip (`design/videos/<main>.mp4`), not from a new photo, so both angles show the same person doing the same set.

**Which angle:** the angle that shows what the main clip can't.
- Squats, deadlifts, hip thrusts, glute bridges, rows, presses and push-ups: **side-on**, so depth, back angle and bar path are visible. If the main clip is already side-on, use a **45° front** view.
- Lunges and split squats: **45° front**, so knee tracking over the foot is visible. If the main clip is already 45°, use side-on.

**Naming:** `<main clip name>-side.mp4`, whatever the angle.

**Fix the main clip first** when it needs a fix (marked below): the second angle must match the final main clip.

### Prompt template

Paste the batch-4 **Base style**, then:

> Same athlete, same outfit, same equipment and same gym as the reference frame. Camera moved to a **[side-on / 45° front]** view at hip height, locked off. [Exercise] for two slow controlled reps, ending exactly where it started. Show [the form point: depth below parallel / neutral back / bar path over mid-foot / knee over the foot / full hip extension / elbows at 45°].

Then the batch-4 **Negative prompt**, plus: *different person, changed clothes, changed equipment*.

| # | File | Exercise | Form-check family | Main clip | Main clip now |
|---|---|---|---|---|---|
| 102 | `legs-back-squat-side.mp4` | Barbell Back Squat | squat | `legs-back-squat.mp4` | Passed |
| 103 | `legs-goblet-squat-side.mp4` | Goblet Squat | squat | `legs-goblet-squat.mp4` | Passed |
| 104 | `legs-front-squat-side.mp4` | Barbell Front Squat | squat | `legs-front-squat.mp4` | **Needs fix first** |
| 105 | `legs-bodyweight-squat-side.mp4` | Bodyweight Squat | squat | `legs-bodyweight-squat.mp4` | **Needs fix first** |
| 106 | `legs-kettlebell-sumo-squat-side.mp4` | Kettlebell Sumo Squat | squat | `legs-kettlebell-sumo-squat.mp4` | Passed |
| 107 | `legs-deadlift-side.mp4` | Conventional Deadlift | deadlift | `legs-deadlift.mp4` | Passed |
| 108 | `legs-romanian-deadlift-side.mp4` | Romanian Deadlift | deadlift | `legs-romanian-deadlift.mp4` | Passed |
| 109 | `legs-sumo-deadlift-side.mp4` | Sumo Deadlift | deadlift | `legs-sumo-deadlift.mp4` | **Needs fix first** |
| 110 | `legs-dumbbell-rdl-side.mp4` | Dumbbell Romanian Deadlift | deadlift | `legs-dumbbell-rdl.mp4` | Passed |
| 111 | `chest-bench-press-side.mp4` | Barbell Bench Press | bench press | `chest-bench-press.mp4` | **Needs fix first** |
| 112 | `chest-db-bench-press-side.mp4` | Dumbbell Bench Press | bench press | `chest-db-bench-press.mp4` | Passed |
| 113 | `chest-incline-bench-press-side.mp4` | Incline Bench Press | bench press | `chest-incline-bench-press.mp4` | **Needs fix first** |
| 114 | `chest-close-grip-bench-press-side.mp4` | Close-Grip Bench Press | bench press | `chest-close-grip-bench-press.mp4` | **Needs fix first** |
| 115 | `chest-incline-db-press-side.mp4` | Incline Dumbbell Press | bench press | `chest-incline-db-press.mp4` | Passed |
| 116 | `chest-decline-bench-press-side.mp4` | Decline Bench Press | bench press | `chest-decline-bench-press.mp4` | Passed |
| 117 | `shoulders-overhead-press-side.mp4` | Barbell Overhead Press | overhead press | `shoulders-overhead-press.mp4` | Passed |
| 118 | `shoulders-db-shoulder-press-side.mp4` | Dumbbell Shoulder Press | overhead press | `shoulders-db-shoulder-press.mp4` | Passed |
| 119 | `shoulders-push-press-side.mp4` | Push Press | overhead press | `shoulders-push-press.mp4` | **Needs fix first** |
| 120 | `shoulders-arnold-press-side.mp4` | Arnold Press | overhead press | `shoulders-arnold-press.mp4` | **Needs fix first** |
| 121 | `back-barbell-row-side.mp4` | Barbell Bent-Over Row | row | `back-barbell-row.mp4` | **Needs fix first** |
| 122 | `back-db-row-side.mp4` | Single-Arm Dumbbell Row | row | `back-db-row.mp4` | Passed |
| 123 | `back-pendlay-row-side.mp4` | Pendlay Row | row | `back-pendlay-row.mp4` | Passed |
| 124 | `legs-walking-lunge-side.mp4` | Dumbbell Walking Lunge | lunge | `legs-walking-lunge.mp4` | **Needs fix first** |
| 125 | `legs-bodyweight-lunge-side.mp4` | Bodyweight Reverse Lunge | lunge | `legs-bodyweight-lunge.mp4` | **Needs fix first** |
| 126 | `legs-bulgarian-split-squat-side.mp4` | Bulgarian Split Squat | lunge | `legs-bulgarian-split-squat.mp4` | Passed |
| 127 | `glutes-hip-thrust-side.mp4` | Barbell Hip Thrust | hip thrust | `glutes-hip-thrust.mp4` | **Needs fix first** |
| 128 | `glutes-single-leg-hip-thrust-side.mp4` | Single-Leg Hip Thrust | hip thrust | `glutes-single-leg-hip-thrust.mp4` | Passed |
| 129 | `glutes-glute-bridge-side.mp4` | Glute Bridge | hip thrust | `glutes-glute-bridge.mp4` | Passed |
| 130 | `chest-push-up-side.mp4` | Push-Up | push up | `chest-push-up.mp4` | Passed |
| 131 | `chest-incline-push-up-side.mp4` | Incline Push-Up | push up | `chest-incline-push-up.mp4` | **Needs fix first** |
| 132 | `chest-diamond-push-up-side.mp4` | Diamond Push-Up | push up | `chest-diamond-push-up.mp4` | Passed |
