# Manual prompts for Google Flow (v3, 2026-11-22)

> **Current work (2026-11-23):** clips still to make are in [`videos-to-generate.md`](videos-to-generate.md); clips to redo after the human review are in [`videos-to-fix.md`](videos-to-fix.md). This file is the history of the manual rounds of 2026-11-22: the prompts and what happened to each take. The prompts of the clips still to generate are copied there.

## Results of round 2 (two-picture method)

| Clip | Result |
|---|---|
| Sit-up | **Pass** (I kept the last clean rep and looped it) |
| Single-leg hip thrust | **Pass** |
| Rack pull | **Pass** |
| Trap bar deadlift | **Pass** |
| Suspension biceps curl | **Pass** (check: body barely rises) |
| Suspension row | Fail (2nd time): arms stay almost straight |
| Dumbbell kickback | Fail (3rd time): the whole arm swings, upper arm never stays still |
| Chest-supported dumbbell row | Fail (2nd time): becomes a front raise, elbows go forward |
| Cossack squat | Fail: she kicks the leg up into the air |

**Lessons:** two pictures fixed the range for big whole-body moves (sit-up, deadlifts, hip thrust). Moves where only one joint should move while the rest stays still (kickback, chest-supported row) or sideways moves (cossack) still fail, so they are now in "Do not generate". Every passing clip is in the library.

**What is left to try:** only section 3 (Smith machine squat, then Smith bench; cable pull-through is optional). Everything else is either done or in section 4 (hard in Veo).

## What the first five clips taught us

| Clip | Result | What went wrong |
|---|---|---|
| Bulgarian split squat | **Pass** | Good depth, feet planted. |
| Sit-up | Fail | Leans back only a little, never lies down. |
| Single-leg hip thrust | Fail | Hips stay low; she kicks the leg up and down instead. |
| Suspension row | Fail | Almost no movement; arms stay bent. |
| Suspension push-up | Fail | She lets go of a handle and puts her hand on the floor. |

**Why:** when the Start and End frames are the same picture, Veo does the least movement it can to get back to that picture. Big moves (lying down, a long lean) get cut short, or turn into another move.

## New method: two different pictures (same 20 credits)

1. **Picture A: the start of the move.** Make it with the image prompt (free).
2. **Picture B: the other end of the move.** Make it by **editing picture A** (free), so the person, clothes, equipment and lighting stay identical. Use the edit prompt given for each clip.
3. **Video:** Start = **A**, End = **B**, then paste the video prompt. Veo has to travel the full range, because both ends are fixed.
4. The video is one half-rep. I turn it into a smooth loop (forward, then reversed, repeated), so you don't need to ask for two reps.

**Check before you spend 20 credits:** A and B must show the same person, same equipment, same camera, and the two ends of the movement. Free image retries are cheaper than a failed video.

When a clip passes, download it at 1080p, rename it to the file name in the heading, and put it in **`design/models test videos/incoming/`**. Please don't put it in `design/videos` directly: that replaces the clip already in the app before I've checked the new one.

Shared look, already inside every image prompt: very dark low-key photo, navy ambient tone, warm key light on the athlete, cool rim light, matte black equipment, no logos.

---

## 1 · Redos of today's failures

### 1. Sit-Up — `core-sit-up.mp4`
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

### 2. Single-Leg Hip Thrust — `glutes-single-leg-hip-thrust.mp4`
**Picture A** (hips down):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A Black woman in her 20s wearing a fitted black long-sleeve gym top and black leggings, hair tied back, at the BOTTOM of a single-leg hip thrust: her upper back (shoulder blades) resting across the long edge of a flat black bench, hips lowered close to the floor, left foot planted flat on the floor with the knee bent, right leg held straight up toward the ceiling. Strict side view, whole body and bench in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same woman, clothes, bench, camera, framing and lighting exactly. Change only her hips: they are raised HIGH so her shoulders, hips and left knee form one straight horizontal line like a tabletop. Her upper back stays on the bench edge, her left foot stays planted in the same place, her right leg stays straight up toward the ceiling.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth single-leg hip thrust: she drives her hips straight up from near the floor until her shoulders, hips and left knee form a straight line. Only the hips rise; the upper back stays on the bench, the left foot stays planted, the right leg stays pointing straight up and does not kick. Steady, even speed. Silent video. Avoid: kicking the leg, sitting on the bench, hips staying low.
```

### 3. Suspension Row — `back-suspension-row.mp4`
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

### 4. Suspension Push-Up — `chest-suspension-push-up.mp4`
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

---

## 2 · Next clips (new method)

### 5. Suspension Biceps Curl — `arms-suspension-curl.mp4`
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

### 6. Dumbbell Kickback — `arms-db-kickback.mp4`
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

### 7. Rack Pull — `back-rack-pull.mp4`
**Picture A** (bar on the pins):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A fit East Asian man in his 30s in a fitted black t-shirt and black shorts inside a matte black power rack at the START of a rack pull: the barbell resting on the rack's two safety pins just below his knees, both hands gripping it, hips back, back flat, chest up. Strict side view, so the bar points at the camera and the near black plate is a full round disc in front of his shins. Whole body and the rack in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same man, clothes, rack, barbell, plate, camera, framing and lighting exactly. Change only his pose: he is standing tall at lockout, hips and knees straight, arms straight, holding the barbell against the top of his thighs. The bar is lifted off the pins, at mid-thigh height, never higher.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth rack pull: he drives his hips forward and stands up, the bar sliding up his thighs from the pins to lockout. Arms stay straight, the bar never goes above his thighs, the rack and pins never move, the plate stays the same round disc. Steady, even speed. Silent video. Avoid: lifting the bar to the chest, bending the arms, plates changing size.
```

### 8. Trap Bar Deadlift — `legs-trap-bar-deadlift.mp4`
**Picture A** (plates on the floor):
```
Photoreal fitness photograph, 9:16 portrait, 35mm lens. A muscular Black man in his 20s in a fitted black t-shirt and black shorts at the BOTTOM of a trap bar deadlift: standing inside a matte black hexagonal trap bar, hips back, knees bent, back flat, chest up, hands gripping the raised side handles, the black plates on both sleeves resting on the floor. Strict side view, whole body and the whole trap bar in frame. Very dark low-key photo, near-black charcoal background with a deep navy-blue ambient tone, warm key light only on the athlete, cool pale-blue rim light, no bright walls, no lamps. No logos, no text, single athlete.
```
**Picture B** (edit A):
```
Keep the same man, clothes, trap bar, plates, camera, framing and lighting exactly. Change only his pose: he is standing tall at lockout, hips and knees straight, arms straight at his sides holding the trap bar handles, the plates lifted off the floor to about knee height.
```
**Video** (Start A, End B):
```
Static camera, unchanged framing. One smooth trap bar deadlift: he stands up from the bottom to lockout, the trap bar rising with his hands as one solid object. The plates keep exactly the same size and shape. Back flat, arms straight. Steady, even speed. Silent video. Avoid: plates changing size, the bar bending, rounded back.
```

### 9. Chest-Supported Dumbbell Row — `back-chest-supported-db-row.mp4`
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

### 10. Cossack Squat (one side; I mirror it) — `legs-cossack-squat.mp4`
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

---

## 3 · Optional (only if credits remain)

- **Smith machine squat** (`legs-smith-squat.mp4`). Same method: A = standing tall with the Smith bar on her back between the two rails; B = edit to the bottom, thighs parallel. Video: "she squats down, the bar sliding straight down the rails with her". Make this one first; try the Smith bench only if it passes.
- **Cable pull-through** (`glutes-cable-pull-through.mp4`). The clip already in the app is usable. A = deep hinge; B = standing tall.

## 4 · Hard in Veo (still to generate)

Suspension row and push-up, dumbbell kickback, chest-supported dumbbell row, cossack squat (each failed 2–3 times). Machines, cables, landmine moves, stepping lunges, and small or twisting moves: the shrug, Russian twist, mountain climber, adduction moves, hollow hold, Copenhagen plank, knee tuck. Each has already failed in Veo for a known reason: moving parts detach, weight stacks freeze, there's no step, or the movement is too small or alternates sides. They are still to be generated (decision 2026-11-23: no filming in this version). Use the methods in `video-work.md` (two pictures, side view of a real machine, first rep forward plus reversed, drop the prop, mirror) and expect more retakes.
