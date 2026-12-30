# Video work: overview (updated 2026-12-28)

Start here. The work itself is in three files:

- **[`videos-to-generate.md`](videos-to-generate.md)**: every clip that does not exist yet, with its latest prompt (59 clips).
- **[`videos-to-fix.md`](videos-to-fix.md)**: every clip in the app that did not pass the human review, what is wrong with it and its previous prompt (6 clips).
- **[`video-review.html`](video-review.html)**: open it in a browser to play each take waiting in `incoming/` and mark Pass or Redo.

The batch files (`video-prompts.md`, `video-prompts-batch-2.md` … `-6.md`) and `manual-prompts.md` are the **history**: the prompts that made each clip and what happened to each take. Their **Now** column shows each clip's state.

**Every clip is generated with AI.** No filming in this version (decision 2026-11-23); filming may come with a later version of the app.

## Where things stand

| | Clips |
|---|---|
| Library exercises with a clip | **112** |
| Passed the human review (`videos/Passed/`) | **107** exercises + 5 screen clips |
| Need a fix (`videos/Need Fix/`) → [to fix](videos-to-fix.md) | **5** exercises + the form-check screen clip |
| To generate → [to generate](videos-to-generate.md) | **4** redos + **48** new exercises + **7** second angles |

**Library when everything is done:** 112 + 52 new = **164 exercises**, past the 150 target (FR-013, Gate 1). Only clips that passed the review can ship: `validate.js --production` refuses the others (T141).

## Plan and credits (2026-12-28)

Flow has **1,050 credits**, reset on 2027-01-28. A take costs about 10 (Veo 3.1 Lite) to 12 (Omni 1.2 Flash, 4 s). About half of the takes passed before, so count **about 18 credits for each finished clip**: around 58 finished clips a month. Pictures are free, so the start and end pictures must be right before a video is made.

**Test result (2026-12-28, 66 credits used, 984 left).** All six test videos are usable. **The user chose Omni 1.2 Flash for all remaining clips.** Omni 1.2 Flash made one slow, even movement, as asked. Veo 3.1 Lite made several fast reps in its 8 s and failed once on its sound (refunded). Compare them in `video-model-test.html`; files are in `models test videos/2026-12-28/`. What worked: make the start picture, edit it into the end picture, use "Save to projects" on the edited one so it can be chosen as End, then play the video forward and backward as a loop. Check in Flow that it says x1 before sending ("Reuse prompt" can load x2). The bench press bar starts just above the chest: fix the start picture before the final take.

**First Omni clips (2026-12-28, 6 takes, 72 credits; Flow showed 962 left afterwards, 50 more than the count gives, reason unknown).** The three usable ones are downloaded, looped and in `models test videos/incoming/`, with the Omni rope pushdown and bodyweight squat from the test. **Owner review: four passed; the bench press needed bigger plates.** A take with two big plates on each side was also refused: the bench had no stand. The third take (12 credits, 938 left) has a rack behind the head and one big plate on each side, and **passed**. The first files are in `models test videos/2026-12-28/`.

**Next two (2026-12-29, 2 takes, 24 credits, 914 left):** `chest-close-grip-bench-press.mp4` and `chest-incline-bench-press.mp4` **both passed** and are in `Passed/`. Both use the rack and one big plate on each side, seen from a three-quarter angle.

**Next four (2026-12-29, 5 takes, 60 credits, 854 left):** `legs-sumo-deadlift.mp4`, `chest-db-fly.mp4` and `chest-db-pullover.mp4` **passed** and are in `Passed/`. `legs-front-squat.mp4` was refused because she stood too far from the rack; the second take, with the stand right in front of her, **passed** too. The fly was made from its open position only, with no end picture: picture edits kept turning the grip into a press.

**In the app since 2026-12-29:** the hosted project has the 112 exercises, their captions and their current clips (`seed-exercises.js`, then `storage-videos.js --remote`). The 5 clips that still need a fix are the old ones. Run both scripts again after new clips pass, and `node content/videos/app-photos.js` for their photos in the app (a new exercise first needs a line in `app-photos.json`); then the app needs a new build.

**One light for the library (2026-12-29):** `ingest.js` now gives every exercise clip the same light and room colour (`content/videos/light.js`): dark clips are lifted, bright rooms toned down, one setting per clip for its whole length. The originals in `design/videos` are not changed, and new clips get it automatically. It cannot change the room itself: `ab-wheel-rollout` stays the brightest, so remake that one first if credits allow.

**Smith lunge added (2026-12-29):** the clip shows a forward step, so it is in the library as `smith-lunge` ("Smith Machine Lunge"), not as a reverse lunge. The file is now `legs-smith-lunge.mp4`.

**Generation paused (2026-12-29, owner's decision):** the last 26 Flow credits are kept for redos. Credits reset on 2027-01-28. Next clips then: `legs-smith-rdl`, `shoulders-band-face-pull`.

**Smith bench press (2026-12-29, 1 take, 12 credits, 26 left):** `chest-smith-bench-press` **passed** and is in `Passed/`.

- **View:** same three-quarter angle as the passed Smith incline press, with one rail on each side of the athlete, so no post crosses the face.
- **Plates:** the near plate had a different size and place in the two pictures. Both were corrected with free edits before the video was made.

**Hack squat, third take (2026-12-29, 1 take, 12 credits, 38 left):** `legs-hack-squat` **passed** and is in `Passed/`.

- **When a machine part must not change shape:** picture edits changed the back pad every time. The end picture was built from the start picture instead: the man, pad and plate were cut out, slid down the rails and put on the bent legs (`models test videos/2026-12-28/hack-deep-draft.png`). The owner uploaded it to Flow, one free edit cleaned the hips and the wall, and it became the End picture.
- **Skipped frame:** the take jumped two steps at frame 36. One in-between frame was added before the loop was made.

**Redo of the chest machines and hack squat (2026-12-29, 4 takes, 48 credits, 50 left):** `chest-cable-fly` (third take), `chest-machine-chest-press` and `chest-pec-deck` (second) **passed** and are in `Passed/`. The owner refused `legs-hack-squat` (second): the back pad changes size on the way down. It is `legs-hack-squat-2` in `models test videos/rejected-2026-12-29/`.

- **Cable fly** (he should step forward): the athlete stands two steps in front of the towers in a long split stance. Editing the old picture did not work, so a new one was made with him big in the frame.
- **Chest press** (no weight was visible): each press arm carries a round plate, high on the bar so it does not hide her face. It rises with the bar.
- **Pec deck** (the bars were curving): each arm is one rigid upside-down L that turns only at the top disc. The long bars stay straight and vertical. The clip stops at frame 64, because the top beam jumps at frame 65 and the side pegs then disappear. So the hands stop about one fist apart.
- **Hack squat** (the weight fell faster than he did): the plate sits behind his shoulder blades in both pictures, so it moves with the sled.

**Chest machines and hack squat (2026-12-29, 5 takes, 60 credits, 98 left):** the owner refused `chest-cable-fly` (second take), `chest-machine-chest-press`, `chest-pec-deck` and `legs-hack-squat`. They end in `-1` in `models test videos/rejected-2026-12-29/`. The first cable fly was not used: the hands met under the chest, the same fault as the old clip.

- **Cable fly:** put the pulleys at the top of the towers, so both cables are long and easy to see. Start from a T-pose (arms level), and end with long arms and the fists at chest height. Use D-handles with straps in both pictures.
- **Hack squat:** the weight plate must move as far along the rails as the man does. Check its place in both pictures.
- **Pec deck:** the end picture first showed extra bars and two spare handles. Say that the machine has only two arms and two handles.

**Cable crunch grip (2026-12-29, 2 takes, 24 credits, 158 left):** `core-cable-crunch` (fifth take, second cut) **passed** and is in `Passed/`. The fourth take was not used: the knob changed sides at the start and showed twice. The owner refused the first cut of the fifth take (`core-cable-crunch-3` in `models test videos/rejected-2026-12-29/`) without a note. In its first second the fist was closed on nothing, so the new cut starts at frame 29, where the rope runs through the fist.

- **Grip on a rope:** the near fist is beside the face on the camera side. The rope goes in at the top of the fist and the knob comes out under it. A rope that passes behind the hand looks like it is not held.
- **Do not hide the knob behind the wrist:** it made the fist look empty at the start. Start with the man leaning a little forward, so the rope and the fist line up from the first frame.

**Redo of the second cable batch (2026-12-29, 3 takes, 36 credits, 182 left):** `legs-lying-leg-curl` (second take) and `shoulders-cable-lateral-raise` (second) **passed** and are in `Passed/`. The owner refused `core-cable-crunch` (third take): the movement is right, but the hands do not hold the rope. It is `core-cable-crunch-2` in `models test videos/rejected-2026-12-29/`.

- **Cable crunch:** the end picture must show the head just above the mat and the elbows almost on it. The cable, clip, rope and fists are one line, with one knob right under the fists in both pictures.
- **Lying leg curl:** the end picture must go past vertical, with the roller almost on the glutes. Check that the shorts keep their colour and the knee stays by the pivot disc.
- **Cable lateral raise:** the free hand holds the rack, the feet are close to it and the body leans away. The clip stops at frame 35, where the arm is level.

**Second cable and machine batch (2026-12-29, 6 takes, 72 credits, 218 left):** `glutes-cable-pull-through` (second take) **passed** and is in `Passed/`. The owner refused the other three: `core-cable-crunch` (the head did not go down, the rope was badly held), `legs-lying-leg-curl` (the legs did not pull far enough) and `shoulders-cable-lateral-raise` (the free hand must hold the rack and the body must lean). The refused versions end in `-1` in `models test videos/rejected-2026-12-29/`.

- **Small parts must match in both pictures:** a rope end or metal clip on the other side of the hand, or further along the cable, in the end picture makes it jump or appear twice in the video. Both second takes fixed this. Zoom in on both pictures before spending credits.
- **Arms between the legs:** say that the near leg is in front of the forearms and hides them.
- **Lateral raise:** the arm goes a little too high near the end, so the clip stops at frame 36, where the arm is level.

**First cable and machine batch (2026-12-29, 4 takes, 48 credits, 290 left):** `arms-cable-curl`, `back-straight-arm-pulldown`, `back-seated-cable-row` and `legs-leg-extension` **passed** on the first take and are in `Passed/`.

- **Cable machines:** exact side view, start and end pictures both set, and "one perfectly straight, tight line" for the cable in every prompt.
- **Weight stack:** these machines have a closed front cover, so no weights are visible and none can move the wrong way. The owner passed all four clips made this way.
- **Machines with a moving arm:** put a clear pivot at the joint and one solid arm to the roller in the start picture, then edit it into the end picture.

**Fourth redo batch (2026-12-29, 4 takes, 48 credits, 338 left):** `arms-ez-bar-skull-crusher` (seventh take) and `arms-db-skull-crusher` (sixth) **passed** and are in `Passed/`. The first take of each was not used: with no end picture, the plate grew on the way up and the fingers opened at the top. The refused versions end in `-4` in `models test videos/rejected-2026-12-29/`.

- **Skull crusher depth:** the weight goes past the forehead and slightly down behind the head, with the face free.
- **Always set an end picture for a weight that moves far.** Animating the start picture alone cost 24 credits here.

**Third redo batch (2026-12-29, 2 takes, 24 credits, 386 left):** `core-ab-wheel-rollout` (third take, cut again, no credits) **passed**. `arms-ez-bar-skull-crusher` (fifth take) and `arms-db-skull-crusher` (fourth) were sent back: the weight must go lower. The refused versions end in `-3` in `models test videos/rejected-2026-12-29/`.

- **Wrists turning on a bar:** film from the exact side, so the near plate covers the hands.
- **Weights changing size:** give the video both a start and an end picture. Make the second one by editing the first, and measure the weight in both before spending credits. To use a version as the end picture, open its menu and choose "Save to projects".
- **Ab wheel depth:** chest and hips stay clearly above the floor. Between "too high" and "touching the floor", the owner wants long and stretched but off the floor.
- **Wrong depth is free to fix:** cut the loop where the position is right and slow the last frames, instead of a new take.

**Second redo batch (2026-12-29, 3 takes, 36 credits, 410 left):** `arms-ez-bar-skull-crusher` (fourth take, the owner asked for it), `arms-db-skull-crusher` (third) and `core-ab-wheel-rollout` (third). The owner sent all 3 back: wrists turning, dumbbells changing size, ab wheel too low. The refused versions end in `-2` in `models test videos/rejected-2026-12-29/`.

- **Hands sliding on the bar:** the start picture must already show the final grip, shoulder-width with parallel forearms. A narrow grip slides wide as the arms straighten.
- **Dumbbells turning:** film from the exact side with palms facing each other.
- **Ab wheel depth:** "like Superman flying, nose and chest nearly touching the floor" gave the low position; "very low" did not.

**Redo batch (2026-12-29, 7 takes, 84 credits, 446 left):** the owner passed 16 of the 21 clips. The 5 sent back were made again: the owner passed `core-reverse-crunch` and `legs-calf-raise`, and sent back `arms-ez-bar-skull-crusher`, `core-ab-wheel-rollout` and `arms-db-skull-crusher`. The refused versions are in `models test videos/rejected-2026-12-29/`.

- **What the owner asked for:** a skull crusher must come down to the forehead; an ab wheel must go low and long; a calf raise must clearly show the heels hanging over a block.
- **Skull crusher:** both fists must be plainly closed on the bar in the start picture. With one hand half hidden, that hand let go of the bar.
- **Lying exercises:** leave empty space on the side of the feet, or they leave the picture when the hips come down.
- **Takes used:** the calf raise and the EZ-bar skull crusher have now had three each, the reverse crunch three, the ab wheel and the dumbbell skull crusher two.

**Morning batch (2026-12-29, 10 takes, 120 credits, 530 left):** 8 more clips. The owner passed 7; the EZ-bar skull crusher was sent back: `arms-spider-curl`, `shoulders-arnold-press`, `glutes-kettlebell-swing`, `legs-deficit-deadlift`, `arms-ez-bar-skull-crusher`, `arms-bench-dip`, `chest-dip`, `glutes-curtsy-lunge`. All eight worked on the first take. The suspension curl used two takes and is on hold.

- **Suspension curl:** two takes used, one left before the "replace the exercise" rule. Take 1 bends the arms but the body hardly rises; take 2 rises but he steps forward halfway. For a last try, the End picture needs the heels in exactly the same place as in the start picture.
- **Dips and EZ-bar skull crusher:** animate the bottom picture alone, no End picture. The body sinks a little first, so start the loop at the deepest frame.
- **EZ bar:** only a diagonal three-quarter view from above shows its bends.
- **Kettlebell swing:** played at double speed, two reps, to stay above 4 s.

**Night batch (2026-12-29, 17 takes, 204 credits, 650 left):** 13 clips. The owner passed 9 and sent back 4 (ab wheel, reverse crunch, dumbbell skull crusher, calf raise): `legs-bodyweight-lunge`, `legs-dumbbell-step-up`, `core-russian-twist`, `core-ab-wheel-rollout`, `core-reverse-crunch`, `core-sit-up`, `chest-incline-push-up`, `back-band-pull-apart`, `arms-concentration-curl`, `arms-db-skull-crusher`, `shoulders-push-press`, `legs-single-leg-rdl`, `legs-calf-raise`. Four takes were not good enough: the pull-up twice, the first calf raise and the first reverse lunge.

- **Pull-up:** two takes used, one left before the "replace the exercise" rule. Take 1 never got the chin to the bar; take 2 starts right but stops with bent elbows. Picture edits do not straighten the arms either.
- **What worked:** make the hard position first with a fresh prompt (deepest, most stretched, most turned), then edit it into the easy one. Edits rarely make a position harder.
- **When an edit moves the furniture or the camera, do not use it as End.** Animate the first picture alone (step-up, skull crusher).
- **For a step, use an End picture with the feet together where the front foot was.** Without it the front foot slides. This fixed the reverse lunge and has not been tried on the walking lunge.
- Stay on the Flow page until an edited picture shows; leaving early loses it. Flow once refused an edit for "unusual activity"; waiting a few minutes was enough.

| Clip | Result |
|---|---|
| `back-barbell-row.mp4` | Usable. Back still, bar to the lower ribs |
| `glutes-hip-thrust.mp4` | Usable. Hips from near the floor to a straight line, bar in the hip crease. 1.9 s up, original speed |
| `chest-bench-press.mp4` | Usable. Bar now starts on the chest, ends over the shoulders. Slowed from 1.5 s to 2 s up, no ghosting seen |
| `legs-walking-lunge.mp4` | **Failed 3 takes.** The back foot lifts and slides each time: with start and end pictures, with only a standing start, and starting from the bottom. Stopped at 3 (T212); the owner decides: replace the exercise, or try Veo |

| Step | Clips | Credits, about |
|---|---|---|
| 0. Review of the 26 takes: **done 2026-12-28**, 11 passed; then the bench press on its third take. The 2 free re-cuts turned out to need a new take | 0 | 0 |
| 1. Test both models on bench press, bodyweight squat and rope pushdown; keep the better one | 3 | 70 |
| 2. The rest of `Need Fix/`, form-check lifts first: barbell row, hip thrust, walking lunge | 46 | 830 |
| 3. Batch 5, side views: bench press, barbell row, hip thrust, walking lunge | 4 | 70 |
| 4. Batches 4 and 6, new exercises in the order below, until the credits run out | about 4 | 80 |
| **This month** | **about 57 new takes that pass** | **1,050** |
| 5. After the reset: the other new exercises, which reaches 150 (FR-013) | 34 | 610 |

**Batches still waiting** (checked row by row on 2026-12-28; batches 1 to 3 have no clip left to generate, only fixes):

| Batch | Left | Of which a take waits for review |
|---|---|---|
| 4 | 4 redos | 0 |
| 5 (side views) | 7 | 0 |
| 6 | 48 new exercises | 0 |

150 needs 38 exercises more than today's 112: 38 new clips.

**Order for new exercises (38):** smith-hip-thrust, smith-calf-raise, nordic-curl, smith-split-squat, barbell-reverse-lunge, behind-body-cable-curl, smith-row, smith-shrug, db-shrug, side-lying-adduction, band-hip-adduction, hollow-hold, landmine-row, landmine-press, landmine-squat, seated-calf-raise, hip-abduction, hip-adduction, single-leg-extension, incline-machine-press, machine-row, machine-press (shoulders), machine-lateral-raise, machine-preacher-curl, machine-hip-thrust, machine-crunch, assisted-dip, single-arm-cable-press (its two pictures are already in Flow), single-arm-cable-row, half-kneeling-pulldown, cable-hip-adduction, cable-abduction, low-to-high-cable-fly, cable-overhead-extension, cable-hammer-curl, cable-woodchop, cable-rear-delt-fly, cable-y-raise.

**Leave for last (14, not needed for 150):** suspension-push-up, suspension-row, chest-supported-db-row, cossack-squat and db-kickback (each failed 1 to 3 times), then copenhagen-plank, suspension-tuck, pendulum-squat, belt-squat, hip-adduction-lean, landmine-rotation, reverse-hyper, assisted-pull-up, mountain-climber.

## Folders

| Folder | What goes there |
|---|---|
| `design/models test videos/incoming/` | New takes waiting for review |
| `design/videos/Passed/` | Clips that passed the human review |
| `design/videos/Need Fix/` | Clips that need a redo |
| `design/models test videos/side-views-passed/` | Side views that passed; they wait for T155 |
| `design/models test videos/replaced-2026-12-28/` | Old clips replaced by a passed redo |
| `design/models test videos/first-takes/` | Rejected takes and raw downloads |

After moving clips between `Passed/` and `Need Fix/`, run `cd content/exercises && node record-review.js` to record the review, then `cd content/videos && node ingest.js`.

## No longer needed (do not generate)

| Clip | Why |
|---|---|
| Batch 2 #42 `core-dead-bug.mp4` | Dropped after 8 tries; replaced by the reverse crunch |
| Batch 4 #80 `back-t-bar-row.mp4` | Merged into batch 6 `back-landmine-row.mp4` (same movement) |
| Batch 4 #89 `arms-triceps-pushdown.mp4` | Duplicate of the rope pushdown; removed from the library 2026-11-21 (the old file is still in `Need Fix/`; the ingest lists it as not in the library) |
| Smith machine inverted row (batch 6) | Duplicate: the inverted row is already on a Smith bar |
| Frog pump (batch 6) | Duplicate of the glute bridge |
| Weighted pull-up | Needs a dip belt, which is not in the equipment list |
