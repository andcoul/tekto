# Tekto video prompt pack: batch 6 (modern gym equipment)

> **Current work (2026-11-23):** clips still to make are in [`videos-to-generate.md`](videos-to-generate.md); clips to redo after the human review are in [`videos-to-fix.md`](videos-to-fix.md). This file is the history of batch 6: the prompts and what happened to each take. The **Now** column shows each clip's state after the human review of 2026-11-23.

Batch 6 widens the library to the equipment people find in a modern gym: Smith machine, plate-loaded and selectorized machines (pendulum squat, belt squat, chest-supported row, hip thrust machine, reverse hyper), cable variations, trap bar, landmine (a barbell in a landmine or a corner), suspension straps, and more dumbbell, kettlebell and bodyweight choices. It also adds the variation partners the library was missing (single-leg leg extension, pause squat, deficit deadlift, chin-up, assisted pull-up).

The exercise data (names, cues, mistakes, muscles, equipment, variations, in English and French) is ready in [`content/exercises/pending-batch-6.js`](../content/exercises/pending-batch-6.js). This file was generated from it by `node make-batch6-brief.js`; since 2026-11-23 it is kept by hand as history. Do not regenerate it.

**Same rules, settings, base style and negative prompt as [batch 4](video-prompts-batch-4.md).** Clips 133–205. Casting: 44 of 73 leads are Black (at least half, research §16).

**Every clip with equipment adds to the negative prompt:** "weights not moving, weight stack frozen, load out of sync with the rep, invented or impossible equipment, parts detached from the machine". Reject any take where the load stays still while the athlete moves.

**Smith machine clips add to the negative prompt:** "bar tilting, bar leaving the rails, rails bending". **Suspension clips add:** "straps tangling, extra straps".

## When a clip passes review

1. Put it in `design/videos/` and run `cd content/videos && node ingest.js`.
2. Review the movement frame by frame and record the form review (T141). Set the status below.
3. Write `captions/<slug>_en.vtt` and `_fr.vtt` from the cues.
4. `cd content/exercises && node promote.js <slug>`: it moves the exercise into `exercises.json` and maps the clip.

## Tracker

| # | File | Equipment | Lead | Now (11-23) | Status |
|---|---|---|---|---|---|
| 133 | `chest-smith-bench-press.mp4` | smith_machine + bench | Black man | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (two-picture method; coach review T141 pending) |
| 134 | `chest-incline-machine-press.mp4` | machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 135 | `chest-low-to-high-cable-fly.mp4` | cable | white woman | To generate → [to generate](videos-to-generate.md) | To do |
| 136 | `chest-db-floor-press.mp4` | dumbbell | Black man | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 137 | `chest-db-pullover.mp4` | dumbbell + bench | East Asian man | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 138 | `chest-suspension-push-up.mp4` | suspension + bodyweight | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 139 | `chest-single-arm-cable-press.mp4` | cable | Latina woman | To generate → [to generate](videos-to-generate.md) | To do |
| 140 | `chest-smith-incline-press.mp4` | smith_machine + bench | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 141 | `arms-smith-close-grip-bench.mp4` | smith_machine + bench | South Asian woman | To generate → [to generate](videos-to-generate.md) | Skipped: image edit would not make the lockout picture |
| 142 | `shoulders-smith-press.mp4` | smith_machine + bench | Black woman | Passed | Delivered 2026-11-22 (two-picture method; coach review T141 pending) |
| 143 | `back-smith-row.mp4` | smith_machine | Black man | To generate → [to generate](videos-to-generate.md) | Failed 2026-11-22: stands up and shrugs instead of rowing |
| 144 | `legs-smith-rdl.mp4` | smith_machine | Black woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (two-picture method; coach review T141 pending) |
| 145 | `legs-smith-split-squat.mp4` | smith_machine | white woman | To generate → [to generate](videos-to-generate.md) | Failed 2026-11-22: bar tilts steeply |
| 146 | `glutes-smith-hip-thrust.mp4` | smith_machine + bench | Black man | To generate → [to generate](videos-to-generate.md) | Failed 2026-11-22: bar floats away from the hips |
| 147 | `legs-smith-reverse-lunge.mp4` | smith_machine | East Asian man | To generate → [to generate](videos-to-generate.md) | To do |
| 148 | `legs-smith-calf-raise.mp4` | smith_machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 149 | `back-smith-shrug.mp4` | smith_machine | Latina woman | To generate → [to generate](videos-to-generate.md) | To do |
| 150 | `back-chin-up.mp4` | bodyweight + pull_up_bar | Black man | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 151 | `back-assisted-pull-up.mp4` | machine | South Asian woman | To generate → [to generate](videos-to-generate.md) | To do |
| 152 | `back-chest-supported-db-row.mp4` | dumbbell + bench | Black woman | To generate → [to generate](videos-to-generate.md) | Failed twice: becomes a front raise |
| 153 | `back-machine-row.mp4` | machine | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 154 | `back-landmine-row.mp4` | barbell | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 155 | `back-single-arm-cable-row.mp4` | cable | white woman | To generate → [to generate](videos-to-generate.md) | To do |
| 156 | `back-suspension-row.mp4` | suspension + bodyweight | Black man | To generate → [to generate](videos-to-generate.md) | Failed twice (manual, 2026-11-22): arms stay almost straight |
| 157 | `back-rack-pull.mp4` | barbell | East Asian man | Passed | Delivered 2026-11-22 (manual, two-picture method; coach review T141 pending) |
| 158 | `back-half-kneeling-pulldown.mp4` | cable | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 159 | `back-db-shrug.mp4` | dumbbell | Latina woman | To generate → [to generate](videos-to-generate.md) | Failed 2026-11-22: turned into lateral raises |
| 160 | `legs-trap-bar-deadlift.mp4` | trap_bar | Black man | Passed | Delivered 2026-11-22 (manual, two-picture method; coach review T141 pending) |
| 161 | `legs-smith-squat.mp4` | smith_machine | South Asian woman | Passed | Delivered 2026-11-22 (two-picture method; coach review T141 pending) |
| 162 | `legs-pendulum-squat.mp4` | machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 163 | `legs-belt-squat.mp4` | machine | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 164 | `legs-single-leg-extension.mp4` | machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 165 | `legs-barbell-reverse-lunge.mp4` | barbell | white woman | To generate → [to generate](videos-to-generate.md) | Failed 2026-11-22: never steps, stays in split stance |
| 166 | `legs-pause-squat.mp4` | barbell | Black man | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 167 | `legs-deficit-deadlift.mp4` | barbell | East Asian man | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 168 | `legs-nordic-curl.mp4` | bodyweight + machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 169 | `legs-db-split-squat.mp4` | dumbbell | Latina woman | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 170 | `legs-landmine-squat.mp4` | barbell | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 171 | `legs-single-leg-rdl.mp4` | dumbbell | South Asian woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 172 | `legs-cossack-squat.mp4` | bodyweight | Black woman | To generate → [to generate](videos-to-generate.md) | Failed (manual): kicks the leg up |
| 173 | `legs-hip-adduction.mp4` | machine | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 174 | `legs-hip-adduction-lean.mp4` | machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 175 | `legs-cable-hip-adduction.mp4` | cable | white woman | To generate → [to generate](videos-to-generate.md) | To do |
| 176 | `legs-band-hip-adduction.mp4` | bands | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 177 | `legs-side-lying-adduction.mp4` | bodyweight | East Asian man | To generate → [to generate](videos-to-generate.md) | To do |
| 178 | `legs-copenhagen-plank.mp4` | bodyweight + bench | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 179 | `shoulders-machine-press.mp4` | machine | Latina woman | To generate → [to generate](videos-to-generate.md) | To do |
| 180 | `shoulders-landmine-press.mp4` | barbell | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 181 | `shoulders-cable-y-raise.mp4` | cable | South Asian woman | To generate → [to generate](videos-to-generate.md) | To do |
| 182 | `shoulders-cable-rear-delt-fly.mp4` | cable | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 183 | `shoulders-machine-lateral-raise.mp4` | machine | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 184 | `shoulders-z-press.mp4` | barbell | Black woman | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 185 | `shoulders-band-face-pull.mp4` | bands | white woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; check: loose band loop hangs below the hands; coach review T141 pending) |
| 186 | `arms-behind-body-cable-curl.mp4` | cable | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 187 | `arms-spider-curl.mp4` | dumbbell + bench | East Asian man | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 188 | `arms-machine-preacher-curl.mp4` | machine | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 189 | `arms-cable-overhead-extension.mp4` | cable | Latina woman | To generate → [to generate](videos-to-generate.md) | To do |
| 190 | `arms-db-kickback.mp4` | dumbbell + bench | Black man | To generate → [to generate](videos-to-generate.md) | Failed 3 times: the whole arm swings |
| 191 | `arms-ez-bar-skull-crusher.mp4` | barbell + bench | South Asian woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; check: upper arms drift a little; coach review T141 pending) |
| 192 | `arms-reverse-curl.mp4` | barbell | Black woman | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 193 | `arms-cable-hammer-curl.mp4` | cable | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 194 | `arms-suspension-curl.mp4` | suspension + bodyweight | Black woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (manual, two-picture method; coach review T141 pending) |
| 195 | `glutes-machine-hip-thrust.mp4` | machine | white woman | To generate → [to generate](videos-to-generate.md) | To do |
| 196 | `glutes-reverse-hyper.mp4` | machine | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 197 | `glutes-kettlebell-deadlift.mp4` | dumbbell | East Asian man | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 198 | `glutes-curtsy-lunge.mp4` | dumbbell | Black woman | Needs fix → [to fix](videos-to-fix.md) | Delivered 2026-11-22 (Veo, one take; check: moderate depth; coach review T141 pending) |
| 199 | `glutes-cable-abduction.mp4` | cable | Latina woman | To generate → [to generate](videos-to-generate.md) | To do |
| 200 | `core-hanging-knee-raise.mp4` | bodyweight + pull_up_bar | Black man | Passed | Delivered 2026-11-22 (Veo, one take; coach review T141 pending) |
| 201 | `core-cable-woodchop.mp4` | cable | South Asian woman | To generate → [to generate](videos-to-generate.md) | To do |
| 202 | `core-landmine-rotation.mp4` | barbell | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 203 | `core-hollow-hold.mp4` | bodyweight | Black man | To generate → [to generate](videos-to-generate.md) | To do |
| 204 | `core-suspension-tuck.mp4` | suspension + bodyweight | Black woman | To generate → [to generate](videos-to-generate.md) | To do |
| 205 | `core-machine-crunch.mp4` | machine | white woman | To generate → [to generate](videos-to-generate.md) | To do |

## Prompts

Prompts of the 22 delivered clips. The prompts of the 51 still to generate moved to [`videos-to-generate.md`](videos-to-generate.md).

**133 · `chest-smith-bench-press.mp4`** (Black man) — Smith Machine Bench Press

> A Black man performs a Smith machine bench press using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bench under the bar so it lands on your lower chest. Unhook, lower the bar to the chest with elbows at about 45 degrees. Press straight up and re-hook at the top. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bench too far forward, bar lands on the neck; bouncing the bar off the chest.

**136 · `chest-db-floor-press.mp4`** (Black man) — Dumbbell Floor Press

> A Black man performs a dumbbell floor press using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Lie on the floor, knees bent, dumbbells over the chest. Lower until the upper arms touch the floor, elbows at 45 degrees. Pause, then press back up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bouncing the elbows off the floor; flaring the elbows straight out.

**137 · `chest-db-pullover.mp4`** (East Asian man) — Dumbbell Pullover

> An East Asian man performs a dumbbell pullover using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Upper back across the bench, one dumbbell held over the chest with both hands. Lower it back behind your head with soft elbows until you feel the stretch. Pull it back over the chest along the same arc. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: bending the elbows to turn it into a triceps move; arching the lower back to go deeper.

**142 · `shoulders-smith-press.mp4`** (Black woman) — Smith Machine Shoulder Press

> A Black woman performs a Smith machine shoulder press using a matte black Smith machine (bar fixed on two vertical guide rails), a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Upright bench under the bar, bar just in front of your face. Lower the bar to chin height. Press up until the arms are long, back against the bench. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: arching off the backrest; lowering behind the neck.

**144 · `legs-smith-rdl.mp4`** (Black woman) — Smith Machine Romanian Deadlift

> A Black woman performs a Smith machine romanian deadlift using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Stand tall holding the bar, feet hip-width under it. Push the hips back and slide the bar down the thighs, knees soft. Stop below the knees when you feel the stretch, then stand up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back to go lower; bending the knees into a squat.

**150 · `back-chin-up.mp4`** (Black man) — Chin-Up

> A Black man performs a chin-up using a pull-up bar. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Palms facing you, hands shoulder-width, arms long. Pull your chest toward the bar until the chin is over it. Lower all the way until the arms are straight. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: kicking the legs to get up; stopping halfway down.

**157 · `back-rack-pull.mp4`** (East Asian man) — Rack Pull

> An East Asian man performs a rack pull using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Bar on the safety pins just below the knees. Brace, push the floor away and stand tall with the bar. Lower it back to the pins under control. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning back at the top; rounding the upper back.

**160 · `legs-trap-bar-deadlift.mp4`** (Black man) — Trap Bar Deadlift

> A Black man performs a trap bar deadlift using a matte black hexagonal trap bar with raised handles. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded trap bar and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Stand in the middle of the bar, grip the high handles. Hips down, chest up, push the floor away to stand. Lower by bending hips and knees together. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the lower back; hips rising before the chest.

**161 · `legs-smith-squat.mp4`** (South Asian woman) — Smith Machine Squat

> A South Asian woman performs a Smith machine squat using a matte black Smith machine (bar fixed on two vertical guide rails). The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded bar slides along the guide rails with the athlete, plates and bar moving together in sync with every rep. Camera: side view, full body in frame. Bar across the upper back, feet slightly in front of the bar. Squat down until the thighs are level with the floor. Push up through the whole foot. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: feet directly under the bar, heels lifting; knees caving in.

**166 · `legs-pause-squat.mp4`** (Black man) — Pause Squat

> A Black man performs a pause squat using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Squat down as usual to at least parallel. Hold still for two seconds, staying braced. Drive up without a bounce. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: relaxing at the bottom; cutting the pause short.

**167 · `legs-deficit-deadlift.mp4`** (East Asian man) — Deficit Deadlift

> An East Asian man performs a deficit deadlift using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Stand on a low plate or platform, bar over mid-foot. Hips lower than usual, back flat, push the floor away. Lower the bar to the floor the same way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: rounding the back to reach the bar; platform too high.

**169 · `legs-db-split-squat.mp4`** (Latina woman) — Dumbbell Split Squat

> A Latina woman performs a dumbbell split squat using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Long split stance, dumbbells at your sides. Lower straight down until the back knee nearly touches the floor. Push through the front foot to rise; feet stay put. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: front heel lifting; stance too short.

**171 · `legs-single-leg-rdl.mp4`** (South Asian woman) — Single-Leg Romanian Deadlift

> A South Asian woman performs a single-leg romanian deadlift using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. One dumbbell in the opposite hand, stand on one leg. Hinge forward as the free leg reaches back, hips square. Stand back up by squeezing the glute. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips opening to the side; rounding the back.

**184 · `shoulders-z-press.mp4`** (Black woman) — Seated Z-Press

> A Black woman performs a seated z-press using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Sit on the floor, legs straight, bar at the front of the shoulders. Press straight overhead, head through at the top. Lower to the shoulders without leaning back. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: leaning back; bar drifting forward.

**185 · `shoulders-band-face-pull.mp4`** (white woman) — Band Face Pull

> A white woman performs a band face pull using a dark resistance band. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: front view, full body in frame. Band anchored at face height, hands overhand. Pull toward your forehead, elbows high, hands apart. Return slowly. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows dropping; leaning back.

**187 · `arms-spider-curl.mp4`** (East Asian man) — Spider Curl

> An East Asian man performs a spider curl using matte black dumbbells or a kettlebell, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Chest on an incline bench, arms hanging straight down. Curl the dumbbells up without moving the upper arms. Lower all the way. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: swinging the arms back; half reps.

**191 · `arms-ez-bar-skull-crusher.mp4`** (South Asian woman) — EZ-Bar Skull Crusher

> A South Asian woman performs an ez-bar skull crusher using a matte black barbell with black plates, a black adjustable bench. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: side view, full body in frame. Lie on the bench, EZ bar over the shoulders, narrow grip. Bend the elbows to lower the bar just behind the forehead. Straighten back up; elbows stay pointed up. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: elbows flaring; turning it into a press.

**192 · `arms-reverse-curl.mp4`** (Black woman) — Reverse Barbell Curl

> A Black woman performs a reverse barbell curl using a matte black barbell with black plates. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The loaded barbell and its plates move together with the athlete in sync with every rep. Camera: front view, full body in frame. Overhand grip, hands shoulder-width, arms long. Curl the bar up with the wrists straight. Lower slowly. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: wrists bending back; swinging the hips.

**194 · `arms-suspension-curl.mp4`** (Black woman) — Suspension Biceps Curl

> A Black woman performs a suspension biceps curl using black suspension trainer straps anchored overhead. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Hold the handles palms up, lean back with arms straight. Curl the hands toward your forehead; elbows stay high and still. Lower back to straight arms with the body in a line. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: hips sagging; elbows dropping.

**197 · `glutes-kettlebell-deadlift.mp4`** (East Asian man) — Kettlebell Deadlift

> An East Asian man performs a kettlebell deadlift using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: side view, full body in frame. Kettlebell between the feet, hinge and grip the handle. Back flat, push the floor away and stand tall. Hinge back down and set the bell on the floor. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: squatting instead of hinging; rounding the back.

**198 · `glutes-curtsy-lunge.mp4`** (Black woman) — Dumbbell Curtsy Lunge

> A Black woman performs a dumbbell curtsy lunge using matte black dumbbells or a kettlebell. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. The weights travel with the hands in sync with every rep. Camera: front view, full body in frame. Dumbbells at your sides, feet hip-width. Step one leg back and across behind the other, then lower. Push through the front foot to return; switch sides. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: front knee caving in; twisting the shoulders.

**200 · `core-hanging-knee-raise.mp4`** (Black man) — Hanging Knee Raise

> A Black man performs a hanging knee raise using a pull-up bar. The equipment is a real design found in commercial gyms, every part solid and connected to its frame; nothing invented. Camera: side view, full body in frame. Hang from the bar with straight arms. Bring the knees up to the chest, curling the pelvis. Lower slowly without swinging. Two full, slow reps with the full range of motion, ending exactly where it started. Avoid: swinging; only lifting to hip height.

## Fix list, 2026-11-23 (user's 18 items)

Re-made and installed (captions re-timed, durations from ingest): floor press, pullover, hanging knee raise, Z-press, spider curl, deficit deadlift (real clip), EZ-bar skull crusher, curtsy lunge, band face pull, single-leg RDL, sit-up, Smith squat, Smith RDL, Smith shoulder press.
Not fixed: suspension curl (3rd failure; still the old clip), Russian twist (2 takes: Veo adds a second dumbbell mid-twist; not in the library), Smith bench (two takes: bar barely moves, plates jump), women's machine chest press (selectorized machines fail; not tried).

Retry, 2026-11-23 (later): Smith bench FIXED (side view; bottom picture from text, lockout by edit; press up + reversed, 5.75 s). Suspension curl FIXED (side view per the user's reference: start picture, edit to elbows-high/hands-at-forehead; first curl forward + reversed, 5.46 s). Machine chest press: plate-loaded seated machine (not selectorized), Black woman, two reps, 6.75 s, saved as `chest-machine-chest-press.mp4` (batch 4 #79 file name; not in the library yet). Russian twist: 3rd and 4th takes failed (dumbbell held horizontally still splits in two); stopped.

Review 3, 2026-11-23: face pull — the "arms up" file was the raw Flow download (Woman_performing_band_face_pull_a51dad98_1080p.mp4), not the installed clip; moved with the other raw downloads to models test videos/first-takes/ (the app clip shoulders-band-face-pull.mp4 already had that part cut). Curtsy redone from a front-right three-quarter view with a text-made deep-curtsy picture + standing edit; first descent forward + reversed, 6.1 s. Russian twist: switched to BODYWEIGHT (hands clasped, no dumbbell; Veo splits any dumbbell) with a mirrored end frame; one full right-left-right cycle, 5.25 s (core-russian-twist.mp4, not in the library yet — its entry must say bodyweight). Machine chest press: plate-loaded take 2 failed (she pressed overhead, then flyed); the earlier clip was rejected too and moved to first-takes. Needs real footage.

Machine chest press FIXED (2026-11-23, review 4): side view of the user-approved plate-loaded machine (made from the "Woman using gym chest press" picture as reference) + arms-extended edit; first push forward + reversed so the elbows return fully, 5.75 s. chest-machine-chest-press.mp4, not in the library yet.
